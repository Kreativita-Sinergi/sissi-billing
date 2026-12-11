package service

import (
	"testing"
	"time"

	"sissi-billing/data/request"
	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/repository"
)

func (e *testEnv) memberTime() MemberTimeService {
	return NewMemberTimeService(repository.NewTxManager(e.db), repository.NewMemberRepository(e.db), repository.NewPricingRepository(e.db),
		repository.NewTransactionRepository(e.db), repository.NewSettingRepository(e.db), repository.NewNumberRepository(e.db),
		NewRealtimeService(e.hub, e.stations, repository.NewDeviceRepository(e.db), repository.NewSettingRepository(e.db),
			repository.NewPricingRepository(e.db), repository.NewProductRepository(e.db)))
}

// Kasir PS tidak boleh mengatur PC warnet (dan sebaliknya); pemilik boleh semua.
func TestCashierStationScope(t *testing.T) {
	e := newTestEnv(t)
	ctx := e.ctx
	plan, err := e.catalog.CreateRatePlan(ctx, request.RatePlanRequest{Name: "PC Reguler", ConsoleType: "PC Reguler", PricePerHour: 5000, RoundingMinutes: 1})
	if err != nil {
		t.Fatal(err)
	}
	pc, err := e.stations.Create(ctx, request.StationRequest{Code: "pc01", Name: "PC 01", Kind: entity.StationKindPC, ConsoleType: "PC Reguler", RatePlanId: plan.Id})
	if err != nil {
		t.Fatal(err)
	}
	ps := e.id(t, `SELECT id FROM stations WHERE code='TV01'`)

	kasirPS := e.actor
	kasirPS.Scope = entity.ScopeConsole
	kasirPC := e.actor
	kasirPC.Scope = entity.ScopePC

	if _, err := e.sessions.Start(ctx, kasirPS, pc.Id, request.StartSessionRequest{BillingMode: "open"}); err == nil {
		t.Fatal("kasir PS tidak boleh memulai PC")
	}
	view, err := e.sessions.Start(ctx, kasirPC, pc.Id, request.StartSessionRequest{BillingMode: "open"})
	if err != nil {
		t.Fatal(err)
	}
	if _, err := e.sessions.Stop(ctx, kasirPS, view.Session.Id); err == nil {
		t.Fatal("kasir PS tidak boleh menghentikan sesi PC")
	}
	if _, err := e.sessions.Start(ctx, kasirPC, ps, request.StartSessionRequest{BillingMode: "open"}); err == nil {
		t.Fatal("kasir PC tidak boleh memulai PlayStation")
	}
	owner := helper.Actor{Id: e.actor.Id, Name: "Pemilik", Role: entity.RoleOwner, Scope: entity.ScopeConsole}
	if _, err := e.sessions.Stop(ctx, owner, view.Session.Id); err != nil {
		t.Fatalf("pemilik selalu boleh: %v", err)
	}

	// Billing PC dimatikan: stasiun PC tidak bisa dimulai.
	off := false
	if _, err := e.catalog.SaveSetting(ctx, request.SettingRequest{BusinessName: "Rental", EnablePc: &off}); err != nil {
		t.Fatal(err)
	}
	pc2, err := e.stations.Create(ctx, request.StationRequest{Code: "pc02", Name: "PC 02", Kind: entity.StationKindPC, ConsoleType: "PC Reguler", RatePlanId: plan.Id})
	if err != nil {
		t.Fatal(err)
	}
	if _, err := e.sessions.Start(ctx, owner, pc2.Id, request.StartSessionRequest{BillingMode: "open"}); err == nil {
		t.Fatal("billing PC mati: sesi PC tidak boleh dimulai")
	}
	if _, err := e.catalog.SaveSetting(ctx, request.SettingRequest{BusinessName: "Rental", EnableConsole: &off}); err == nil {
		t.Fatal("PS & PC tidak boleh mati bersamaan")
	}
}

// Member membeli saldo waktu, main sebagian, berhenti: sisanya kembali.
func TestMemberTimeBalance(t *testing.T) {
	e := newTestEnv(t)
	ctx := e.ctx
	mt := e.memberTime()
	station := e.id(t, `SELECT id FROM stations WHERE code='TV01'`)
	m, err := e.members.Create(ctx, request.MemberRequest{Name: "Andi"})
	if err != nil {
		t.Fatal(err)
	}

	trx, err := mt.Buy(ctx, e.actor, m.Id, request.BuyMemberTimeRequest{Minutes: 120, Price: 15000, PaymentMethod: "cash", Paid: 20000})
	if err != nil {
		t.Fatal(err)
	}
	if trx.Total != 15000 || trx.RentalAmount != 15000 || trx.ChangeAmount != 5000 || *trx.MemberTimeMinutes != 120 {
		t.Fatalf("beli saldo waktu salah: %+v", trx)
	}

	view, err := e.sessions.Start(ctx, e.actor, station, request.StartSessionRequest{BillingMode: "package", MemberId: &m.Id, UseMemberTime: true})
	if err != nil {
		t.Fatal(err)
	}
	s := view.Session
	if s.BookedMinutes != 120 || s.MemberMinutes != 120 || s.RentalAmount != 0 {
		t.Fatalf("sesi saldo waktu salah: %+v", s)
	}
	detail, _ := e.members.Detail(ctx, m.Id)
	if detail.TimeMinutes != 0 {
		t.Fatalf("saldo waktu harus terpakai semua, sisa %d", detail.TimeMinutes)
	}

	// Sudah main 45 menit lalu dihentikan: 75 menit kembali.
	e.exec(t, `UPDATE sessions SET started_at = started_at - interval '45 minutes' WHERE id=$1`, s.Id)
	if _, err := e.sessions.Stop(ctx, e.actor, s.Id); err != nil {
		t.Fatal(err)
	}
	detail, _ = e.members.Detail(ctx, m.Id)
	if detail.TimeMinutes != 75 {
		t.Fatalf("sisa waktu harus kembali 75 menit, dapat %d", detail.TimeMinutes)
	}
	// Menghentikan lagi / checkout tidak mengembalikan dua kali.
	paid, err := e.sessions.Checkout(ctx, e.actor, s.Id, request.CheckoutRequest{PaymentMethod: "cash"})
	if err != nil {
		t.Fatal(err)
	}
	if paid.Total != 0 {
		t.Fatalf("main pakai saldo waktu tidak ditagih lagi, total %d", paid.Total)
	}
	detail, _ = e.members.Detail(ctx, m.Id)
	if detail.TimeMinutes != 75 || len(detail.TimeLedger) != 3 {
		t.Fatalf("saldo akhir salah: %d menit, %d mutasi", detail.TimeMinutes, len(detail.TimeLedger))
	}

	// Main lagi 30 menit dari sisa, lalu dibatalkan: semua kembali.
	view, err = e.sessions.Start(ctx, e.actor, station, request.StartSessionRequest{BillingMode: "package", MemberId: &m.Id, UseMemberTime: true, Minutes: 30})
	if err != nil {
		t.Fatal(err)
	}
	if _, err := e.sessions.Cancel(ctx, e.actor, view.Session.Id); err != nil {
		t.Fatal(err)
	}
	detail, _ = e.members.Detail(ctx, m.Id)
	if detail.TimeMinutes != 75 {
		t.Fatalf("batal harus mengembalikan semua, dapat %d", detail.TimeMinutes)
	}

	// Transaksi pembelian dibatalkan: saldo waktu yang tersisa ditarik.
	if _, err := e.trx.Void(ctx, e.actor, trx.Id); err != nil {
		t.Fatal(err)
	}
	detail, _ = e.members.Detail(ctx, m.Id)
	if detail.TimeMinutes != 0 {
		t.Fatalf("batal beli harus menarik saldo waktu, sisa %d", detail.TimeMinutes)
	}
	if _, err := e.sessions.Start(ctx, e.actor, station, request.StartSessionRequest{BillingMode: "package", MemberId: &m.Id, UseMemberTime: true}); err == nil {
		t.Fatal("saldo waktu kosong tidak boleh dipakai")
	}

	// Rekap bulanan memuat pembelian (yang kemudian dibatalkan).
	rec, err := e.reports.Monthly(ctx, time.Now().Year())
	if err != nil {
		t.Fatal(err)
	}
	cur := rec.Months[int(time.Now().Month())-1]
	if len(rec.Months) != 12 || cur.Voided != 1 || rec.Total.Voided != 1 {
		t.Fatalf("rekap bulanan salah: %+v", cur)
	}
}
