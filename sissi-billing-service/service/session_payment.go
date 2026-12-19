package service

import (
	"context"
	"fmt"
	"strings"
	"time"

	"sissi-billing/data/request"
	"sissi-billing/data/response"
	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/helper/mapper"

	"github.com/google/uuid"
)

// Bayar di muka (paket): sesi bisa dibayar saat dimulai, saat tambah waktu,
// atau kapan saja lewat Pay tanpa menghentikan sesi. Setiap pembayaran
// membuat satu transaksi berisi bagian tagihan yang belum dibayar:
// sisa sewa (Session.RentalPaid mencatat sewa yang sudah dibayar) dan
// pesanan yang belum punya transaction_id. Sesi bayar di muka yang berhenti
// tanpa kekurangan langsung selesai, tanpa ke kasir lagi.

const EventPrepaid = "prepaid"

// sessionDue: bagian tagihan sesi yang belum dibayar.
type sessionDue struct {
	rental int64
	orders []entity.SessionOrder
	fnb    int64
}

func (d sessionDue) amount() int64 { return d.rental + d.fnb }
func (d sessionDue) empty() bool   { return d.rental == 0 && len(d.orders) == 0 }

// rentalSoFar: sewa sesi saat ini. Sesi argo baru punya tagihan setelah
// dihentikan.
func rentalSoFar(sess entity.Session) int64 {
	if sess.Status == entity.SessionEnded || sess.BillingMode != entity.BillingPackage {
		return sess.RentalAmount
	}
	return sess.BookedAmount
}

func (s *sessionService) dueOf(ctx context.Context, sess entity.Session) (sessionDue, error) {
	orders, err := s.sessions.FindOrders(ctx, sess.Id)
	if err != nil {
		return sessionDue{}, err
	}
	d := sessionDue{rental: max(0, rentalSoFar(sess)-sess.RentalPaid)}
	for _, o := range orders {
		if o.TransactionId == nil {
			d.orders = append(d.orders, o)
			d.fnb += o.Price * int64(o.Qty)
		}
	}
	return d, nil
}

// chargeDue membuat transaksi untuk tagihan sesi yang belum dibayar dan
// menandainya lunas. closing: pembayaran terakhir (sesi lalu selesai), yang
// membawa waktu main untuk laporan. Panggil di dalam transaksi; sess belum
// disimpan.
func (s *sessionService) chargeDue(ctx context.Context, actor helper.Actor, sess *entity.Session, in request.CheckoutRequest,
	now time.Time, closing bool) (entity.Transaction, []entity.TransactionItem, *balancePayer, error) {
	station, _ := s.stations.FindById(ctx, sess.StationId)
	setting, err := s.settings.Get(ctx)
	if err != nil {
		return entity.Transaction{}, nil, nil, err
	}
	due, err := s.dueOf(ctx, *sess)
	if err != nil {
		return entity.Transaction{}, nil, nil, err
	}
	played := sess.PlayedSeconds(now)
	var items []entity.TransactionItem
	// Pembayaran pertama selalu memuat baris sewa (juga Rp0, mis. saldo
	// waktu member) supaya struknya menyebut stasiun & durasi.
	if due.rental > 0 || sess.RentalPaid == 0 {
		name := "Sewa " + station.Name + " · " + formatMinutes(int((played+59)/60))
		switch {
		case sess.RentalPaid > 0:
			name = "Sewa " + station.Name + " · tambahan waktu (total " + formatMinutes(sess.BookedMinutes) + ")"
		case sess.BillingMode == entity.BillingPackage:
			name = "Sewa " + station.Name + " · " + sess.PackageName + " (" + formatMinutes(sess.BookedMinutes) + ")"
		}
		items = append(items, entity.TransactionItem{Kind: "rental", Name: name, Qty: 1, Price: due.rental, Subtotal: due.rental})
	}
	grouped := map[string]int{}
	paidOrders := make([]uuid.UUID, 0, len(due.orders))
	for _, o := range due.orders {
		paidOrders = append(paidOrders, o.Id)
		key := fmt.Sprintf("%s:%d:%v", o.ProductId.String(), o.Price, o.IsCombo)
		if idx, ok := grouped[key]; ok {
			items[idx].Qty += o.Qty
			items[idx].Subtotal += o.Price * int64(o.Qty)
			continue
		}
		pid := o.ProductId
		name := o.ProductName
		if o.IsCombo {
			name += " (Paket Kombo)"
		}
		grouped[key] = len(items)
		items = append(items, entity.TransactionItem{
			Kind: "product", ProductId: &pid, Name: name, Qty: o.Qty, Price: o.Price, Subtotal: o.Price * int64(o.Qty),
		})
	}
	subtotal := due.amount()
	memberID := in.MemberId
	if memberID == nil {
		memberID = sess.MemberId
	}
	payer, err := prepareMemberCheckout(ctx, s.members, setting, memberID, in.PaymentMethod, subtotal, in.Discount, in.RedeemPoints)
	if err != nil {
		return entity.Transaction{}, nil, nil, err
	}
	totalDiscount := in.Discount + payer.pointsDiscount
	tax, total, err := computeTotals(subtotal, totalDiscount, setting.TaxPercent)
	if err != nil {
		return entity.Transaction{}, nil, nil, err
	}
	if err := payer.validateBalance(total); err != nil {
		return entity.Transaction{}, nil, nil, err
	}
	paid, change, err := settlePayment(in.PaymentMethod, total, in.Paid)
	if err != nil {
		return entity.Transaction{}, nil, nil, err
	}
	customer := sess.CustomerName
	if customer == "" {
		customer = payer.memberName()
	}
	number, err := s.db.Next(ctx, "TRX", now)
	if err != nil {
		return entity.Transaction{}, nil, nil, err
	}
	var playSeconds int64
	if closing {
		playSeconds = played
	}
	note := in.Note
	if !closing && note == "" {
		note = "Bayar di muka"
	}
	sid := sess.Id
	trx, err := s.transactions.Create(ctx, entity.Transaction{
		Number: number, SessionId: &sid, StationName: station.Name, CustomerName: customer, MemberId: payer.memberID(),
		RentalAmount: due.rental, FnbAmount: due.fnb, Discount: totalDiscount, Tax: tax, Total: total, Paid: paid,
		ChangeAmount: change, PaymentMethod: in.PaymentMethod, PlaySeconds: playSeconds, Note: note,
		CashierId: &actor.Id, CashierName: actor.Name,
		PointsEarned: payer.computeEarned(total), PointsRedeemed: payer.pointsRedeemed, PointsDiscount: payer.pointsDiscount,
	}, items)
	if err != nil {
		return entity.Transaction{}, nil, nil, err
	}
	if err := payer.settle(ctx, trx, actor.Name); err != nil {
		return entity.Transaction{}, nil, nil, err
	}
	if err := s.sessions.MarkOrdersPaid(ctx, paidOrders, trx.Id); err != nil {
		return entity.Transaction{}, nil, nil, err
	}
	sess.RentalPaid += due.rental
	return trx, items, payer, nil
}

// prepay: chargeDue untuk sesi yang masih berjalan (mulai / tambah waktu /
// bayar sekarang). Sesi menjadi sesi bayar di muka.
func (s *sessionService) prepay(ctx context.Context, actor helper.Actor, sess *entity.Session, in request.CheckoutRequest,
	now time.Time) (entity.Transaction, []entity.TransactionItem, *balancePayer, error) {
	if sess.BillingMode != entity.BillingPackage {
		return entity.Transaction{}, nil, nil, helper.NewBadRequest("Bayar di muka hanya untuk paket atau durasi; argo dibayar saat selesai")
	}
	trx, items, payer, err := s.chargeDue(ctx, actor, sess, in, now, false)
	if err != nil {
		return trx, items, payer, err
	}
	sess.Prepaid = true
	err = s.event(ctx, *sess, EventPrepaid, fmt.Sprintf("Dibayar di muka %s · %s · %s", rupiah(trx.Total),
		strings.ToUpper(in.PaymentMethod), trx.Number), actor.Name)
	return trx, items, payer, err
}

// closeIfSettled menyelesaikan sesi bayar di muka yang sudah berhenti dan
// tidak punya kekurangan. Mengembalikan true bila sesi ditutup (sudah
// disimpan).
func (s *sessionService) closeIfSettled(ctx context.Context, sess *entity.Session, now time.Time, user string) (bool, error) {
	if !sess.Prepaid || sess.Status != entity.SessionEnded {
		return false, nil
	}
	due, err := s.dueOf(ctx, *sess)
	if err != nil || !due.empty() {
		return false, err
	}
	paid, err := s.transactions.FindPaidBySession(ctx, sess.Id)
	if err != nil {
		return false, err
	}
	if len(paid) > 0 {
		// Waktu main dicatat di transaksi terakhir untuk laporan.
		if err := s.transactions.SetPlaySeconds(ctx, paid[len(paid)-1].Id, sess.PlayedSeconds(now)); err != nil {
			return false, err
		}
	}
	sess.Status = entity.SessionPaid
	saved, err := s.sessions.Save(ctx, *sess)
	if err != nil {
		return false, err
	}
	*sess = saved
	return true, s.event(ctx, saved, EventPaid, "Selesai · sudah dibayar di muka", user)
}

// voidSessionPayments membatalkan semua pembayaran sesi (sesi dibatalkan).
// Stok tidak dikembalikan di sini: Cancel mengembalikan stok lewat pesanan.
func (s *sessionService) voidSessionPayments(ctx context.Context, sess entity.Session, user string) ([]entity.Transaction, error) {
	paid, err := s.transactions.FindPaidBySession(ctx, sess.Id)
	if err != nil {
		return nil, err
	}
	out := make([]entity.Transaction, 0, len(paid))
	for _, t := range paid {
		voided, _, err := voidTransaction(ctx, s.transactions, s.products, s.members, t.Id, user, false)
		if err != nil {
			return nil, err
		}
		out = append(out, voided)
	}
	return out, nil
}

// Pay melunasi tagihan sesi yang belum dibayar. Sesi yang masih berjalan
// tetap berjalan (dan jadi sesi bayar di muka); sesi yang sudah berhenti
// sama dengan Checkout.
func (s *sessionService) Pay(ctx context.Context, actor helper.Actor, id uuid.UUID, in request.CheckoutRequest) (response.StationResponse, error) {
	var trx entity.Transaction
	var items []entity.TransactionItem
	var payer *balancePayer
	var stationID uuid.UUID
	ended := false
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		sess, err := s.lockActiveFor(ctx, actor, id)
		if err != nil {
			return err
		}
		stationID = sess.StationId
		if sess.Status == entity.SessionEnded {
			ended = true
			return nil
		}
		due, err := s.dueOf(ctx, sess)
		if err != nil {
			return err
		}
		if due.empty() {
			return helper.NewConflict("Tagihan sesi ini sudah lunas")
		}
		if trx, items, payer, err = s.prepay(ctx, actor, &sess, in, time.Now()); err != nil {
			return err
		}
		_, err = s.sessions.Save(ctx, sess)
		return err
	})
	if err != nil {
		return response.StationResponse{}, err
	}
	if ended {
		out, err := s.Checkout(ctx, actor, id, in)
		if err != nil {
			return response.StationResponse{}, err
		}
		view, err := s.views.View(ctx, stationID)
		view.Transaction = &out
		return view, err
	}
	return s.afterPayment(ctx, stationID, trx, items, payer)
}

// afterPayment: kabar realtime + jawaban stasiun yang membawa transaksinya.
func (s *sessionService) afterPayment(ctx context.Context, stationID uuid.UUID, trx entity.Transaction, items []entity.TransactionItem,
	payer *balancePayer) (response.StationResponse, error) {
	view, err := s.afterChange(ctx, stationID)
	if err != nil || payer == nil {
		return view, err
	}
	out := mapper.Transaction(trx, items)
	out.MemberName, out.MemberBalance, out.MemberPoints = payer.memberName(), payer.balanceAfter(), payer.pointsAfter()
	s.realtime.Admins(ctx, EventTransactionCreated, out)
	view.Transaction = &out
	return view, nil
}
