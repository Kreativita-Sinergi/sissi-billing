package service

import (
	"context"

	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/repository"

	"github.com/google/uuid"
)

// balancePayer menyiapkan pembayaran: untuk metode saldo, member dikunci dan
// saldonya diperiksa sebelum transaksi dibuat.
type balancePayer struct {
	members repository.MemberRepository
	member  *entity.Member
	method  string
}

func prepareMemberPayment(ctx context.Context, members repository.MemberRepository, memberID *uuid.UUID, method string, total int64) (*balancePayer, error) {
	p := &balancePayer{members: members, method: method}
	if memberID == nil {
		if method == entity.PaymentBalance {
			return nil, helper.NewBadRequest("Pilih member yang membayar dengan saldo")
		}
		return p, nil
	}
	var m entity.Member
	var err error
	if method == entity.PaymentBalance {
		m, err = members.FindForUpdate(ctx, *memberID)
	} else {
		m, err = members.FindById(ctx, *memberID)
	}
	if err != nil {
		return nil, helper.NewNotFound("Member tidak ditemukan")
	}
	if method == entity.PaymentBalance {
		if !m.IsActive {
			return nil, helper.NewConflict("Member " + m.Name + " nonaktif")
		}
		if m.Balance < total {
			return nil, helper.NewConflict("Saldo " + m.Name + " " + rupiah(m.Balance) + ", kurang " + rupiah(total-m.Balance))
		}
	}
	p.member = &m
	return p, nil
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

// settle memotong saldo setelah transaksi tersimpan.
func (p *balancePayer) settle(ctx context.Context, trx entity.Transaction, actor string) error {
	if p.method != entity.PaymentBalance || p.member == nil {
		return nil
	}
	p.member.Balance -= trx.Total
	_, err := p.members.ApplyLedger(ctx, *p.member, entity.MemberLedger{
		Type: entity.LedgerPayment, Amount: -trx.Total, BalanceAfter: p.member.Balance, PaymentMethod: entity.PaymentBalance,
		TransactionId: &trx.Id, Note: "Bayar " + trx.Number, UserName: actor,
	})
	return err
}

// balanceAfter untuk ditampilkan di layar sukses pembayaran.
func (p *balancePayer) balanceAfter() *int64 {
	if p.method != entity.PaymentBalance || p.member == nil {
		return nil
	}
	b := p.member.Balance
	return &b
}
