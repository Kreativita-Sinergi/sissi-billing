package service

import (
	"context"
	"errors"
	"net/http"
	"strings"
	"testing"
	"time"

	"sissi-billing/data/request"
	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/repository"

	"github.com/google/uuid"
)

// Tes isolasi multi-tenant. Tenant A = tenant bawaan hasil seeder; tenant B
// didaftarkan lewat AuthService.Register seperti rental sungguhan.

func (e *testEnv) register(t *testing.T, business, email, ip string) (context.Context, uuid.UUID) {
	t.Helper()
	out, err := e.auth.Register(context.Background(), request.RegisterRequest{
		BusinessName: business, Name: "Pemilik " + business, Email: email, Phone: "0812-3456-7890", Password: "rahasia-kuat-1",
	}, ip)
	if err != nil {
		t.Fatalf("register %s: %v", email, err)
	}
	return helper.WithTenant(context.Background(), out.Tenant.Id), out.Tenant.Id
}

func wantStatus(t *testing.T, err error, status int, what string) {
	t.Helper()
	appErr, ok := helper.AsAppError(err)
	if !ok || appErr.Status != status {
		t.Fatalf("%s: ingin HTTP %d, dapat %v", what, status, err)
	}
}

func wantErr(t *testing.T, err error, what string) {
	t.Helper()
	if err == nil {
		t.Fatalf("%s: seharusnya ditolak", what)
	}
}

func TestRegisterCreatesTenantWithStarterData(t *testing.T) {
	e := newTestEnv(t)
	ip := "10.0.0.1"
	out, err := e.auth.Register(context.Background(), request.RegisterRequest{
		BusinessName: " Rental Budi ", Name: "Budi", Email: " Budi@Example.COM ", Phone: "0812 3456 7890", Password: "rahasia-kuat-1",
	}, ip)
	if err != nil {
		t.Fatal(err)
	}
	if out.Token == "" || out.User.Username != "budi@example.com" || out.User.Role != entity.RoleOwner {
		t.Fatalf("respons pendaftaran salah: %+v", out.User)
	}
	if out.Tenant.Name != "Rental Budi" || out.Tenant.Status != entity.TenantTrial || out.Tenant.TrialEndsAt == nil ||
		out.Tenant.DaysLeft == nil || *out.Tenant.DaysLeft != 14 {
		t.Fatalf("tenant baru harus trial 14 hari: %+v", out.Tenant)
	}
	ctx := helper.WithTenant(context.Background(), out.Tenant.Id)

	plans, err := e.catalog.ListRatePlans(ctx)
	if err != nil || len(plans) != 2 {
		t.Fatalf("harus ada 2 tarif awal, dapat %d (%v)", len(plans), err)
	}
	want := map[string]int64{"Reguler PS4": 8000, "Reguler PS5": 12000}
	for _, p := range plans {
		if want[p.Name] != p.PricePerHour || p.MinMinutes != 30 || p.RoundingMinutes != 5 {
			t.Fatalf("tarif awal salah: %+v", p)
		}
	}
	packages, _ := e.catalog.ListPackages(ctx)
	if len(packages) != 6 {
		t.Fatalf("harus ada 6 paket awal (1/2/3 jam × PS4/PS5), dapat %d", len(packages))
	}
	if stations, _ := e.stations.ListViews(ctx); len(stations) != 0 {
		t.Fatalf("rental baru tidak boleh punya stasiun, dapat %d", len(stations))
	}
	if products, _ := e.catalog.ListProducts(ctx); len(products) != 0 {
		t.Fatalf("rental baru tidak boleh punya produk, dapat %d", len(products))
	}
	st, err := e.catalog.GetSetting(ctx)
	if err != nil || st.BusinessName != "Rental Budi" || st.Phone != "0812 3456 7890" {
		t.Fatalf("pengaturan rental baru salah: %+v (%v)", st, err)
	}

	// Email yang sama (beda huruf besar) ditolak.
	_, err = e.auth.Register(context.Background(), request.RegisterRequest{
		BusinessName: "Lain", Name: "Lain", Email: "BUDI@example.com", Phone: "081234567890", Password: "rahasia-kuat-1",
	}, ip)
	wantStatus(t, err, http.StatusConflict, "email ganda")
	if err.Error() != "Email sudah terdaftar" {
		t.Fatalf("pesan email ganda: %q", err.Error())
	}
	for _, bad := range []request.RegisterRequest{
		{BusinessName: "X", Name: "X", Email: "bukan-email", Phone: "081234567890", Password: "rahasia-kuat-1"},
		{BusinessName: "X", Name: "X", Email: "x@y.com", Phone: "081234567890", Password: "pendek"},
		{BusinessName: "", Name: "X", Email: "x@y.com", Phone: "081234567890", Password: "rahasia-kuat-1"},
		{BusinessName: "X", Name: "X", Email: "x@y.com", Phone: "12", Password: "rahasia-kuat-1"},
	} {
		_, err := e.auth.Register(context.Background(), bad, "10.0.0.2")
		wantStatus(t, err, http.StatusBadRequest, "data tidak valid "+bad.Email)
	}

	// Login memakai email (huruf besar/kecil bebas) dan mendapat tenant.
	login, err := e.auth.Login(context.Background(), request.LoginRequest{Username: "BUDI@EXAMPLE.COM", Password: "rahasia-kuat-1"}, ip)
	if err != nil || login.Tenant.Id != out.Tenant.Id || login.MustChangePassword {
		t.Fatalf("login dengan email: %+v (%v)", login.Tenant, err)
	}
	me, err := e.auth.Me(ctx, out.User.Id)
	if err != nil || me.Tenant.Id != out.Tenant.Id || me.Username != "budi@example.com" {
		t.Fatalf("me: %+v (%v)", me, err)
	}
	// Login tenant bawaan tetap jalan.
	if login, err := e.auth.Login(context.Background(), request.LoginRequest{Username: "admin", Password: "admin123"}, ip); err != nil ||
		login.Tenant.Id != entity.DefaultTenantID || login.Tenant.Status != entity.TenantActive || login.Tenant.DaysLeft != nil {
		t.Fatalf("login admin bawaan: %+v (%v)", login.Tenant, err)
	}

	// Batas pendaftaran per IP (5/jam): 2 sudah terpakai di ip ini.
	for i := 0; i < 3; i++ {
		e.register(t, "Rental Batas", "batas"+string(rune('a'+i))+"@example.com", ip)
	}
	_, err = e.auth.Register(context.Background(), request.RegisterRequest{
		BusinessName: "Rental Ke-6", Name: "Enam", Email: "enam@example.com", Phone: "081234567890", Password: "rahasia-kuat-1",
	}, ip)
	wantStatus(t, err, http.StatusTooManyRequests, "pendaftaran ke-6 dari IP yang sama")

	// Rental yang dinonaktifkan tidak bisa login.
	e.exec(t, `UPDATE tenants SET status='suspended' WHERE id=$1`, out.Tenant.Id)
	_, err = e.auth.Login(context.Background(), request.LoginRequest{Username: "budi@example.com", Password: "rahasia-kuat-1"}, "10.0.0.9")
	wantStatus(t, err, http.StatusForbidden, "login rental suspended")
	if err.Error() != "Akun rental ini dinonaktifkan. Hubungi Sissi." {
		t.Fatalf("pesan suspended: %q", err.Error())
	}
}

func TestTenantIsolation(t *testing.T) {
	e := newTestEnv(t)
	ctxA := e.ctx
	ctxB, tenantB := e.register(t, "Rental Bunga", "bunga@example.com", "10.1.0.1")

	// ── Data tenant A ──
	stationA := e.id(t, `SELECT id FROM stations WHERE code='TV01'`)
	pkgA := e.id(t, `SELECT id FROM packages WHERE console_type='PS4' AND duration_minutes=60`)
	productA := e.id(t, `SELECT id FROM products WHERE name='Es Teh Manis'`)
	planA := e.id(t, `SELECT rate_plan_id FROM stations WHERE code='TV01'`)
	kasirA := e.actor.Id
	if _, err := e.shifts.Open(ctxA, e.actor, request.OpenShiftRequest{OpeningCash: 10000}); err != nil {
		t.Fatal(err)
	}
	memberA, err := e.members.Create(ctxA, request.MemberRequest{Name: "Member A"})
	if err != nil {
		t.Fatal(err)
	}
	if _, err := e.members.Topup(ctxA, e.actor, memberA.Id, request.TopupRequest{Amount: 20000, PaymentMethod: "cash"}); err != nil {
		t.Fatal(err)
	}
	view, err := e.sessions.Start(ctxA, e.actor, stationA, request.StartSessionRequest{BillingMode: "package", PackageId: &pkgA})
	if err != nil {
		t.Fatal(err)
	}
	trxA, err := e.sessions.Checkout(ctxA, e.actor, view.Session.Id, request.CheckoutRequest{PaymentMethod: "qris"})
	if err != nil {
		t.Fatal(err)
	}
	running, err := e.sessions.Start(ctxA, e.actor, stationA, request.StartSessionRequest{BillingMode: "open"})
	if err != nil {
		t.Fatal(err)
	}
	sessionA := running.Session.Id
	png := "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII="
	if _, err := e.catalog.SaveQris(ctxA, png); err != nil {
		t.Fatal(err)
	}
	reg, err := e.devices.Register(context.Background(), request.DeviceRegisterRequest{Model: "TV A"}, "127.0.0.1")
	if err != nil {
		t.Fatal(err)
	}
	deviceA, err := e.devices.Pair(ctxA, request.PairDeviceRequest{PairCode: reg.PairCode, StationId: stationA})
	if err != nil {
		t.Fatal(err)
	}

	// Pengguna B (untuk actor sesi di tenant B).
	var ownerB uuid.UUID
	if err := e.db.QueryRow(context.Background(), `SELECT id FROM users WHERE tenant_id=$1`, tenantB).Scan(&ownerB); err != nil {
		t.Fatal(err)
	}
	actorB := helper.Actor{Id: ownerB, Name: "Pemilik B", Role: entity.RoleOwner}

	// ── Stasiun ──
	if list, _ := e.stations.ListViews(ctxB); len(list) != 0 {
		t.Fatalf("B melihat %d stasiun milik A", len(list))
	}
	_, err = e.stations.View(ctxB, stationA)
	wantStatus(t, err, http.StatusNotFound, "B membuka stasiun A")
	planB := e.id(t, `SELECT id FROM rate_plans WHERE tenant_id=$1 AND console_type='PS4'`, tenantB)
	_, err = e.stations.Update(ctxB, stationA, request.StationRequest{Code: "X", Name: "Dibajak", ConsoleType: "PS4", RatePlanId: planB})
	wantStatus(t, err, http.StatusNotFound, "B mengubah stasiun A")
	wantStatus(t, e.stations.Delete(ctxB, stationA), http.StatusNotFound, "B menghapus stasiun A")
	// Tarif A tidak bisa dipakai di stasiun B; kode stasiun boleh sama antar rental.
	_, err = e.stations.Create(ctxB, request.StationRequest{Code: "TV01", Name: "TV 01", ConsoleType: "PS4", RatePlanId: planA})
	wantStatus(t, err, http.StatusBadRequest, "B memakai tarif A")
	stB, err := e.stations.Create(ctxB, request.StationRequest{Code: "TV01", Name: "TV 01 B", ConsoleType: "PS4", RatePlanId: planB})
	if err != nil {
		t.Fatalf("kode stasiun TV01 harus boleh dipakai rental lain: %v", err)
	}
	if v, err := e.stations.View(ctxA, stationA); err != nil || v.Name != "TV 01" || v.Session == nil {
		t.Fatalf("stasiun A harus utuh: %+v (%v)", v, err)
	}

	// ── Sesi ──
	_, err = e.sessions.Detail(ctxB, sessionA)
	wantStatus(t, err, http.StatusNotFound, "B membuka sesi A")
	_, err = e.sessions.Stop(ctxB, actorB, sessionA)
	wantStatus(t, err, http.StatusNotFound, "B menghentikan sesi A")
	_, err = e.sessions.Extend(ctxB, actorB, sessionA, request.ExtendSessionRequest{Minutes: 30})
	wantStatus(t, err, http.StatusNotFound, "B menambah waktu sesi A")
	_, err = e.sessions.Checkout(ctxB, actorB, sessionA, request.CheckoutRequest{PaymentMethod: "cash", Paid: 1e6})
	wantStatus(t, err, http.StatusNotFound, "B checkout sesi A")
	_, err = e.sessions.Move(ctxB, actorB, sessionA, request.MoveSessionRequest{StationId: stB.Id})
	wantStatus(t, err, http.StatusNotFound, "B memindah sesi A")
	_, err = e.sessions.Start(ctxB, actorB, stationA, request.StartSessionRequest{BillingMode: "open"})
	wantStatus(t, err, http.StatusNotFound, "B memulai sesi di stasiun A")
	_, err = e.sessions.Start(ctxB, actorB, stB.Id, request.StartSessionRequest{BillingMode: "package", PackageId: &pkgA})
	wantStatus(t, err, http.StatusBadRequest, "B memakai paket A")
	_, err = e.sessions.Start(ctxB, actorB, stB.Id, request.StartSessionRequest{BillingMode: "open", MemberId: &memberA.Id})
	wantStatus(t, err, http.StatusBadRequest, "B memakai member A")
	if h, _ := e.sessions.History(ctxB, time.Now().Add(-time.Hour), time.Now().Add(time.Hour)); len(h) != 0 {
		t.Fatalf("B melihat %d sesi A", len(h))
	}
	if d, err := e.sessions.Detail(ctxA, sessionA); err != nil || d.Status != entity.SessionRunning {
		t.Fatalf("sesi A harus tetap berjalan: %v %v", d.Status, err)
	}
	// Penomoran per rental: sesi pertama B bernomor ...-0001.
	viewB, err := e.sessions.Start(ctxB, actorB, stB.Id, request.StartSessionRequest{BillingMode: "open"})
	if err != nil {
		t.Fatal(err)
	}
	if !strings.HasSuffix(viewB.Session.Number, "-0001") {
		t.Fatalf("nomor sesi pertama B harus -0001, dapat %s", viewB.Session.Number)
	}
	_, err = e.sessions.AddOrder(ctxB, actorB, viewB.Session.Id, request.SessionOrderRequest{ProductId: productA, Qty: 1})
	wantStatus(t, err, http.StatusNotFound, "B memesan produk A")

	// ── Member ──
	if list, _ := e.members.List(ctxB, ""); len(list) != 0 {
		t.Fatalf("B melihat %d member A", len(list))
	}
	_, err = e.members.Detail(ctxB, memberA.Id)
	wantStatus(t, err, http.StatusNotFound, "B membuka member A")
	_, err = e.members.Update(ctxB, memberA.Id, request.MemberRequest{Name: "Dibajak"})
	wantStatus(t, err, http.StatusNotFound, "B mengubah member A")
	_, err = e.members.Topup(ctxB, actorB, memberA.Id, request.TopupRequest{Amount: 1000, PaymentMethod: "cash"})
	wantStatus(t, err, http.StatusNotFound, "B isi ulang member A")
	_, err = e.members.Adjust(ctxB, actorB, memberA.Id, request.AdjustBalanceRequest{Amount: -20000, Note: "x"})
	wantStatus(t, err, http.StatusNotFound, "B koreksi saldo member A")
	wantStatus(t, e.members.Delete(ctxB, memberA.Id), http.StatusNotFound, "B menghapus member A")
	if m, _ := e.members.Detail(ctxA, memberA.Id); m.Balance != 20000 || m.Name != "Member A" {
		t.Fatalf("member A harus utuh: %+v", m.MemberResponse)
	}
	// Kode member otomatis per rental.
	if mB, err := e.members.Create(ctxB, request.MemberRequest{Name: "Member B"}); err != nil || mB.Code != "M0001" {
		t.Fatalf("kode member pertama B harus M0001: %+v (%v)", mB, err)
	}

	// ── Transaksi & laporan ──
	if list, total, _, err := e.trx.List(ctxB, request.TransactionFilter{}); err != nil || total != 0 || len(list) != 0 {
		t.Fatalf("B melihat transaksi A: %d (%v)", total, err)
	}
	_, err = e.trx.Detail(ctxB, trxA.Id)
	wantStatus(t, err, http.StatusNotFound, "B membuka transaksi A")
	_, err = e.trx.Void(ctxB, actorB, trxA.Id)
	wantErr(t, err, "B membatalkan transaksi A")
	if d, err := e.trx.Detail(ctxA, trxA.Id); err != nil || d.Status != "paid" {
		t.Fatalf("transaksi A harus tetap lunas: %v %v", d.Status, err)
	}
	_, err = e.trx.Sale(ctxB, actorB, request.SaleRequest{Items: []request.SaleItemRequest{{ProductId: productA, Qty: 1}}, PaymentMethod: "qris"})
	wantStatus(t, err, http.StatusNotFound, "B menjual produk A")
	dashB, err := e.reports.Dashboard(ctxB)
	if err != nil || dashB.RevenueToday != 0 || dashB.TransactionsToday != 0 || dashB.DevicesTotal != 0 || len(dashB.RecentEvents) == 0 {
		t.Fatalf("dashboard B harus hanya berisi data B: %+v (%v)", dashB, err)
	}
	for _, ev := range dashB.RecentEvents {
		if ev.StationId != stB.Id {
			t.Fatalf("dashboard B memuat kejadian stasiun lain: %+v", ev)
		}
	}
	if dashA, _ := e.reports.Dashboard(ctxA); dashA.RevenueToday != trxA.Total {
		t.Fatalf("pendapatan A = %d, ingin %d", dashA.RevenueToday, trxA.Total)
	}

	// ── Shift: satu shift terbuka per rental ──
	if cur, _ := e.shifts.Current(ctxB); cur != nil {
		t.Fatal("B melihat shift A")
	}
	if _, err := e.shifts.Open(ctxB, actorB, request.OpenShiftRequest{}); err != nil {
		t.Fatalf("B harus bisa membuka shift sendiri walau A sedang buka shift: %v", err)
	}

	// ── Pengaturan & QRIS ──
	stBSet, err := e.catalog.GetSetting(ctxB)
	if err != nil || stBSet.BusinessName != "Rental Bunga" || stBSet.HasQris {
		t.Fatalf("pengaturan B: %+v (%v)", stBSet, err)
	}
	if q, err := e.catalog.GetQris(ctxB); err != nil || q.Image != "" {
		t.Fatalf("B melihat QRIS A: %q (%v)", q.Image, err)
	}
	if _, err := e.catalog.SaveSetting(ctxB, request.SettingRequest{BusinessName: "Rental Bunga Baru", WarnBeforeMinutes: 3}); err != nil {
		t.Fatal(err)
	}
	if _, err := e.catalog.SaveQris(ctxB, ""); err != nil {
		t.Fatal(err)
	}
	if stA, _ := e.catalog.GetSetting(ctxA); stA.BusinessName != "Sissi Game Center" || !stA.HasQris || stA.WarnBeforeMinutes != 5 {
		t.Fatalf("pengaturan/QRIS A ikut berubah: %+v", stA)
	}
	var tenantName string
	_ = e.db.QueryRow(context.Background(), `SELECT name FROM tenants WHERE id=$1`, tenantB).Scan(&tenantName)
	if tenantName != "Rental Bunga Baru" {
		t.Fatalf("nama tenant harus mengikuti nama rental, dapat %q", tenantName)
	}

	// ── Katalog ──
	_, err = e.catalog.UpdateRatePlan(ctxB, planA, request.RatePlanRequest{Name: "x", ConsoleType: "PS4", PricePerHour: 1})
	wantStatus(t, err, http.StatusNotFound, "B mengubah tarif A")
	wantStatus(t, e.catalog.DeleteRatePlan(ctxB, planA), http.StatusNotFound, "B menghapus tarif A")
	wantStatus(t, e.catalog.DeletePackage(ctxB, pkgA), http.StatusNotFound, "B menghapus paket A")
	wantStatus(t, e.catalog.DeleteProduct(ctxB, productA), http.StatusNotFound, "B menghapus produk A")
	_, err = e.catalog.UpdateProduct(ctxB, productA, request.ProductRequest{Name: "x", Price: 1})
	wantStatus(t, err, http.StatusNotFound, "B mengubah produk A")
	_, err = e.catalog.CreateRateRule(ctxB, planA, request.RateRuleRequest{Name: "x", Days: []int32{1}, StartMinute: 0, EndMinute: 60})
	wantStatus(t, err, http.StatusNotFound, "B menambah aturan di tarif A")

	// ── Booking ──
	_, err = e.bookings.Create(ctxB, actorB, request.BookingRequest{StationId: stationA, CustomerName: "x",
		StartAt: time.Now().Add(time.Hour), DurationMinutes: 60})
	wantStatus(t, err, http.StatusNotFound, "B booking stasiun A")
	bA, err := e.bookings.Create(ctxA, e.actor, request.BookingRequest{StationId: e.id(t, `SELECT id FROM stations WHERE code='TV02'`),
		CustomerName: "Andi", StartAt: time.Now().Add(time.Hour), DurationMinutes: 60})
	if err != nil {
		t.Fatal(err)
	}
	_, err = e.bookings.Cancel(ctxB, bA.Id)
	wantStatus(t, err, http.StatusNotFound, "B membatalkan booking A")
	if list, _ := e.bookings.List(ctxB, time.Now(), time.Now().Add(2*time.Hour)); len(list) != 0 {
		t.Fatalf("B melihat %d booking A", len(list))
	}

	// ── TV ──
	if list, _ := e.devices.List(ctxB); len(list) != 0 {
		t.Fatalf("B melihat %d TV A", len(list))
	}
	_, err = e.devices.Update(ctxB, deviceA.Id, request.UpdateDeviceRequest{Name: "Dibajak"})
	wantStatus(t, err, http.StatusNotFound, "B mengubah TV A")
	_, err = e.devices.Unpair(ctxB, deviceA.Id)
	wantStatus(t, err, http.StatusNotFound, "B melepas TV A")
	wantStatus(t, e.devices.Identify(ctxB, deviceA.Id), http.StatusNotFound, "B identify TV A")
	wantStatus(t, e.devices.TestHdmiInput(ctxB, deviceA.Id, ""), http.StatusNotFound, "B test-input TV A")
	wantStatus(t, e.devices.Message(ctxB, actorB, deviceA.Id, "halo"), http.StatusNotFound, "B kirim pesan ke TV A")
	wantStatus(t, e.devices.Delete(ctxB, deviceA.Id), http.StatusNotFound, "B menghapus TV A")
	if d, err := e.devices.Authenticate(context.Background(), reg.Token); err != nil || d.TenantId == nil || *d.TenantId != entity.DefaultTenantID ||
		d.StationId == nil || *d.StationId != stationA {
		t.Fatalf("TV A harus tetap terpasang di A: %+v (%v)", d, err)
	}

	// ── Pengguna ──
	users, _ := e.auth.ListUsers(ctxB)
	if len(users) != 1 || users[0].Username != "bunga@example.com" {
		t.Fatalf("B harus hanya melihat akunnya sendiri: %+v", users)
	}
	_, err = e.auth.UpdateUser(ctxB, kasirA, request.UserRequest{Name: "x", Username: "kasir", Role: "owner"})
	wantStatus(t, err, http.StatusNotFound, "B mengubah kasir A")
	wantStatus(t, e.auth.DeleteUser(ctxB, actorB, kasirA), http.StatusNotFound, "B menghapus kasir A")
	_, err = e.auth.CreateUser(ctxB, request.UserRequest{Name: "Kasir B", Username: "Kasir", Password: "kasirB123", Role: "kasir"})
	wantStatus(t, err, http.StatusConflict, "username global ganda")
	if err.Error() != "Username sudah dipakai, coba yang lain" {
		t.Fatalf("pesan username ganda: %q", err.Error())
	}
	kasirB, err := e.auth.CreateUser(ctxB, request.UserRequest{Name: "Kasir B", Username: "kasir.bunga", Password: "kasirB123", Role: "kasir"})
	if err != nil {
		t.Fatal(err)
	}
	var kasirTenant uuid.UUID
	_ = e.db.QueryRow(context.Background(), `SELECT tenant_id FROM users WHERE id=$1`, kasirB.Id).Scan(&kasirTenant)
	if kasirTenant != tenantB {
		t.Fatalf("kasir buatan pemilik B harus milik tenant B, dapat %s", kasirTenant)
	}

	// ── Tanpa tenant di ctx: repository menolak ──
	if _, err := e.stations.ListViews(context.Background()); !errors.Is(err, repository.ErrNoTenant) {
		t.Fatalf("tanpa tenant harus ErrNoTenant, dapat %v", err)
	}

	// ── Database menolak relasi lintas tenant walau service kebobolan ──
	if _, err := e.db.Exec(context.Background(), `INSERT INTO sessions (tenant_id, number, station_id, billing_mode, status, started_at)
		VALUES ($1, 'X-1', $2, 'open', 'running', NOW())`, tenantB, stationA); err == nil {
		t.Fatal("FK komposit harus menolak sesi B di stasiun A")
	}
}

func TestPairingBindsDeviceToCallerTenant(t *testing.T) {
	e := newTestEnv(t)
	ctxA := e.ctx
	ctxB, tenantB := e.register(t, "Rental Cempaka", "cempaka@example.com", "10.2.0.1")
	planB := e.id(t, `SELECT id FROM rate_plans WHERE tenant_id=$1 AND console_type='PS5'`, tenantB)
	stB, err := e.stations.Create(ctxB, request.StationRequest{Code: "PS5-1", Name: "PS5 Satu", ConsoleType: "PS5", RatePlanId: planB})
	if err != nil {
		t.Fatal(err)
	}

	reg, err := e.devices.Register(context.Background(), request.DeviceRegisterRequest{Model: "Mi TV"}, "127.0.0.1")
	if err != nil {
		t.Fatal(err)
	}
	device, _ := e.devices.Authenticate(context.Background(), reg.Token)
	if device.TenantId != nil {
		t.Fatal("TV baru belum boleh punya tenant")
	}
	state, err := e.devices.State(context.Background(), device)
	if err != nil || state.Paired || state.BusinessName != "Sissi Billing" || state.PairCode == nil {
		t.Fatalf("state TV belum dipasangkan harus netral: %+v (%v)", state, err)
	}
	// TV yang menunggu pairing tidak tampil di daftar rental mana pun.
	for _, ctx := range []context.Context{ctxA, ctxB} {
		if list, _ := e.devices.List(ctx); len(list) != 0 {
			t.Fatalf("TV yang belum dipasangkan tidak boleh tampil: %d", len(list))
		}
	}

	// B mengklaim dengan kode; tidak bisa ke stasiun A.
	_, err = e.devices.Pair(ctxB, request.PairDeviceRequest{PairCode: reg.PairCode, StationId: e.id(t, `SELECT id FROM stations WHERE code='TV01'`)})
	wantStatus(t, err, http.StatusNotFound, "B memasang TV ke stasiun A")
	paired, err := e.devices.Pair(ctxB, request.PairDeviceRequest{PairCode: reg.PairCode, StationId: stB.Id})
	if err != nil {
		t.Fatal(err)
	}
	device, _ = e.devices.Authenticate(context.Background(), reg.Token)
	if device.TenantId == nil || *device.TenantId != tenantB || paired.StationName != "PS5 Satu" {
		t.Fatalf("TV harus milik B: %+v", device)
	}
	state, _ = e.devices.State(context.Background(), device)
	if !state.Paired || state.BusinessName != "Rental Cempaka" || state.Station == nil || state.Station.Id != stB.Id || len(state.Packages) != 3 {
		t.Fatalf("state TV harus memakai data B: %+v", state)
	}
	// Kode yang sama tidak bisa diklaim lagi oleh A.
	_, err = e.devices.Pair(ctxA, request.PairDeviceRequest{PairCode: reg.PairCode, StationId: e.id(t, `SELECT id FROM stations WHERE code='TV01'`)})
	wantStatus(t, err, http.StatusNotFound, "A mengklaim kode yang sudah dipakai B")
	if list, _ := e.devices.List(ctxB); len(list) != 1 {
		t.Fatalf("B harus melihat 1 TV, dapat %d", len(list))
	}
	if list, _ := e.devices.List(ctxA); len(list) != 0 {
		t.Fatalf("A tidak boleh melihat TV B, dapat %d", len(list))
	}

	// Panggilan dari TV masuk ke B saja.
	if _, err := e.devices.Call(context.Background(), device, request.DeviceCallRequest{Kind: "help"}); err != nil {
		t.Fatal(err)
	}
	if calls, _ := e.devices.Calls(ctxB, ""); len(calls) != 1 || calls[0].StationName != "PS5 Satu" {
		t.Fatalf("panggilan harus masuk ke B: %+v", calls)
	}
	if calls, _ := e.devices.Calls(ctxA, ""); len(calls) != 0 {
		t.Fatalf("A melihat %d panggilan B", len(calls))
	}

	// Lepas: kembali tanpa tenant, kode baru, nama kembali ke model.
	out, err := e.devices.Unpair(ctxB, paired.Id)
	if err != nil {
		t.Fatal(err)
	}
	device, _ = e.devices.Authenticate(context.Background(), reg.Token)
	if device.TenantId != nil || device.StationId != nil || device.PairCode == nil || *device.PairCode == reg.PairCode || device.Name != "Mi TV" {
		t.Fatalf("TV yang dilepas harus kembali netral: %+v", device)
	}
	if out.PairCode == nil || *out.PairCode != *device.PairCode {
		t.Fatalf("respons unpair harus membawa kode baru: %+v", out)
	}
	if list, _ := e.devices.List(ctxB); len(list) != 0 {
		t.Fatalf("TV yang dilepas tidak boleh tampil lagi di B: %d", len(list))
	}
	if _, err := e.devices.Call(context.Background(), device, request.DeviceCallRequest{Kind: "help"}); err == nil {
		t.Fatal("TV yang belum dipasangkan tidak boleh memanggil kasir")
	}
	// Riwayat panggilan tetap milik B.
	if calls, _ := e.devices.Calls(ctxB, ""); len(calls) != 1 {
		t.Fatalf("riwayat panggilan B harus tetap ada: %d", len(calls))
	}
	// A sekarang bisa mengklaimnya dengan kode baru.
	if _, err := e.devices.Pair(ctxA, request.PairDeviceRequest{PairCode: *device.PairCode, StationId: e.id(t, `SELECT id FROM stations WHERE code='TV01'`)}); err != nil {
		t.Fatalf("A harus bisa memasang TV dengan kode baru: %v", err)
	}

	// Stasiun dihapus: TV-nya kembali menunggu pairing dengan kode baru.
	if err := e.stations.Delete(ctxA, e.id(t, `SELECT id FROM stations WHERE code='TV01'`)); err != nil {
		t.Fatal(err)
	}
	device, _ = e.devices.Authenticate(context.Background(), reg.Token)
	if device.TenantId != nil || device.PairCode == nil {
		t.Fatalf("TV dari stasiun yang dihapus harus kembali menunggu pairing: %+v", device)
	}
}

func TestSchedulerAcrossTenants(t *testing.T) {
	e := newTestEnv(t)
	ctxA := e.ctx
	ctxB, tenantB := e.register(t, "Rental Dahlia", "dahlia@example.com", "10.3.0.1")
	var ownerB uuid.UUID
	_ = e.db.QueryRow(context.Background(), `SELECT id FROM users WHERE tenant_id=$1`, tenantB).Scan(&ownerB)
	actorB := helper.Actor{Id: ownerB, Name: "Pemilik B", Role: entity.RoleOwner}
	planB := e.id(t, `SELECT id FROM rate_plans WHERE tenant_id=$1 AND console_type='PS4'`, tenantB)
	stB, err := e.stations.Create(ctxB, request.StationRequest{Code: "A1", Name: "Meja A1", ConsoleType: "PS4", RatePlanId: planB})
	if err != nil {
		t.Fatal(err)
	}
	// B: peringatan 2 menit sebelum habis, masa tunggu booking 30 menit.
	if _, err := e.catalog.SaveSetting(ctxB, request.SettingRequest{BusinessName: "Rental Dahlia", WarnBeforeMinutes: 2, BookingHoldMinutes: 30}); err != nil {
		t.Fatal(err)
	}

	// Sisa 3 menit: A (batas 5 menit) diperingatkan, B (batas 2 menit) belum.
	sa, err := e.sessions.Start(ctxA, e.actor, e.id(t, `SELECT id FROM stations WHERE code='TV01'`), request.StartSessionRequest{BillingMode: "package", Minutes: 10})
	if err != nil {
		t.Fatal(err)
	}
	sb, err := e.sessions.Start(ctxB, actorB, stB.Id, request.StartSessionRequest{BillingMode: "package", Minutes: 10})
	if err != nil {
		t.Fatal(err)
	}
	e.exec(t, `UPDATE sessions SET started_at = NOW() - interval '7 minutes' WHERE id = ANY($1)`, []uuid.UUID{sa.Session.Id, sb.Session.Id})
	e.sessions.ProcessTimers(context.Background())
	var warnedA, warnedB bool
	_ = e.db.QueryRow(context.Background(), `SELECT warned_at IS NOT NULL FROM sessions WHERE id=$1`, sa.Session.Id).Scan(&warnedA)
	_ = e.db.QueryRow(context.Background(), `SELECT warned_at IS NOT NULL FROM sessions WHERE id=$1`, sb.Session.Id).Scan(&warnedB)
	if !warnedA || warnedB {
		t.Fatalf("peringatan harus mengikuti pengaturan masing-masing: A=%v B=%v", warnedA, warnedB)
	}
	// Waktu habis di kedua rental.
	e.exec(t, `UPDATE sessions SET started_at = NOW() - interval '11 minutes' WHERE id = ANY($1)`, []uuid.UUID{sa.Session.Id, sb.Session.Id})
	e.sessions.ProcessTimers(context.Background())
	for _, c := range []struct {
		ctx context.Context
		id  uuid.UUID
	}{{ctxA, sa.Session.Id}, {ctxB, sb.Session.Id}} {
		if d, err := e.sessions.Detail(c.ctx, c.id); err != nil || d.Status != entity.SessionEnded {
			t.Fatalf("sesi harus berhenti otomatis di setiap rental: %v (%v)", d.Status, err)
		}
	}

	// Booking telat 20 menit: A (tunggu 15) no_show, B (tunggu 30) masih booked.
	bA, err := e.bookings.Create(ctxA, e.actor, request.BookingRequest{StationId: e.id(t, `SELECT id FROM stations WHERE code='TV03'`),
		CustomerName: "Telat A", StartAt: time.Now().Add(-20 * time.Minute), DurationMinutes: 60})
	if err != nil {
		t.Fatal(err)
	}
	stB2, _ := e.stations.Create(ctxB, request.StationRequest{Code: "A2", Name: "Meja A2", ConsoleType: "PS4", RatePlanId: planB})
	bB, err := e.bookings.Create(ctxB, actorB, request.BookingRequest{StationId: stB2.Id, CustomerName: "Telat B",
		StartAt: time.Now().Add(-20 * time.Minute), DurationMinutes: 60})
	if err != nil {
		t.Fatal(err)
	}
	e.bookings.ExpireNoShows(context.Background())
	var statusA, statusB string
	_ = e.db.QueryRow(context.Background(), `SELECT status FROM bookings WHERE id=$1`, bA.Id).Scan(&statusA)
	_ = e.db.QueryRow(context.Background(), `SELECT status FROM bookings WHERE id=$1`, bB.Id).Scan(&statusB)
	if statusA != entity.BookingNoShow || statusB != entity.BookingBooked {
		t.Fatalf("masa tunggu booking per rental: A=%s B=%s", statusA, statusB)
	}
}
