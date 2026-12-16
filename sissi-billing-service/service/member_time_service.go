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

// MemberTimeService: saldo waktu main member. Member membeli paket waktu
// (tercatat sebagai transaksi biasa: masuk laporan, shift, dan struk), lalu
// memakainya kapan saja dari Monitor; sisa yang belum terpakai saat sesi
// dihentikan kembali ke saldonya.
type MemberTimeService interface {
	Buy(ctx context.Context, actor helper.Actor, memberID uuid.UUID, in request.BuyMemberTimeRequest) (response.TransactionResponse, error)
	Adjust(ctx context.Context, actor helper.Actor, memberID uuid.UUID, in request.AdjustMemberTimeRequest) (response.MemberResponse, error)
}

type memberTimeService struct {
	tx           repository.TxManager
	members      repository.MemberRepository
	pricing      repository.PricingRepository
	transactions repository.TransactionRepository
	settings     repository.SettingRepository
	numbers      numberSource
	realtime     RealtimeService
}

func NewMemberTimeService(tx repository.TxManager, members repository.MemberRepository, pricing repository.PricingRepository,
	transactions repository.TransactionRepository, settings repository.SettingRepository, numbers numberSource, realtime RealtimeService) MemberTimeService {
	return &memberTimeService{tx: tx, members: members, pricing: pricing, transactions: transactions, settings: settings,
		numbers: numbers, realtime: realtime}
}

func (s *memberTimeService) Buy(ctx context.Context, actor helper.Actor, memberID uuid.UUID, in request.BuyMemberTimeRequest) (response.TransactionResponse, error) {
	var trx entity.Transaction
	var items []entity.TransactionItem
	var payer *balancePayer
	var timeAfter int
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		minutes, price, label := in.Minutes, in.Price, ""
		if in.PackageId != nil {
			pkg, err := s.pricing.FindPackage(ctx, *in.PackageId)
			if err != nil || !pkg.IsActive {
				return helper.NewBadRequest("Paket tidak ditemukan atau nonaktif")
			}
			if len(pkg.Items) > 0 {
				return helper.NewBadRequest("Paket Kombo tidak bisa dijadikan saldo waktu member")
			}
			if len(pkg.AvailableDays) > 0 {
				return helper.NewBadRequest("Paket dengan jam berlaku tidak bisa dijadikan saldo waktu, karena saldo bisa dipakai kapan saja")
			}
			minutes, price, label = pkg.DurationMinutes, pkg.Price, pkg.Name
		}
		if minutes <= 0 {
			return helper.NewBadRequest("Pilih paket atau isi jumlah menit")
		}
		if label == "" {
			label = formatMinutes(minutes)
		}
		setting, err := s.settings.Get(ctx)
		if err != nil {
			return err
		}
		if payer, err = prepareMemberCheckout(ctx, s.members, setting, &memberID, in.PaymentMethod, price, in.Discount, 0); err != nil {
			return err
		}
		if !payer.member.IsActive {
			return helper.NewConflict("Member " + payer.member.Name + " nonaktif")
		}
		tax, total, err := computeTotals(price, in.Discount, setting.TaxPercent)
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
		number, err := s.numbers.Next(ctx, "TRX", time.Now())
		if err != nil {
			return err
		}
		items = []entity.TransactionItem{{
			Kind: "rental", Name: "Saldo waktu member · " + label + " (" + formatMinutes(minutes) + ")", Qty: 1, Price: price, Subtotal: price,
		}}
		trx, err = s.transactions.Create(ctx, entity.Transaction{
			Number: number, StationName: "Saldo waktu member", CustomerName: payer.memberName(), MemberId: payer.memberID(),
			RentalAmount: price, Discount: in.Discount, Tax: tax, Total: total, Paid: paid, ChangeAmount: change,
			PaymentMethod: in.PaymentMethod, Note: strings.TrimSpace(in.Note), CashierId: &actor.Id, CashierName: actor.Name,
			PointsEarned: earned, MemberTimeMinutes: minutes,
		}, items)
		if err != nil {
			return err
		}
		if err := payer.settle(ctx, trx, actor.Name); err != nil {
			return err
		}
		m, err := s.members.FindForUpdate(ctx, memberID)
		if err != nil {
			return err
		}
		timeAfter = m.TimeMinutes + minutes
		_, err = s.members.ApplyTime(ctx, memberID, entity.MemberTimeLedger{
			Kind: entity.TimeBuy, DeltaMinutes: minutes, BalanceAfter: timeAfter, TransactionId: &trx.Id,
			Note: fmt.Sprintf("Beli %s · %s", label, number), UserName: actor.Name,
		})
		return err
	})
	if err != nil {
		return response.TransactionResponse{}, err
	}
	out := mapper.Transaction(trx, items)
	out.MemberName, out.MemberBalance, out.MemberPoints = payer.memberName(), payer.balanceAfter(), payer.pointsAfter()
	out.MemberTimeMinutes = &timeAfter
	s.realtime.Admins(ctx, EventTransactionCreated, out)
	s.realtime.Admins(ctx, EventMemberUpdated, map[string]any{"id": memberID})
	return out, nil
}

func (s *memberTimeService) Adjust(ctx context.Context, actor helper.Actor, memberID uuid.UUID, in request.AdjustMemberTimeRequest) (response.MemberResponse, error) {
	var m entity.Member
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		var err error
		if m, err = s.members.FindForUpdate(ctx, memberID); err != nil {
			return helper.NewNotFound("Member tidak ditemukan")
		}
		next := m.TimeMinutes + in.Minutes
		if next < 0 {
			return helper.NewConflict("Saldo waktu " + m.Name + " hanya " + formatMinutes(m.TimeMinutes))
		}
		if _, err := s.members.ApplyTime(ctx, m.Id, entity.MemberTimeLedger{
			Kind: entity.TimeAdjust, DeltaMinutes: in.Minutes, BalanceAfter: next, Note: strings.TrimSpace(in.Note), UserName: actor.Name,
		}); err != nil {
			return err
		}
		m.TimeMinutes = next
		return nil
	})
	if err != nil {
		return response.MemberResponse{}, err
	}
	s.realtime.Admins(ctx, EventMemberUpdated, map[string]any{"id": memberID})
	return mapper.Member(m, entity.MemberStats{}), nil
}

// voidMemberTime menarik kembali saldo waktu yang dibeli di transaksi yang
// dibatalkan (sebanyak yang masih tersisa bila sebagian sudah dipakai).
func voidMemberTime(ctx context.Context, members repository.MemberRepository, trx entity.Transaction, user string) error {
	if trx.MemberId == nil || trx.MemberTimeMinutes <= 0 {
		return nil
	}
	m, err := members.FindForUpdate(ctx, *trx.MemberId)
	if err != nil {
		return err
	}
	take := trx.MemberTimeMinutes
	if take > m.TimeMinutes {
		take = m.TimeMinutes
	}
	if take == 0 {
		return nil
	}
	_, err = members.ApplyTime(ctx, m.Id, entity.MemberTimeLedger{
		Kind: entity.TimeVoid, DeltaMinutes: -take, BalanceAfter: m.TimeMinutes - take, TransactionId: &trx.Id,
		Note: "Batal " + trx.Number, UserName: user,
	})
	return err
}
