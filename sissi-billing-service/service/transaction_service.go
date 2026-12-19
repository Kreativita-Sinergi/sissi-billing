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
	"sissi-billing/repository"

	"github.com/google/uuid"
)

type TransactionService interface {
	List(ctx context.Context, f request.TransactionFilter) ([]response.TransactionResponse, int64, response.TransactionSummary, error)
	Detail(ctx context.Context, id uuid.UUID) (response.TransactionResponse, error)
	// Sale adalah penjualan F&B langsung tanpa sesi main.
	Sale(ctx context.Context, actor helper.Actor, in request.SaleRequest) (response.TransactionResponse, error)
	Void(ctx context.Context, actor helper.Actor, id uuid.UUID) (response.TransactionResponse, error)
}

type transactionService struct {
	tx           repository.TxManager
	transactions repository.TransactionRepository
	products     repository.ProductRepository
	settings     repository.SettingRepository
	members      repository.MemberRepository
	numbers      numberSource
	realtime     RealtimeService
}

func NewTransactionService(tx repository.TxManager, transactions repository.TransactionRepository, products repository.ProductRepository,
	settings repository.SettingRepository, members repository.MemberRepository, numbers numberSource, realtime RealtimeService) TransactionService {
	return &transactionService{tx: tx, transactions: transactions, products: products, settings: settings, members: members,
		numbers: numbers, realtime: realtime}
}

// ParseRange membaca from/to (YYYY-MM-DD, inklusif) menjadi [from, to+1 hari).
// Default: hari ini.
func ParseRange(fromStr, toStr string) (time.Time, time.Time, error) {
	loc := time.Local
	today := time.Now().In(loc)
	from := time.Date(today.Year(), today.Month(), today.Day(), 0, 0, 0, 0, loc)
	to := from
	var err error
	if fromStr != "" {
		if from, err = time.ParseInLocation("2006-01-02", fromStr, loc); err != nil {
			return from, to, helper.NewBadRequest("Format tanggal 'from' harus YYYY-MM-DD")
		}
	}
	if toStr != "" {
		if to, err = time.ParseInLocation("2006-01-02", toStr, loc); err != nil {
			return from, to, helper.NewBadRequest("Format tanggal 'to' harus YYYY-MM-DD")
		}
	} else if fromStr != "" {
		to = from
	}
	if to.Before(from) {
		from, to = to, from
	}
	return from, to.AddDate(0, 0, 1), nil
}

func (s *transactionService) List(ctx context.Context, f request.TransactionFilter) ([]response.TransactionResponse, int64, response.TransactionSummary, error) {
	from, to, err := ParseRange(f.From, f.To)
	if err != nil {
		return nil, 0, response.TransactionSummary{}, err
	}
	if f.Page <= 0 {
		f.Page = 1
	}
	if f.Limit <= 0 || f.Limit > 200 {
		f.Limit = 25
	}
	q := repository.TransactionQuery{From: from, To: to, Search: strings.TrimSpace(f.Search), Method: f.Method, Status: f.Status, Page: f.Page, Limit: f.Limit}
	items, total, err := s.transactions.Find(ctx, q)
	if err != nil {
		return nil, 0, response.TransactionSummary{}, err
	}
	var sum response.TransactionSummary
	if sum.Count, sum.Total, sum.Rental, sum.Fnb, err = s.transactions.Summary(ctx, q); err != nil {
		return nil, 0, sum, err
	}
	out := make([]response.TransactionResponse, 0, len(items))
	for _, t := range items {
		out = append(out, mapper.Transaction(t, nil))
	}
	return out, total, sum, nil
}

func (s *transactionService) Detail(ctx context.Context, id uuid.UUID) (response.TransactionResponse, error) {
	t, err := s.transactions.FindById(ctx, id)
	if repository.IsNoRows(err) {
		return response.TransactionResponse{}, helper.NewNotFound("Transaksi tidak ditemukan")
	}
	if err != nil {
		return response.TransactionResponse{}, err
	}
	items, err := s.transactions.FindItems(ctx, id)
	if err != nil {
		return response.TransactionResponse{}, err
	}
	out := mapper.Transaction(t, items)
	if t.MemberId != nil {
		if m, err := s.members.FindById(ctx, *t.MemberId); err == nil {
			out.MemberName = m.Name
		}
	}
	return out, nil
}

func (s *transactionService) Sale(ctx context.Context, actor helper.Actor, in request.SaleRequest) (response.TransactionResponse, error) {
	var trx entity.Transaction
	var items []entity.TransactionItem
	var payer *balancePayer
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		var subtotal int64
		for _, it := range in.Items {
			p, err := s.products.FindForUpdate(ctx, it.ProductId)
			if err != nil || !p.IsActive {
				return helper.NewNotFound("Produk tidak ditemukan atau nonaktif")
			}
			if p.Stock != nil && *p.Stock < it.Qty {
				return helper.NewConflict(fmt.Sprintf("Stok %s tinggal %d", p.Name, *p.Stock))
			}
			if err := s.products.AdjustStock(ctx, p.Id, -it.Qty); err != nil {
				return err
			}
			pid := p.Id
			line := p.Price * int64(it.Qty)
			subtotal += line
			items = append(items, entity.TransactionItem{Kind: "product", ProductId: &pid, Name: p.Name, Qty: it.Qty, Price: p.Price, Subtotal: line})
		}
		setting, err := s.settings.Get(ctx)
		if err != nil {
			return err
		}
		if payer, err = prepareMemberCheckout(ctx, s.members, setting, in.MemberId, in.PaymentMethod, subtotal, in.Discount, in.RedeemPoints); err != nil {
			return err
		}
		totalDiscount := in.Discount + payer.pointsDiscount
		tax, total, err := computeTotals(subtotal, totalDiscount, setting.TaxPercent)
		if err != nil {
			return err
		}
		if err := payer.validateBalance(total); err != nil {
			return err
		}
		paid, change, err := settlePayment(in.PaymentMethod, total, in.Paid)
		if err != nil {
			return err
		}
		earned := payer.computeEarned(total)
		customer := strings.TrimSpace(in.CustomerName)
		if customer == "" {
			customer = payer.memberName()
		}
		number, err := s.numbers.Next(ctx, "TRX", time.Now())
		if err != nil {
			return err
		}
		trx, err = s.transactions.Create(ctx, entity.Transaction{
			Number: number, StationName: "Kasir", CustomerName: customer, MemberId: payer.memberID(), FnbAmount: subtotal,
			Discount: totalDiscount, Tax: tax, Total: total, Paid: paid, ChangeAmount: change, PaymentMethod: in.PaymentMethod,
			Note: in.Note, CashierId: &actor.Id, CashierName: actor.Name,
			PointsEarned: earned, PointsRedeemed: payer.pointsRedeemed, PointsDiscount: payer.pointsDiscount,
		}, items)
		if err != nil {
			return err
		}
		return payer.settle(ctx, trx, actor.Name)
	})
	if err != nil {
		return response.TransactionResponse{}, err
	}
	out := mapper.Transaction(trx, items)
	out.MemberName, out.MemberBalance, out.MemberPoints = payer.memberName(), payer.balanceAfter(), payer.pointsAfter()
	s.realtime.Admins(ctx, EventTransactionCreated, out)
	return out, nil
}

func (s *transactionService) Void(ctx context.Context, actor helper.Actor, id uuid.UUID) (response.TransactionResponse, error) {
	var trx entity.Transaction
	var items []entity.TransactionItem
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		if cur, err := s.transactions.FindById(ctx, id); err == nil && cur.SessionId != nil {
			// Bayar di muka: sesinya masih main. Membatalkan transaksinya saja
			// membuat sesi dianggap lunas padahal uangnya dikembalikan.
			active, err := s.transactions.SessionActive(ctx, *cur.SessionId)
			if err != nil {
				return err
			}
			if active {
				return helper.NewConflict("Sesi transaksi ini masih berjalan. Batalkan sesinya dari Monitor; pembayarannya ikut dibatalkan.")
			}
		}
		var err error
		trx, items, err = voidTransaction(ctx, s.transactions, s.products, s.members, id, actor.Name, true)
		return err
	})
	if err != nil {
		return response.TransactionResponse{}, err
	}
	return mapper.Transaction(trx, items), nil
}

// voidTransaction membatalkan transaksi lunas: saldo member dikembalikan,
// poin dikoreksi, saldo waktu dibatalkan, dan (restoreStock) stok produknya
// dikembalikan. Panggil di dalam transaksi database.
func voidTransaction(ctx context.Context, transactions repository.TransactionRepository, products repository.ProductRepository,
	members repository.MemberRepository, id uuid.UUID, user string, restoreStock bool) (entity.Transaction, []entity.TransactionItem, error) {
	trx, err := transactions.Void(ctx, id)
	if repository.IsNoRows(err) {
		return trx, nil, helper.NewConflict("Transaksi tidak ditemukan atau sudah dibatalkan")
	}
	if err != nil {
		return trx, nil, err
	}
	items, err := transactions.FindItems(ctx, id)
	if err != nil {
		return trx, nil, err
	}
	if restoreStock {
		for _, it := range items {
			if it.ProductId != nil {
				if err := products.AdjustStock(ctx, *it.ProductId, it.Qty); err != nil {
					return trx, nil, err
				}
			}
		}
	}
	if err := voidMemberTime(ctx, members, trx, user); err != nil {
		return trx, nil, err
	}
	// Dibayar pakai saldo atau ada poin loyalitas: kembalikan saldo & koreksi poin.
	if trx.MemberId != nil && (trx.PaymentMethod == entity.PaymentBalance || trx.PointsEarned > 0 || trx.PointsRedeemed > 0) {
		m, err := members.FindForUpdate(ctx, *trx.MemberId)
		if err != nil {
			return trx, nil, err
		}
		if trx.PaymentMethod == entity.PaymentBalance {
			m.Balance += trx.Total
			if _, err := members.ApplyLedger(ctx, m, entity.MemberLedger{
				Type: entity.LedgerRefund, Amount: trx.Total, BalanceAfter: m.Balance, PaymentMethod: entity.PaymentBalance,
				TransactionId: &trx.Id, Note: "Batal " + trx.Number, UserName: user,
			}); err != nil {
				return trx, nil, err
			}
		}
		deltaPts := trx.PointsRedeemed - trx.PointsEarned
		if deltaPts != 0 {
			nextPts := m.LoyaltyPoints + deltaPts
			if nextPts < 0 {
				deltaPts = -m.LoyaltyPoints
				nextPts = 0
			}
			m.LoyaltyPoints = nextPts
			if deltaPts != 0 {
				if _, err := members.ApplyPoints(ctx, m, entity.MemberPointLedger{
					TransactionId: &trx.Id,
					Delta:         deltaPts,
					BalanceAfter:  m.LoyaltyPoints,
					Kind:          entity.PointVoidRefund,
					Note:          "Pembatalan " + trx.Number,
					UserName:      user,
				}); err != nil {
					return trx, nil, err
				}
			}
		}
	}
	return trx, items, nil
}
