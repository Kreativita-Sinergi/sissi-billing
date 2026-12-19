package service

import (
	"testing"

	"sissi-billing/data/request"
	"sissi-billing/entity"
	"sissi-billing/helper"
)

// Bayar di muka: bayar saat mulai, pesanan & tambah waktu dibayar di
// tengah sesi, lalu sesi selesai sendiri saat waktunya habis.
func TestPrepaidPackageClosesItselfWhenTimeIsUp(t *testing.T) {
	e := newTestEnv(t)
	ctx := e.ctx
	station := e.id(t, `SELECT id FROM stations WHERE code='TV01'`)
	pkg := e.id(t, `SELECT id FROM packages WHERE console_type='PS4' AND duration_minutes=60`)
	product := e.id(t, `SELECT id FROM products WHERE name='Indomie Goreng'`)

	view, err := e.sessions.Start(ctx, e.actor, station, request.StartSessionRequest{
		BillingMode: "package", PackageId: &pkg, CustomerName: "Budi",
		Pay: &request.CheckoutRequest{PaymentMethod: "cash", Paid: 10000},
	})
	if err != nil {
		t.Fatal(err)
	}
	if view.Transaction == nil || view.Transaction.Total != 8000 || view.Transaction.ChangeAmount != 2000 {
		t.Fatalf("transaksi bayar di muka salah: %+v", view.Transaction)
	}
	sess := view.Session
	if !sess.Prepaid || sess.RentalPaid != 8000 || sess.AmountDue != 0 || sess.PaidAmount != 8000 || view.Status != entity.SessionRunning {
		t.Fatalf("sesi bayar di muka salah: %+v", sess)
	}
	sid := sess.Id

	// Pesanan di tengah main jadi kekurangan, lalu dibayar tanpa stop.
	detail, err := e.sessions.AddOrder(ctx, e.actor, sid, request.SessionOrderRequest{ProductId: product, Qty: 2})
	if err != nil {
		t.Fatal(err)
	}
	if detail.AmountDue != 16000 {
		t.Fatalf("kekurangan pesanan harus Rp16.000, dapat %d", detail.AmountDue)
	}
	view, err = e.sessions.Pay(ctx, e.actor, sid, request.CheckoutRequest{PaymentMethod: "qris"})
	if err != nil {
		t.Fatal(err)
	}
	if view.Transaction == nil || view.Transaction.FnbAmount != 16000 || view.Transaction.RentalAmount != 0 ||
		view.Status != entity.SessionRunning || view.Session.AmountDue != 0 || !view.Session.Orders[0].Paid {
		t.Fatalf("bayar pesanan salah: trx=%+v sesi=%+v", view.Transaction, view.Session)
	}
	if _, err := e.sessions.Pay(ctx, e.actor, sid, request.CheckoutRequest{PaymentMethod: "cash"}); err == nil {
		t.Fatal("sesi yang sudah lunas tidak boleh dibayar lagi")
	}
	if _, err := e.sessions.RemoveOrder(ctx, e.actor, sid, view.Session.Orders[0].Id); err == nil {
		t.Fatal("pesanan yang sudah dibayar tidak boleh dihapus")
	}

	// Tambah 30 menit langsung dibayar.
	view, err = e.sessions.Extend(ctx, e.actor, sid, request.ExtendSessionRequest{
		Minutes: 30, Pay: &request.CheckoutRequest{PaymentMethod: "cash", Paid: 4000},
	})
	if err != nil {
		t.Fatal(err)
	}
	if view.Transaction == nil || view.Transaction.RentalAmount != 4000 || view.Session.AmountDue != 0 || view.Session.RentalPaid != 12000 {
		t.Fatalf("tambah waktu bayar di muka salah: trx=%+v sesi=%+v", view.Transaction, view.Session)
	}

	// Waktu habis: sesi selesai sendiri, stasiun kosong lagi.
	e.exec(t, `UPDATE sessions SET started_at = NOW() - interval '91 minutes' WHERE id=$1`, sid)
	e.sessions.ProcessTimers(ctx)
	got, err := e.sessions.Detail(ctx, sid)
	if err != nil {
		t.Fatal(err)
	}
	if got.Status != entity.SessionPaid {
		t.Fatalf("sesi bayar di muka harus selesai sendiri saat waktu habis, dapat %s", got.Status)
	}
	st, err := e.stations.View(ctx, station)
	if err != nil || st.Session != nil {
		t.Fatalf("stasiun harus kosong lagi: %+v (%v)", st.Session, err)
	}
	var count, total, played int64
	if err := e.db.QueryRow(ctx, `SELECT COUNT(*), SUM(total), SUM(play_seconds) FROM transactions WHERE session_id=$1 AND status='paid'`, sid).
		Scan(&count, &total, &played); err != nil {
		t.Fatal(err)
	}
	if count != 3 || total != 28000 || played < 90*60-5 || played > 90*60+5 {
		t.Fatalf("transaksi sesi: %d transaksi, total %d, main %d detik", count, total, played)
	}
}

// Tambah waktu yang belum dibayar: saat waktu habis sesi menunggu di kasir
// dan checkout hanya menagih kekurangannya.
func TestPrepaidWithUnpaidExtensionWaitsForCheckout(t *testing.T) {
	e := newTestEnv(t)
	ctx := e.ctx
	station := e.id(t, `SELECT id FROM stations WHERE code='TV02'`)
	view, err := e.sessions.Start(ctx, e.actor, station, request.StartSessionRequest{
		BillingMode: "package", Minutes: 10, Pay: &request.CheckoutRequest{PaymentMethod: "transfer"},
	})
	if err != nil {
		t.Fatal(err)
	}
	sid := view.Session.Id
	paidFirst := view.Transaction.Total
	if view, err = e.sessions.Extend(ctx, e.actor, sid, request.ExtendSessionRequest{Minutes: 10}); err != nil {
		t.Fatal(err)
	}
	if view.Transaction != nil || view.Session.AmountDue != paidFirst {
		t.Fatalf("tambah waktu tanpa bayar harus jadi kekurangan %d, dapat %d", paidFirst, view.Session.AmountDue)
	}
	e.exec(t, `UPDATE sessions SET started_at = NOW() - interval '21 minutes' WHERE id=$1`, sid)
	e.sessions.ProcessTimers(ctx)
	got, _ := e.sessions.Detail(ctx, sid)
	if got.Status != entity.SessionEnded || got.AmountDue != paidFirst {
		t.Fatalf("sesi dengan kekurangan harus menunggu di kasir: %s / %d", got.Status, got.AmountDue)
	}
	trx, err := e.sessions.Checkout(ctx, e.actor, sid, request.CheckoutRequest{PaymentMethod: "cash", Paid: 50000})
	if err != nil {
		t.Fatal(err)
	}
	if trx.Total != paidFirst || trx.RentalAmount != paidFirst {
		t.Fatalf("checkout hanya menagih kekurangan %d, dapat %d", paidFirst, trx.Total)
	}
}

// Stop lebih awal: sesi bayar di muka langsung selesai (tidak ada
// pengembalian otomatis); sesi biasa tetap menunggu dibayar.
func TestPrepaidStopEarlyAndCancelRefunds(t *testing.T) {
	e := newTestEnv(t)
	ctx := e.ctx
	station := e.id(t, `SELECT id FROM stations WHERE code='TV03'`)
	view, err := e.sessions.Start(ctx, e.actor, station, request.StartSessionRequest{
		BillingMode: "package", Minutes: 60, Pay: &request.CheckoutRequest{PaymentMethod: "cash", Paid: 100000},
	})
	if err != nil {
		t.Fatal(err)
	}
	if view, err = e.sessions.Stop(ctx, e.actor, view.Session.Id); err != nil {
		t.Fatal(err)
	}
	if view.Session != nil || view.Status != StationIdle {
		t.Fatalf("stop sesi lunas harus langsung mengosongkan stasiun: %s %+v", view.Status, view.Session)
	}

	// Batal: pembayaran di muka ikut dibatalkan, stok pesanan kembali.
	product := e.id(t, `SELECT id FROM products WHERE name='Indomie Goreng'`)
	var stockBefore int
	_ = e.db.QueryRow(ctx, `SELECT stock FROM products WHERE id=$1`, product).Scan(&stockBefore)
	view, err = e.sessions.Start(ctx, e.actor, station, request.StartSessionRequest{
		BillingMode: "package", Minutes: 60, Pay: &request.CheckoutRequest{PaymentMethod: "cash", Paid: 100000},
	})
	if err != nil {
		t.Fatal(err)
	}
	sid := view.Session.Id
	first := view.Transaction.Id
	if _, err := e.sessions.AddOrder(ctx, e.actor, sid, request.SessionOrderRequest{ProductId: product, Qty: 1}); err != nil {
		t.Fatal(err)
	}
	if _, err := e.sessions.Pay(ctx, e.actor, sid, request.CheckoutRequest{PaymentMethod: "cash", Paid: 8000}); err != nil {
		t.Fatal(err)
	}
	if _, err := e.trx.Void(ctx, e.actor, first); err == nil {
		t.Fatal("transaksi sesi yang masih main tidak boleh dibatalkan sendiri")
	}
	if _, err := e.sessions.Cancel(ctx, e.actor, sid); err != nil {
		t.Fatal(err)
	}
	var paid, voided, stock int
	_ = e.db.QueryRow(ctx, `SELECT COUNT(*) FILTER (WHERE status='paid'), COUNT(*) FILTER (WHERE status='void') FROM transactions WHERE session_id=$1`, sid).
		Scan(&paid, &voided)
	_ = e.db.QueryRow(ctx, `SELECT stock FROM products WHERE id=$1`, product).Scan(&stock)
	if paid != 0 || voided != 2 || stock != stockBefore {
		t.Fatalf("batal: lunas=%d batal=%d stok=%d (awal %d)", paid, voided, stock, stockBefore)
	}

	// Argo dan saldo waktu member tidak bisa dibayar di muka.
	if _, err := e.sessions.Start(ctx, e.actor, station, request.StartSessionRequest{
		BillingMode: "open", Pay: &request.CheckoutRequest{PaymentMethod: "cash", Paid: 100000},
	}); err == nil {
		t.Fatal("argo tidak boleh bayar di muka")
	} else if _, ok := err.(*helper.AppError); !ok {
		t.Fatalf("argo harus ditolak dengan pesan, dapat %v", err)
	}
}
