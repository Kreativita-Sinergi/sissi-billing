package service

import (
	"context"
	"fmt"
	"strings"

	"sissi-billing/data/request"
	"sissi-billing/data/response"
	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/helper/mapper"
	"sissi-billing/repository"

	"github.com/google/uuid"
)

const EventMemberUpdated = "member.updated"

// MemberService: data member, isi ulang saldo, koreksi saldo, poin loyalitas, dan mutasinya.
type MemberService interface {
	List(ctx context.Context, search string) ([]response.MemberResponse, error)
	Detail(ctx context.Context, id uuid.UUID) (response.MemberDetailResponse, error)
	Create(ctx context.Context, in request.MemberRequest) (response.MemberResponse, error)
	Update(ctx context.Context, id uuid.UUID, in request.MemberRequest) (response.MemberResponse, error)
	Delete(ctx context.Context, id uuid.UUID) error
	Topup(ctx context.Context, actor helper.Actor, id uuid.UUID, in request.TopupRequest) (response.MemberDetailResponse, error)
	Adjust(ctx context.Context, actor helper.Actor, id uuid.UUID, in request.AdjustBalanceRequest) (response.MemberDetailResponse, error)
	Points(ctx context.Context, id uuid.UUID) ([]response.MemberPointLedgerResponse, error)
	RedeemPoints(ctx context.Context, actor helper.Actor, id uuid.UUID, in request.RedeemPointsRequest) (response.RedeemPointsResponse, error)
}

type memberService struct {
	tx       repository.TxManager
	members  repository.MemberRepository
	settings repository.SettingRepository
	realtime RealtimeService
}

func NewMemberService(tx repository.TxManager, members repository.MemberRepository, settings repository.SettingRepository, realtime RealtimeService) MemberService {
	return &memberService{tx: tx, members: members, settings: settings, realtime: realtime}
}

func (s *memberService) List(ctx context.Context, search string) ([]response.MemberResponse, error) {
	items, err := s.members.Find(ctx, strings.TrimSpace(search), 500)
	if err != nil {
		return nil, err
	}
	ids := make([]uuid.UUID, 0, len(items))
	for _, m := range items {
		ids = append(ids, m.Id)
	}
	stats, err := s.members.Stats(ctx, ids)
	if err != nil {
		return nil, err
	}
	out := make([]response.MemberResponse, 0, len(items))
	for _, m := range items {
		out = append(out, mapper.Member(m, stats[m.Id]))
	}
	return out, nil
}

func (s *memberService) Detail(ctx context.Context, id uuid.UUID) (response.MemberDetailResponse, error) {
	m, err := s.members.FindById(ctx, id)
	if repository.IsNoRows(err) {
		return response.MemberDetailResponse{}, helper.NewNotFound("Member tidak ditemukan")
	}
	if err != nil {
		return response.MemberDetailResponse{}, err
	}
	stats, err := s.members.Stats(ctx, []uuid.UUID{id})
	if err != nil {
		return response.MemberDetailResponse{}, err
	}
	ledger, err := s.members.FindLedger(ctx, id, 100)
	if err != nil {
		return response.MemberDetailResponse{}, err
	}
	timeLedger, err := s.members.FindTimeLedger(ctx, id, 100)
	if err != nil {
		return response.MemberDetailResponse{}, err
	}
	out := response.MemberDetailResponse{MemberResponse: mapper.Member(m, stats[id]), Ledger: []response.MemberLedgerResponse{},
		TimeLedger: []response.MemberTimeLedgerResponse{}}
	for _, l := range ledger {
		out.Ledger = append(out.Ledger, mapper.MemberLedger(l))
	}
	for _, l := range timeLedger {
		out.TimeLedger = append(out.TimeLedger, mapper.MemberTimeLedger(l))
	}
	return out, nil
}

func (s *memberService) Create(ctx context.Context, in request.MemberRequest) (response.MemberResponse, error) {
	code := strings.ToUpper(strings.TrimSpace(in.Code))
	if code == "" {
		var err error
		if code, err = s.members.NextCode(ctx); err != nil {
			return response.MemberResponse{}, err
		}
	}
	m, err := s.members.Create(ctx, entity.Member{
		Code: code, Name: strings.TrimSpace(in.Name), Phone: strings.TrimSpace(in.Phone), Note: in.Note,
		IsActive: in.IsActive == nil || *in.IsActive,
	})
	if repository.IsUniqueViolation(err) {
		return response.MemberResponse{}, helper.NewConflict("Kode member " + code + " sudah dipakai")
	}
	if err != nil {
		return response.MemberResponse{}, err
	}
	return mapper.Member(m, entity.MemberStats{}), nil
}

func (s *memberService) Update(ctx context.Context, id uuid.UUID, in request.MemberRequest) (response.MemberResponse, error) {
	m, err := s.members.FindById(ctx, id)
	if err != nil {
		return response.MemberResponse{}, helper.NewNotFound("Member tidak ditemukan")
	}
	if code := strings.ToUpper(strings.TrimSpace(in.Code)); code != "" {
		m.Code = code
	}
	m.Name, m.Phone, m.Note = strings.TrimSpace(in.Name), strings.TrimSpace(in.Phone), in.Note
	if in.IsActive != nil {
		m.IsActive = *in.IsActive
	}
	m, err = s.members.Update(ctx, m)
	if repository.IsUniqueViolation(err) {
		return response.MemberResponse{}, helper.NewConflict("Kode member " + m.Code + " sudah dipakai")
	}
	if err != nil {
		return response.MemberResponse{}, err
	}
	return mapper.Member(m, entity.MemberStats{}), nil
}

func (s *memberService) Delete(ctx context.Context, id uuid.UUID) error {
	m, err := s.members.FindById(ctx, id)
	if err != nil {
		return helper.NewNotFound("Member tidak ditemukan")
	}
	if m.Balance > 0 {
		return helper.NewConflict("Saldo " + m.Name + " masih " + rupiah(m.Balance) + ". Kosongkan saldonya dulu.")
	}
	if m.TimeMinutes > 0 {
		return helper.NewConflict("Saldo waktu " + m.Name + " masih " + formatMinutes(m.TimeMinutes) + ". Kosongkan dulu.")
	}
	return s.members.Delete(ctx, id)
}

func (s *memberService) Topup(ctx context.Context, actor helper.Actor, id uuid.UUID, in request.TopupRequest) (response.MemberDetailResponse, error) {
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		m, err := s.members.FindForUpdate(ctx, id)
		if err != nil {
			return helper.NewNotFound("Member tidak ditemukan")
		}
		if !m.IsActive {
			return helper.NewConflict("Member nonaktif")
		}
		credit := in.Amount + in.Bonus
		m.Balance += credit
		note := strings.TrimSpace(in.Note)
		if note == "" {
			note = "Isi ulang " + rupiah(in.Amount)
			if in.Bonus > 0 {
				note += " + bonus " + rupiah(in.Bonus)
			}
		}
		_, err = s.members.ApplyLedger(ctx, m, entity.MemberLedger{
			Type: entity.LedgerTopup, Amount: credit, Bonus: in.Bonus, BalanceAfter: m.Balance,
			PaymentMethod: in.PaymentMethod, Paid: in.Amount, Note: note, UserName: actor.Name,
		})
		return err
	})
	if err != nil {
		return response.MemberDetailResponse{}, err
	}
	// Isi ulang tunai mengubah kas seharusnya di shift.
	s.realtime.Admins(ctx, EventShiftUpdated, nil)
	out, err := s.Detail(ctx, id)
	if err == nil {
		s.realtime.Admins(ctx, EventMemberUpdated, out.MemberResponse)
	}
	return out, err
}

func (s *memberService) Adjust(ctx context.Context, actor helper.Actor, id uuid.UUID, in request.AdjustBalanceRequest) (response.MemberDetailResponse, error) {
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		m, err := s.members.FindForUpdate(ctx, id)
		if err != nil {
			return helper.NewNotFound("Member tidak ditemukan")
		}
		if m.Balance+in.Amount < 0 {
			return helper.NewBadRequest("Saldo tidak boleh minus (saldo sekarang " + rupiah(m.Balance) + ")")
		}
		m.Balance += in.Amount
		_, err = s.members.ApplyLedger(ctx, m, entity.MemberLedger{
			Type: entity.LedgerAdjust, Amount: in.Amount, BalanceAfter: m.Balance, Note: strings.TrimSpace(in.Note), UserName: actor.Name,
		})
		return err
	})
	if err != nil {
		return response.MemberDetailResponse{}, err
	}
	return s.Detail(ctx, id)
}

func (s *memberService) Points(ctx context.Context, id uuid.UUID) ([]response.MemberPointLedgerResponse, error) {
	if _, err := s.members.FindById(ctx, id); repository.IsNoRows(err) {
		return nil, helper.NewNotFound("Member tidak ditemukan")
	} else if err != nil {
		return nil, err
	}
	items, err := s.members.FindPointLedger(ctx, id, 100)
	if err != nil {
		return nil, err
	}
	out := make([]response.MemberPointLedgerResponse, 0, len(items))
	for _, it := range items {
		out = append(out, mapper.MemberPointLedger(it))
	}
	return out, nil
}

func (s *memberService) RedeemPoints(ctx context.Context, actor helper.Actor, id uuid.UUID, in request.RedeemPointsRequest) (response.RedeemPointsResponse, error) {
	var out response.RedeemPointsResponse
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		setting, err := s.settings.Get(ctx)
		if err != nil {
			return err
		}
		if !setting.LoyaltyEnabled {
			return helper.NewConflict("Program poin loyalitas belum diaktifkan di Pengaturan")
		}
		if setting.LoyaltyPointValueRp <= 0 {
			return helper.NewBadRequest("Nilai tukar poin belum diatur")
		}
		m, err := s.members.FindForUpdate(ctx, id)
		if repository.IsNoRows(err) {
			return helper.NewNotFound("Member tidak ditemukan")
		}
		if err != nil {
			return err
		}
		if !m.IsActive {
			return helper.NewConflict("Member nonaktif")
		}
		if in.Points <= 0 {
			return helper.NewBadRequest("Jumlah poin yang ditukar minimal 1")
		}
		if m.LoyaltyPoints < in.Points {
			return helper.NewConflict(fmt.Sprintf("Poin %s tidak cukup (tersedia %d poin)", m.Name, m.LoyaltyPoints))
		}
		valueRp := in.Points * setting.LoyaltyPointValueRp
		m.LoyaltyPoints -= in.Points
		note := strings.TrimSpace(in.Note)
		if note == "" {
			if in.Mode == "balance" {
				note = fmt.Sprintf("Tukar %d poin ke saldo %s", in.Points, rupiah(valueRp))
			} else {
				note = fmt.Sprintf("Tukar %d poin menjadi voucher %s", in.Points, rupiah(valueRp))
			}
		}
		if _, err := s.members.ApplyPoints(ctx, m, entity.MemberPointLedger{
			Delta: -in.Points, BalanceAfter: m.LoyaltyPoints, Kind: entity.PointRedeem, Note: note, UserName: actor.Name,
		}); err != nil {
			return err
		}
		voucherCode := ""
		if in.Mode == "balance" {
			m.Balance += valueRp
			if _, err := s.members.ApplyLedger(ctx, m, entity.MemberLedger{
				Type: entity.LedgerAdjust, Amount: valueRp, BalanceAfter: m.Balance, Note: note, UserName: actor.Name,
			}); err != nil {
				return err
			}
		} else {
			voucherCode = "VCR-" + helper.RandomDigits(6)
		}
		out = response.RedeemPointsResponse{
			MemberId:     m.Id,
			Mode:         in.Mode,
			PointsUsed:   in.Points,
			ValueRp:      valueRp,
			PointsAfter:  m.LoyaltyPoints,
			BalanceAfter: m.Balance,
			VoucherCode:  voucherCode,
		}
		return nil
	})
	if err != nil {
		return response.RedeemPointsResponse{}, err
	}
	if detail, err := s.Detail(ctx, id); err == nil {
		s.realtime.Admins(ctx, EventMemberUpdated, detail.MemberResponse)
	}
	return out, nil
}
