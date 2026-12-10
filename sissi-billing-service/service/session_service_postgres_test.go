package service

import (
	"context"
	"fmt"
	"os"
	"testing"
	"time"

	"sissi-billing/config"
	"sissi-billing/data/request"
	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/realtime"
	"sissi-billing/repository"
	"sissi-billing/seeder"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

// Tes ini memakai PostgreSQL sungguhan (database sissi_billing_test, dibuat
// otomatis). Dilewati bila server PostgreSQL tidak bisa dihubungi.
// Atur koneksi lewat TEST_PG_DSN, mis. "host=127.0.0.1 user=postgres".

type testEnv struct {
	db *pgxpool.Pool
	// ctx membawa tenant bawaan (tempat seeder mengisi data).
	ctx      context.Context
	sessions SessionService
	shifts   ShiftService
	devices  DeviceService
	members  MemberService
	bookings BookingService
	trx      TransactionService
	stations StationService
	catalog  CatalogService
	auth     AuthService
	reports  ReportService
	hub      *realtime.Hub
	actor    helper.Actor
}

func newTestEnv(t *testing.T) *testEnv {
	t.Helper()
	ctx := context.Background()
	base := os.Getenv("TEST_PG_DSN")
	if base == "" {
		base = "host=127.0.0.1 sslmode=disable"
	}
	admin, err := pgx.Connect(ctx, base+" dbname=postgres")
	if err != nil {
		t.Skipf("PostgreSQL tidak tersedia: %v", err)
	}
	var exists bool
	_ = admin.QueryRow(ctx, `SELECT EXISTS(SELECT 1 FROM pg_database WHERE datname='sissi_billing_test')`).Scan(&exists)
	if !exists {
		if _, err := admin.Exec(ctx, `CREATE DATABASE sissi_billing_test`); err != nil {
			t.Skipf("tidak bisa membuat database tes: %v", err)
		}
	}
	_ = admin.Close(ctx)

	db, err := pgxpool.New(ctx, base+" dbname=sissi_billing_test")
	if err != nil {
		t.Skipf("PostgreSQL tidak tersedia: %v", err)
	}
	t.Cleanup(db.Close)
	if err := config.Migrate(ctx, db); err != nil {
		t.Fatal(err)
	}
	if _, err := db.Exec(ctx, `TRUNCATE tenants, users, settings, rate_plans, packages, stations, devices, sessions, session_events,
		products, session_orders, transactions, transaction_items, device_calls, counters, shifts,
		members, member_ledger, bookings, rate_rules, session_pauses CASCADE`); err != nil {
		t.Fatal(err)
	}
	seeder.Run(ctx, db)

	hub := realtime.NewHub()
	tx := repository.NewTxManager(db)
	numbers := repository.NewNumberRepository(db)
	settingRepo := repository.NewSettingRepository(db)
	pricingRepo := repository.NewPricingRepository(db)
	stationRepo := repository.NewStationRepository(db)
	deviceRepo := repository.NewDeviceRepository(db)
	sessionRepo := repository.NewSessionRepository(db)
	productRepo := repository.NewProductRepository(db)
	transactionRepo := repository.NewTransactionRepository(db)
	bookingRepo := repository.NewBookingRepository(db)
	memberRepo := repository.NewMemberRepository(db)
	stations := NewStationService(stationRepo, sessionRepo, deviceRepo, pricingRepo, bookingRepo, hub)
	rt := NewRealtimeService(hub, stations, deviceRepo, settingRepo, pricingRepo, productRepo)

	var userID uuid.UUID
	if err := db.QueryRow(ctx, `SELECT id FROM users WHERE username='kasir'`).Scan(&userID); err != nil {
		t.Fatal(err)
	}
	iot := NewIoTService(ctx, stationRepo, sessionRepo, deviceRepo, rt)
	sessions := NewSessionService(tx, sessionRepo, stationRepo, pricingRepo, productRepo, transactionRepo, settingRepo,
		deviceRepo, memberRepo, numbers, stations, rt, iot)
	return &testEnv{
		db:       db,
		ctx:      helper.WithTenant(ctx, entity.DefaultTenantID),
		stations: stations,
		sessions: sessions,
		members:  NewMemberService(tx, memberRepo, settingRepo, rt),
		bookings: NewBookingService(tx, bookingRepo, stationRepo, memberRepo, pricingRepo, settingRepo, sessions, rt),
		trx:      NewTransactionService(tx, transactionRepo, productRepo, settingRepo, memberRepo, numbers, rt),
		shifts:   NewShiftService(tx, repository.NewShiftRepository(db), memberRepo, rt),
		devices:  NewDeviceService(deviceRepo, stationRepo, productRepo, pricingRepo, hub, rt),
		catalog:  NewCatalogService(settingRepo, pricingRepo, productRepo, rt),
		auth: NewAuthService(tx, repository.NewUserRepository(db), repository.NewTenantRepository(db), settingRepo, pricingRepo,
			NewJWTService(), nil),
		reports: NewReportService(repository.NewReportRepository(db), sessionRepo, deviceRepo, stations, hub),
		hub:     hub,
		actor:   helper.Actor{Id: userID, Name: "Kasir", Role: entity.RoleKasir},
	}
}

func (e *testEnv) id(t *testing.T, query string, args ...any) uuid.UUID {
	t.Helper()
	var id uuid.UUID
	if err := e.db.QueryRow(context.Background(), query, args...).Scan(&id); err != nil {
		t.Fatalf("%s: %v", query, err)
	}
	return id
}

func (e *testEnv) exec(t *testing.T, query string, args ...any) {
	t.Helper()
	if _, err := e.db.Exec(context.Background(), query, args...); err != nil {
		t.Fatalf("%s: %v", query, err)
	}
}

func TestPackageSessionFlow(t *testing.T) {
	e := newTestEnv(t)
	ctx := e.ctx
	station := e.id(t, `SELECT id FROM stations WHERE code='TV01'`)
	pkg := e.id(t, `SELECT id FROM packages WHERE console_type='PS4' AND duration_minutes=60`)
	product := e.id(t, `SELECT id FROM products WHERE name='Indomie Goreng'`)

	view, err := e.sessions.Start(ctx, e.actor, station, request.StartSessionRequest{BillingMode: "package", PackageId: &pkg, CustomerName: "Budi"})
	if err != nil {
		t.Fatal(err)
	}
	if view.Status != entity.SessionRunning || view.Session.RentalAmount != 8000 || *view.Session.RemainingSeconds != 3600 {
		t.Fatalf("sesi awal salah: %+v", view.Session)
	}
	if _, err := e.sessions.Start(ctx, e.actor, station, request.StartSessionRequest{BillingMode: "open"}); err == nil {
		t.Fatal("stasiun yang sedang dipakai tidak boleh dimulai lagi")
	}
	sid := view.Session.Id

	if _, err := e.sessions.AddOrder(ctx, e.actor, sid, request.SessionOrderRequest{ProductId: product, Qty: 2}); err != nil {
		t.Fatal(err)
	}
	if view, err = e.sessions.Extend(ctx, e.actor, sid, request.ExtendSessionRequest{Minutes: 30}); err != nil {
		t.Fatal(err)
	}
	if view.Session.BookedMinutes != 90 || view.Session.RentalAmount != 12000 {
		t.Fatalf("tambah waktu salah: %+v", view.Session)
	}

	shift, err := e.shifts.Open(ctx, e.actor, request.OpenShiftRequest{OpeningCash: 100000})
	if err != nil {
		t.Fatal(err)
	}
	trx, err := e.sessions.Checkout(ctx, e.actor, sid, request.CheckoutRequest{PaymentMethod: "cash", Paid: 50000, Discount: 1000})
	if err != nil {
		t.Fatal(err)
	}
	if trx.Total != 27000 || trx.ChangeAmount != 23000 || trx.FnbAmount != 16000 {
		t.Fatalf("checkout salah: total=%d kembali=%d fnb=%d", trx.Total, trx.ChangeAmount, trx.FnbAmount)
	}
	var stock int
	_ = e.db.QueryRow(ctx, `SELECT stock FROM products WHERE id=$1`, product).Scan(&stock)
	if stock != 46 {
		t.Fatalf("stok harus berkurang 2 (jadi 46), dapat %d", stock)
	}

	closed, err := e.shifts.Close(ctx, e.actor, request.CloseShiftRequest{ClosingCash: 126000})
	if err != nil {
		t.Fatal(err)
	}
	if closed.ExpectedCash != 127000 || closed.Difference == nil || *closed.Difference != -1000 || shift.Id != closed.Id {
		t.Fatalf("tutup shift salah: expected=%d diff=%v", closed.ExpectedCash, closed.Difference)
	}
}

func TestOpenBillingMinimumAndPause(t *testing.T) {
	e := newTestEnv(t)
	ctx := e.ctx
	station := e.id(t, `SELECT id FROM stations WHERE code='TV05'`) // PS5 Rp12.000, minimal 30 mnt
	view, err := e.sessions.Start(ctx, e.actor, station, request.StartSessionRequest{BillingMode: "open"})
	if err != nil {
		t.Fatal(err)
	}
	sid := view.Session.Id

	// Main 60 menit dengan jeda 20 menit: hanya 40 menit yang ditagih.
	e.exec(t, `UPDATE sessions SET started_at = NOW() - interval '60 minutes' WHERE id=$1`, sid)
	if _, err := e.sessions.Pause(ctx, e.actor, sid); err != nil {
		t.Fatal(err)
	}
	e.exec(t, `UPDATE sessions SET paused_at = NOW() - interval '20 minutes' WHERE id=$1`, sid)
	e.exec(t, `UPDATE session_pauses SET paused_at = NOW() - interval '20 minutes' WHERE session_id=$1`, sid)
	if _, err := e.sessions.Resume(ctx, e.actor, sid); err != nil {
		t.Fatal(err)
	}
	view, err = e.sessions.Stop(ctx, e.actor, sid)
	if err != nil {
		t.Fatal(err)
	}
	played := view.Session.PlayedSeconds
	if played < 2390 || played > 2410 {
		t.Fatalf("waktu main seharusnya ±40 menit, dapat %d detik", played)
	}
	if view.Session.RentalAmount != 8000 {
		t.Fatalf("argo 40 menit @Rp12.000 = Rp8.000, dapat %d", view.Session.RentalAmount)
	}

	// Minimal 30 menit tetap berlaku untuk main singkat.
	other := e.id(t, `SELECT id FROM stations WHERE code='TV06'`)
	view, err = e.sessions.Start(ctx, e.actor, other, request.StartSessionRequest{BillingMode: "open"})
	if err != nil {
		t.Fatal(err)
	}
	e.exec(t, `UPDATE sessions SET started_at = NOW() - interval '10 minutes' WHERE id=$1`, view.Session.Id)
	if view, err = e.sessions.Stop(ctx, e.actor, view.Session.Id); err != nil || view.Session.RentalAmount != 6000 {
		t.Fatalf("main 10 menit dengan minimal 30 menit = Rp6.000, dapat %d (%v)", view.Session.RentalAmount, err)
	}
}

func TestTimeUpAndWarning(t *testing.T) {
	e := newTestEnv(t)
	ctx := e.ctx
	station := e.id(t, `SELECT id FROM stations WHERE code='TV02'`)
	view, err := e.sessions.Start(ctx, e.actor, station, request.StartSessionRequest{BillingMode: "package", Minutes: 10})
	if err != nil {
		t.Fatal(err)
	}
	sid := view.Session.Id

	e.exec(t, `UPDATE sessions SET started_at = NOW() - interval '7 minutes' WHERE id=$1`, sid)
	e.sessions.ProcessTimers(ctx)
	var warned bool
	_ = e.db.QueryRow(ctx, `SELECT warned_at IS NOT NULL FROM sessions WHERE id=$1`, sid).Scan(&warned)
	if !warned {
		t.Fatal("sisa 3 menit (batas 5 menit) harus memicu peringatan")
	}

	e.exec(t, `UPDATE sessions SET started_at = NOW() - interval '11 minutes' WHERE id=$1`, sid)
	e.sessions.ProcessTimers(ctx)
	detail, err := e.sessions.Detail(ctx, sid)
	if err != nil {
		t.Fatal(err)
	}
	if detail.Status != entity.SessionEnded || detail.RentalAmount != 1400 {
		t.Fatalf("sesi harus berhenti otomatis dengan tagihan paket, dapat %s / %d", detail.Status, detail.RentalAmount)
	}

	// Tambah waktu setelah habis membuka sesi lagi tanpa menagih jeda.
	view, err = e.sessions.Extend(ctx, e.actor, sid, request.ExtendSessionRequest{Minutes: 15})
	if err != nil {
		t.Fatal(err)
	}
	if view.Status != entity.SessionRunning || *view.Session.RemainingSeconds < 890 {
		t.Fatalf("setelah tambah 15 menit seharusnya berjalan lagi ±15 menit, dapat %s / %v", view.Status, *view.Session.RemainingSeconds)
	}
}

func TestApproveCallFromTV(t *testing.T) {
	e := newTestEnv(t)
	ctx := e.ctx
	station := e.id(t, `SELECT id FROM stations WHERE code='TV03'`)
	product := e.id(t, `SELECT id FROM products WHERE name='Es Teh Manis'`)
	pkg := e.id(t, `SELECT id FROM packages WHERE console_type='PS4' AND duration_minutes=60`)

	reg, err := e.devices.Register(ctx, request.DeviceRegisterRequest{Model: "Tes TV"}, "127.0.0.1")
	if err != nil {
		t.Fatal(err)
	}
	if _, err := e.devices.Pair(ctx, request.PairDeviceRequest{PairCode: reg.PairCode, StationId: station}); err != nil {
		t.Fatal(err)
	}
	device, err := e.devices.Authenticate(ctx, reg.Token)
	if err != nil {
		t.Fatal(err)
	}
	view, err := e.sessions.Start(ctx, e.actor, station, request.StartSessionRequest{BillingMode: "package", PackageId: &pkg})
	if err != nil {
		t.Fatal(err)
	}

	order, err := e.devices.Call(ctx, device, request.DeviceCallRequest{
		Kind: "order", Items: []request.SaleItemRequest{{ProductId: product, Qty: 3}},
	})
	if err != nil {
		t.Fatal(err)
	}
	if !order.Actionable || order.Message != "3x Es Teh Manis" {
		t.Fatalf("panggilan pesanan harus bisa disetujui: %+v", order)
	}
	if _, err := e.sessions.ApproveCall(ctx, e.actor, order.Id); err != nil {
		t.Fatal(err)
	}
	extend, err := e.devices.Call(ctx, device, request.DeviceCallRequest{Kind: "extend", PackageId: &pkg})
	if err != nil {
		t.Fatal(err)
	}
	if _, err := e.sessions.ApproveCall(ctx, e.actor, extend.Id); err != nil {
		t.Fatal(err)
	}
	if _, err := e.sessions.ApproveCall(ctx, e.actor, extend.Id); err == nil {
		t.Fatal("panggilan yang sudah disetujui tidak boleh dijalankan dua kali")
	}

	detail, err := e.sessions.Detail(ctx, view.Session.Id)
	if err != nil {
		t.Fatal(err)
	}
	if detail.FnbAmount != 12000 || detail.BookedMinutes != 120 {
		t.Fatal(fmt.Sprintf("pesanan & tambah waktu harus masuk ke sesi: fnb=%d menit=%d", detail.FnbAmount, detail.BookedMinutes))
	}
}

func TestMemberBalancePayment(t *testing.T) {
	e := newTestEnv(t)
	ctx := e.ctx
	station := e.id(t, `SELECT id FROM stations WHERE code='TV01'`)
	pkg := e.id(t, `SELECT id FROM packages WHERE console_type='PS4' AND duration_minutes=60`)

	if _, err := e.shifts.Open(ctx, e.actor, request.OpenShiftRequest{OpeningCash: 50000}); err != nil {
		t.Fatal(err)
	}
	m, err := e.members.Create(ctx, request.MemberRequest{Name: "Rizky", Phone: "0812"})
	if err != nil {
		t.Fatal(err)
	}
	if m.Code != "M0001" {
		t.Fatalf("kode member otomatis salah: %s", m.Code)
	}
	detail, err := e.members.Topup(ctx, e.actor, m.Id, request.TopupRequest{Amount: 50000, Bonus: 5000, PaymentMethod: "cash"})
	if err != nil || detail.Balance != 55000 {
		t.Fatalf("isi ulang 50rb + bonus 5rb harus jadi 55rb, dapat %d (%v)", detail.Balance, err)
	}

	view, err := e.sessions.Start(ctx, e.actor, station, request.StartSessionRequest{BillingMode: "package", PackageId: &pkg, MemberId: &m.Id})
	if err != nil {
		t.Fatal(err)
	}
	if view.Session.CustomerName != "Rizky" {
		t.Fatalf("nama pelanggan harus diambil dari member, dapat %q", view.Session.CustomerName)
	}
	trx, err := e.sessions.Checkout(ctx, e.actor, view.Session.Id, request.CheckoutRequest{PaymentMethod: "balance"})
	if err != nil {
		t.Fatal(err)
	}
	if trx.MemberBalance == nil || *trx.MemberBalance != 47000 {
		t.Fatalf("saldo setelah bayar Rp8.000 harus 47rb, dapat %v", trx.MemberBalance)
	}

	// Saldo kurang ditolak.
	big, err := e.sessions.Start(ctx, e.actor, station, request.StartSessionRequest{BillingMode: "package", Minutes: 600, MemberId: &m.Id})
	if err != nil {
		t.Fatal(err)
	}
	if _, err := e.sessions.Checkout(ctx, e.actor, big.Session.Id, request.CheckoutRequest{PaymentMethod: "balance"}); err == nil {
		t.Fatal("pembayaran melebihi saldo harus ditolak")
	}

	// Pembatalan mengembalikan saldo.
	if _, err := e.trx.Void(ctx, e.actor, trx.Id); err != nil {
		t.Fatal(err)
	}
	detail, _ = e.members.Detail(ctx, m.Id)
	if detail.Balance != 55000 || len(detail.Ledger) != 3 {
		t.Fatalf("void harus mengembalikan saldo ke 55rb dengan 3 mutasi, dapat %d / %d", detail.Balance, len(detail.Ledger))
	}

	// Isi ulang tunai masuk kas seharusnya; bayar pakai saldo tidak.
	cur, _ := e.shifts.Current(ctx)
	if cur.ExpectedCash != 100000 || cur.TopupCash != 50000 {
		t.Fatalf("kas seharusnya = modal 50rb + isi ulang 50rb, dapat %d (topup %d)", cur.ExpectedCash, cur.TopupCash)
	}
}

func TestBookingFlow(t *testing.T) {
	e := newTestEnv(t)
	ctx := e.ctx
	station := e.id(t, `SELECT id FROM stations WHERE code='TV02'`)
	start := time.Now().Add(2 * time.Hour).Truncate(time.Minute)

	b, err := e.bookings.Create(ctx, e.actor, request.BookingRequest{StationId: station, CustomerName: "Andi", StartAt: start, DurationMinutes: 120})
	if err != nil {
		t.Fatal(err)
	}
	if _, err := e.bookings.Create(ctx, e.actor, request.BookingRequest{
		StationId: station, CustomerName: "Budi", StartAt: start.Add(time.Hour), DurationMinutes: 60,
	}); err == nil {
		t.Fatal("booking yang bertumpuk di stasiun yang sama harus ditolak")
	}
	if _, err := e.bookings.Create(ctx, e.actor, request.BookingRequest{
		StationId: station, CustomerName: "Budi", StartAt: start.Add(2 * time.Hour), DurationMinutes: 60,
	}); err != nil {
		t.Fatalf("booking tepat setelah booking lain harus boleh: %v", err)
	}

	view, err := e.stations.View(ctx, station)
	if err != nil || view.NextBooking == nil || view.NextBooking.CustomerName != "Andi" {
		t.Fatalf("stasiun harus menampilkan booking berikutnya: %+v (%v)", view.NextBooking, err)
	}

	checked, err := e.bookings.CheckIn(ctx, e.actor, b.Id, nil)
	if err != nil {
		t.Fatal(err)
	}
	if checked.Session == nil || checked.Session.BookedMinutes != 120 || checked.Session.CustomerName != "Andi" {
		t.Fatalf("check-in harus memulai paket 120 menit atas nama Andi: %+v", checked.Session)
	}
	if _, err := e.bookings.CheckIn(ctx, e.actor, b.Id, nil); err == nil {
		t.Fatal("booking yang sudah check-in tidak boleh check-in lagi")
	}

	// Booking yang lewat masa tunggu menjadi no_show.
	late, err := e.bookings.Create(ctx, e.actor, request.BookingRequest{
		StationId: e.id(t, `SELECT id FROM stations WHERE code='TV03'`), CustomerName: "Telat",
		StartAt: time.Now().Add(-20 * time.Minute), DurationMinutes: 60,
	})
	if err != nil {
		t.Fatal(err)
	}
	e.bookings.ExpireNoShows(ctx)
	var status string
	_ = e.db.QueryRow(ctx, `SELECT status FROM bookings WHERE id=$1`, late.Id).Scan(&status)
	if status != "no_show" {
		t.Fatalf("booking telat 20 menit (batas 15) harus no_show, dapat %s", status)
	}
}

func TestHappyHourPricing(t *testing.T) {
	e := newTestEnv(t)
	ctx := e.ctx
	station := e.id(t, `SELECT id FROM stations WHERE code='TV01'`) // Reguler PS4 Rp8.000/jam
	plan := e.id(t, `SELECT rate_plan_id FROM stations WHERE code='TV01'`)
	now := time.Now().In(helper.Location)
	nowMin := now.Hour()*60 + now.Minute()
	e.exec(t, `INSERT INTO rate_rules (tenant_id, rate_plan_id, name, start_minute, end_minute, price_per_hour) VALUES ($4,$1,'Happy Hour',$2,$3,6000)`,
		plan, (nowMin-90+1440)%1440, (nowMin+90)%1440, entity.DefaultTenantID)

	view, err := e.stations.View(ctx, station)
	if err != nil {
		t.Fatal(err)
	}
	if view.PricePerHour != 6000 || view.BasePricePerHour != 8000 || view.ActiveRateName != "Happy Hour" {
		t.Fatalf("harga stasiun harus mengikuti happy hour: %d/%d %q", view.PricePerHour, view.BasePricePerHour, view.ActiveRateName)
	}
	view, err = e.sessions.Start(ctx, e.actor, station, request.StartSessionRequest{BillingMode: "open"})
	if err != nil {
		t.Fatal(err)
	}
	e.exec(t, `UPDATE sessions SET started_at = NOW() - interval '60 minutes' WHERE id=$1`, view.Session.Id)
	view, err = e.sessions.Stop(ctx, e.actor, view.Session.Id)
	if err != nil {
		t.Fatal(err)
	}
	if view.Session.RentalAmount != 6000 {
		t.Fatalf("1 jam di jam happy hour = Rp6.000, dapat %d", view.Session.RentalAmount)
	}
}

func TestHdmiInputSelection(t *testing.T) {
	e := newTestEnv(t)
	ctx := e.ctx
	station := e.id(t, `SELECT id FROM stations WHERE code='TV02'`)

	reg, err := e.devices.Register(ctx, request.DeviceRegisterRequest{Model: "Tes TV"}, "127.0.0.1")
	if err != nil {
		t.Fatal(err)
	}
	paired, err := e.devices.Pair(ctx, request.PairDeviceRequest{PairCode: reg.PairCode, StationId: station})
	if err != nil {
		t.Fatal(err)
	}
	device, err := e.devices.Authenticate(ctx, reg.Token)
	if err != nil {
		t.Fatal(err)
	}
	inputs := request.DeviceInputsRequest{Inputs: []request.HdmiInputRequest{
		{Id: "tv/.Hdmi1/HW5", Label: "HDMI 1"}, {Id: "tv/.Hdmi2/HW6", Label: "HDMI 2"},
	}}
	if err := e.devices.ReportInputs(ctx, device, inputs); err != nil {
		t.Fatal(err)
	}

	// Input yang tidak dilaporkan TV ditolak.
	bogus := "tv/.Hdmi9/HW9"
	if _, err := e.devices.Update(ctx, paired.Id, request.UpdateDeviceRequest{HdmiInputId: &bogus}); err == nil {
		t.Fatal("expected unknown HDMI input to be rejected")
	}
	chosen := "tv/.Hdmi2/HW6"
	out, err := e.devices.Update(ctx, paired.Id, request.UpdateDeviceRequest{HdmiInputId: &chosen})
	if err != nil {
		t.Fatal(err)
	}
	if out.HdmiInputId != chosen || len(out.HdmiInputs) != 2 || out.HdmiInputs[1].Label != "HDMI 2" {
		t.Fatalf("unexpected device view: %+v", out)
	}
	device, _ = e.devices.Authenticate(ctx, reg.Token)
	state, err := e.devices.State(ctx, device)
	if err != nil {
		t.Fatal(err)
	}
	if state.HdmiInputId != chosen {
		t.Fatalf("state hdmi_input_id = %q, want %q", state.HdmiInputId, chosen)
	}

	// TV dipindah ke perangkat lain tanpa HDMI 2: pilihan kembali ke otomatis.
	if err := e.devices.ReportInputs(ctx, device, request.DeviceInputsRequest{Inputs: inputs.Inputs[:1]}); err != nil {
		t.Fatal(err)
	}
	device, _ = e.devices.Authenticate(ctx, reg.Token)
	if device.HdmiInputId != "" {
		t.Fatalf("stale HDMI choice kept: %q", device.HdmiInputId)
	}
	// TV tidak tersambung WebSocket: tombol "Coba di TV" menjawab konflik.
	if err := e.devices.TestHdmiInput(ctx, paired.Id, ""); err == nil {
		t.Fatal("expected offline TV to be reported")
	}
}

func TestQrisUpload(t *testing.T) {
	e := newTestEnv(t)
	ctx := e.ctx
	// PNG 1×1 piksel.
	png := "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII="
	if _, err := e.catalog.SaveQris(ctx, "data:text/html;base64,PGI+"); err == nil {
		t.Fatal("non-image accepted")
	}
	out, err := e.catalog.SaveQris(ctx, png)
	if err != nil || out.Image != png || out.UpdatedAt == nil {
		t.Fatalf("save: %v %+v", err, out)
	}
	st, err := e.catalog.GetSetting(ctx)
	if err != nil || !st.HasQris {
		t.Fatalf("settings should report has_qris: %v %+v", err, st)
	}
	if out, err = e.catalog.SaveQris(ctx, ""); err != nil || out.Image != "" {
		t.Fatalf("delete: %v %+v", err, out)
	}
}
