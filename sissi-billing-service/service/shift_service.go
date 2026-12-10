package service

import (
	"context"
	"time"

	"sissi-billing/data/request"
	"sissi-billing/data/response"
	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/helper/mapper"
	"sissi-billing/repository"
)

const EventShiftUpdated = "shift.updated"

// ShiftService: buka/tutup kas. Transaksi otomatis menempel ke shift yang
// sedang terbuka (lihat transaction_repository.Create).
type ShiftService interface {
	Current(ctx context.Context) (*response.ShiftResponse, error)
	Open(ctx context.Context, actor helper.Actor, in request.OpenShiftRequest) (response.ShiftResponse, error)
	Close(ctx context.Context, actor helper.Actor, in request.CloseShiftRequest) (response.ShiftResponse, error)
	History(ctx context.Context, from, to time.Time) ([]response.ShiftResponse, error)
}

type shiftService struct {
	tx       repository.TxManager
	shifts   repository.ShiftRepository
	members  repository.MemberRepository
	realtime RealtimeService
}

func NewShiftService(tx repository.TxManager, shifts repository.ShiftRepository, members repository.MemberRepository,
	realtime RealtimeService) ShiftService {
	return &shiftService{tx: tx, shifts: shifts, members: members, realtime: realtime}
}

func (s *shiftService) view(ctx context.Context, sh entity.Shift) (response.ShiftResponse, error) {
	totals, err := s.shifts.Totals(ctx, sh.Id)
	if err != nil {
		return response.ShiftResponse{}, err
	}
	topups, err := s.members.ShiftTopups(ctx, sh.Id)
	if err != nil {
		return response.ShiftResponse{}, err
	}
	return mapper.Shift(sh, totals, topups), nil
}

func (s *shiftService) Current(ctx context.Context) (*response.ShiftResponse, error) {
	sh, err := s.shifts.FindOpen(ctx)
	if repository.IsNoRows(err) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	v, err := s.view(ctx, sh)
	return &v, err
}

func (s *shiftService) Open(ctx context.Context, actor helper.Actor, in request.OpenShiftRequest) (response.ShiftResponse, error) {
	sh, err := s.shifts.Open(ctx, entity.Shift{UserId: &actor.Id, UserName: actor.Name, OpeningCash: in.OpeningCash, Note: in.Note})
	if repository.IsUniqueViolation(err) {
		return response.ShiftResponse{}, helper.NewConflict("Masih ada shift yang terbuka. Tutup dulu sebelum membuka shift baru.")
	}
	if err != nil {
		return response.ShiftResponse{}, err
	}
	out, err := s.view(ctx, sh)
	if err == nil {
		s.realtime.Admins(ctx, EventShiftUpdated, out)
	}
	return out, err
}

func (s *shiftService) Close(ctx context.Context, actor helper.Actor, in request.CloseShiftRequest) (response.ShiftResponse, error) {
	var out response.ShiftResponse
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		sh, err := s.shifts.FindOpen(ctx)
		if repository.IsNoRows(err) {
			return helper.NewConflict("Tidak ada shift yang terbuka")
		}
		if err != nil {
			return err
		}
		totals, err := s.shifts.Totals(ctx, sh.Id)
		if err != nil {
			return err
		}
		topups, err := s.members.ShiftTopups(ctx, sh.Id)
		if err != nil {
			return err
		}
		expected := sh.OpeningCash + totals.CashSales + topups[entity.PaymentCash]
		closing := in.ClosingCash
		sh.ClosingCash, sh.ExpectedCash = &closing, &expected
		sh.CashSales, sh.NonCashSales, sh.Transactions = totals.CashSales, totals.NonCashSales, totals.Transactions
		sh.ClosedBy = actor.Name
		if in.Note != "" {
			sh.Note = in.Note
		}
		if sh, err = s.shifts.Close(ctx, sh); err != nil {
			return err
		}
		out = mapper.Shift(sh, totals, topups)
		return nil
	})
	if err == nil {
		s.realtime.Admins(ctx, EventShiftUpdated, nil)
	}
	return out, err
}

func (s *shiftService) History(ctx context.Context, from, to time.Time) ([]response.ShiftResponse, error) {
	items, err := s.shifts.FindHistory(ctx, from, to)
	if err != nil {
		return nil, err
	}
	out := make([]response.ShiftResponse, 0, len(items))
	for _, sh := range items {
		v, err := s.view(ctx, sh)
		if err != nil {
			return nil, err
		}
		out = append(out, v)
	}
	return out, nil
}
