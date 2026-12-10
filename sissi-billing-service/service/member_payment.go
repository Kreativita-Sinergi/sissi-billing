package service

import (
	"context"
	"fmt"

	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/repository"

	"github.com/google/uuid"
)

// balancePayer menyiapkan pembayaran: mengunci member bila memakai saldo
// atau menukar/mendapat poin loyalitas, lalu memotong saldo & memperbarui poin
// secara atomik setelah transaksi tersimpan.
type balancePayer struct {
	members        repository.MemberRepository
	member         *entity.Member
	method         string
	setting        entity.Setting
	pointsRedeemed int64
	pointsDiscount int64
	pointsEarned   int64
}

func prepareMemberCheckout(
	ctx context.Context,
	members repository.MemberRepository,
	setting entity.Setting,
	memberID *uuid.UUID,
	method string,
	subtotal, baseDiscount int64,
	redeemPoints int64,
) (*balancePayer, error) {
	p := &balancePayer{members: members, method: method, setting: setting}
	if memberID == nil {
		if method == entity.PaymentBalance {
			return nil, helper.NewBadRequest("Pilih member yang membayar dengan saldo")
		}
		if redeemPoints > 0 {
			return nil, helper.NewBadRequest("Pilih member untuk menukar poin loyalitas")
		}
		return p, nil
	}
	needLock := method == entity.PaymentBalance || redeemPoints > 0 || setting.LoyaltyEnabled
	var m entity.Member
	var err error
	if needLock {
		m, err = members.FindForUpdate(ctx, *memberID)
	} else {
		m, err = members.FindById(ctx, *memberID)
	}
	if err != nil {
		return nil, helper.NewNotFound("Member tidak ditemukan")
	}
	if redeemPoints > 0 {
		if !setting.LoyaltyEnabled {
			return nil, helper.NewConflict("Program poin loyalitas sedang nonaktif")
		}
		if !m.IsActive {
			return nil, helper.NewConflict("Member " + m.Name + " nonaktif")
		}
		if m.LoyaltyPoints < redeemPoints {
			return nil, helper.NewConflict(fmt.Sprintf("Poin %s tidak cukup (tersedia %d poin)", m.Name, m.LoyaltyPoints))
		}
		remaining := subtotal - baseDiscount
		if remaining < 0 {
			remaining = 0
		}
		usedPts, disc := helper.CalculatePointRedemption(redeemPoints, m.LoyaltyPoints, setting.LoyaltyPointValueRp, remaining)
		p.pointsRedeemed = usedPts
		p.pointsDiscount = disc
	}
	p.member = &m
	return p, nil
}

func (p *balancePayer) validateBalance(total int64) error {
	if p.method != entity.PaymentBalance {
		return nil
	}
	if p.member == nil {
		return helper.NewBadRequest("Pilih member yang membayar dengan saldo")
	}
	if !p.member.IsActive {
		return helper.NewConflict("Member " + p.member.Name + " nonaktif")
	}
	if p.member.Balance < total {
		return helper.NewConflict("Saldo " + p.member.Name + " " + rupiah(p.member.Balance) + ", kurang " + rupiah(total-p.member.Balance))
	}
	return nil
}

func (p *balancePayer) computeEarned(total int64) int64 {
	if p.member == nil || !p.member.IsActive || !p.setting.LoyaltyEnabled {
		return 0
	}
	p.pointsEarned = helper.CalculateEarnedPoints(total, p.setting.LoyaltyEarnPerRp)
	return p.pointsEarned
}

func (p *balancePayer) memberID() *uuid.UUID {
	if p.member == nil {
		return nil
	}
	return &p.member.Id
}

func (p *balancePayer) memberName() string {
	if p.member == nil {
		return ""
	}
	return p.member.Name
}

// settle memotong saldo (bila bayar dengan saldo) dan mencatat mutasi poin
// loyalitas setelah transaksi tersimpan.
func (p *balancePayer) settle(ctx context.Context, trx entity.Transaction, actor string) error {
	if p.member == nil {
		return nil
	}
	if p.method == entity.PaymentBalance {
		p.member.Balance -= trx.Total
		if _, err := p.members.ApplyLedger(ctx, *p.member, entity.MemberLedger{
			Type: entity.LedgerPayment, Amount: -trx.Total, BalanceAfter: p.member.Balance, PaymentMethod: entity.PaymentBalance,
			TransactionId: &trx.Id, Note: "Bayar " + trx.Number, UserName: actor,
		}); err != nil {
			return err
		}
	}
	if p.pointsRedeemed > 0 {
		p.member.LoyaltyPoints -= p.pointsRedeemed
		if _, err := p.members.ApplyPoints(ctx, *p.member, entity.MemberPointLedger{
			TransactionId: &trx.Id,
			Delta:         -p.pointsRedeemed,
			BalanceAfter:  p.member.LoyaltyPoints,
			Kind:          entity.PointRedeem,
			Note:          fmt.Sprintf("Potongan %s · %s", rupiah(p.pointsDiscount), trx.Number),
			UserName:      actor,
		}); err != nil {
			return err
		}
	}
	if p.pointsEarned > 0 {
		p.member.LoyaltyPoints += p.pointsEarned
		if _, err := p.members.ApplyPoints(ctx, *p.member, entity.MemberPointLedger{
			TransactionId: &trx.Id,
			Delta:         p.pointsEarned,
			BalanceAfter:  p.member.LoyaltyPoints,
			Kind:          entity.PointEarn,
			Note:          "Poin transaksi " + trx.Number,
			UserName:      actor,
		}); err != nil {
			return err
		}
	}
	return nil
}

// balanceAfter untuk ditampilkan di layar sukses pembayaran.
func (p *balancePayer) balanceAfter() *int64 {
	if p.method != entity.PaymentBalance || p.member == nil {
		return nil
	}
	b := p.member.Balance
	return &b
}

func (p *balancePayer) pointsAfter() *int64 {
	if p.member == nil || (p.pointsEarned == 0 && p.pointsRedeemed == 0) {
		return nil
	}
	pts := p.member.LoyaltyPoints
	return &pts
}
