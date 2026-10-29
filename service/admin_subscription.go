package service

import (
	"context"
	"fmt"
	"strings"
	"time"
	"unicode/utf8"

	"sissi-billing/data/request"
	"sissi-billing/data/response"
	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/helper/mapper"
	"sissi-billing/repository"

	"github.com/google/uuid"
)

// Langganan rental: Admin Sissi mencatat pembayaran (transfer/tunai/QRIS di
// luar aplikasi). Setiap pembayaran N bulan memperpanjang paid_until dari
// max(sekarang, paid_until) dan membuat rental berstatus active. Pembayaran
// yang salah catat bisa dihapus; masa langganan dihitung ulang dari
// pembayaran yang tersisa (replaySubscription).

const (
	maxSubscriptionMonths = 36
	maxSubscriptionAmount = 10_000_000_000
	maxPlanLength         = 50
	maxPaymentNoteLength  = 500
)

var errPaymentNotFound = helper.NewNotFound("Pembayaran tidak ditemukan")

// defaultPlan: nama paket bila admin tidak mengisinya.
func defaultPlan(months int) string {
	switch months {
	case 1:
		return "Bulanan"
	case 12:
		return "Tahunan"
	}
	return fmt.Sprintf("%d bulan", months)
}

// subscriptionStart: awal masa yang dibayar = max(now, paid_until).
func subscriptionStart(paidUntil *time.Time, now time.Time) time.Time {
	if paidUntil != nil && paidUntil.After(now) {
		return *paidUntil
	}
	return now
}

// replaySubscription menghitung ulang masa setiap pembayaran (urut dicatat):
// period_start = max(dicatat, akhir pembayaran sebelumnya), period_end =
// period_start + months. Sama persis dengan perhitungan saat mencatat, jadi
// tanpa penghapusan hasilnya tidak berubah. Mengembalikan akhir langganan.
func replaySubscription(payments []entity.SubscriptionPayment) *time.Time {
	var until *time.Time
	for i := range payments {
		start := subscriptionStart(until, payments[i].CreatedAt)
		end := helper.AddMonths(start, payments[i].Months)
		payments[i].PeriodStart, payments[i].PeriodEnd = start, end
		until = &end
	}
	return until
}

func (s *adminService) ListPayments(ctx context.Context, tenantID uuid.UUID) ([]response.SubscriptionPaymentResponse, error) {
	if _, err := s.findRental(ctx, tenantID); err != nil {
		return nil, err
	}
	items, err := s.admin.AdminListPayments(ctx, tenantID)
	if err != nil {
		return nil, err
	}
	// Terbaru dulu.
	out := make([]response.SubscriptionPaymentResponse, 0, len(items))
	for i := len(items) - 1; i >= 0; i-- {
		out = append(out, mapper.SubscriptionPayment(items[i]))
	}
	return out, nil
}

func (s *adminService) RecordPayment(ctx context.Context, actor helper.Actor, tenantID uuid.UUID, in request.AdminPaymentRequest) (response.AdminPaymentResult, error) {
	now := s.now()
	plan := strings.TrimSpace(in.Plan)
	note := strings.TrimSpace(in.Note)
	method := strings.ToLower(strings.TrimSpace(in.Method))
	switch {
	case in.Months < 1 || in.Months > maxSubscriptionMonths:
		return response.AdminPaymentResult{}, helper.NewBadRequest("Lama langganan harus 1–36 bulan")
	case in.Amount < 0 || in.Amount > maxSubscriptionAmount:
		return response.AdminPaymentResult{}, helper.NewBadRequest("Nominal pembayaran tidak valid")
	case method != entity.PayCash && method != entity.PayTransfer && method != entity.PayQris:
		return response.AdminPaymentResult{}, helper.NewBadRequest("Metode bayar harus cash, transfer, atau qris")
	case utf8.RuneCountInString(plan) > maxPlanLength:
		return response.AdminPaymentResult{}, helper.NewBadRequest("Nama paket maksimal 50 karakter")
	case utf8.RuneCountInString(note) > maxPaymentNoteLength:
		return response.AdminPaymentResult{}, helper.NewBadRequest("Catatan maksimal 500 karakter")
	}
	if plan == "" {
		plan = defaultPlan(in.Months)
	}
	paidAt := now
	if in.PaidAt != nil {
		if in.PaidAt.IsZero() || in.PaidAt.After(now.Add(24*time.Hour)) {
			return response.AdminPaymentResult{}, helper.NewBadRequest("Tanggal bayar tidak boleh di masa depan")
		}
		paidAt = *in.PaidAt
	}

	var payment entity.SubscriptionPayment
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		// Kunci baris rental: dua pembayaran bersamaan tetap berurutan.
		t, err := s.admin.AdminLockTenant(ctx, tenantID)
		if repository.IsNoRows(err) {
			return errTenantNotFound
		}
		if err != nil {
			return err
		}
		start := subscriptionStart(t.PaidUntil, now)
		end := helper.AddMonths(start, in.Months)
		actorID := actor.Id
		payment, err = s.admin.AdminInsertPayment(ctx, entity.SubscriptionPayment{
			TenantId: tenantID, Amount: in.Amount, Months: in.Months, Plan: plan, Method: method, PaidAt: paidAt, Note: note,
			PeriodStart: start, PeriodEnd: end, PrevStatus: t.Status, RecordedBy: &actorID, RecordedByName: actor.Name, CreatedAt: now,
		})
		if err != nil {
			return err
		}
		if _, err := s.admin.AdminSetSubscription(ctx, tenantID, &end, plan, entity.TenantActive); err != nil {
			return err
		}
		return s.audit(ctx, actor, AuditPaymentCreate, &tenantID, t.Name, map[string]any{
			"payment_id": payment.Id, "amount": in.Amount, "months": in.Months, "plan": plan, "method": method,
			"paid_at": paidAt, "paid_until_from": t.PaidUntil, "paid_until_to": end, "status_from": t.Status,
			"status_to": entity.TenantActive,
		})
	})
	if err != nil {
		return response.AdminPaymentResult{}, err
	}
	tenant, err := s.tenantResponse(ctx, tenantID, s.now())
	if err != nil {
		return response.AdminPaymentResult{}, err
	}
	p := mapper.SubscriptionPayment(payment)
	return response.AdminPaymentResult{Payment: &p, Tenant: tenant}, nil
}

func (s *adminService) DeletePayment(ctx context.Context, actor helper.Actor, tenantID, paymentID uuid.UUID) (response.AdminPaymentResult, error) {
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		t, err := s.admin.AdminLockTenant(ctx, tenantID)
		if repository.IsNoRows(err) {
			return errTenantNotFound
		}
		if err != nil {
			return err
		}
		payments, err := s.admin.AdminListPayments(ctx, tenantID)
		if err != nil {
			return err
		}
		idx := -1
		for i, p := range payments {
			if p.Id == paymentID {
				idx = i
			}
		}
		if idx < 0 {
			return errPaymentNotFound
		}
		deleted := payments[idx]
		if err := s.admin.AdminDeletePayment(ctx, tenantID, paymentID); err != nil {
			return notFoundAs(err, errPaymentNotFound.Message)
		}
		remaining := append(append([]entity.SubscriptionPayment{}, payments[:idx]...), payments[idx+1:]...)

		status, plan := t.Status, ""
		var paidUntil *time.Time
		if len(remaining) == 0 {
			// Tidak ada pembayaran lagi: kembalikan status sebelum pembayaran
			// pertama (rental yang sedang dinonaktifkan tetap nonaktif).
			if t.Status == entity.TenantActive {
				status = deleted.PrevStatus
				if status == entity.TenantTrial && t.TrialEndsAt == nil {
					status = entity.TenantActive
				}
			}
		} else {
			// Status sebelum pembayaran pertama ikut pindah ke pembayaran
			// yang kini paling awal.
			if idx == 0 {
				remaining[0].PrevStatus = deleted.PrevStatus
			}
			before := append([]entity.SubscriptionPayment{}, remaining...)
			paidUntil = replaySubscription(remaining)
			for i, p := range remaining {
				if !p.PeriodStart.Equal(before[i].PeriodStart) || !p.PeriodEnd.Equal(before[i].PeriodEnd) || p.PrevStatus != before[i].PrevStatus ||
					(i == 0 && idx == 0) {
					if err := s.admin.AdminUpdatePaymentReplay(ctx, p); err != nil {
						return err
					}
				}
			}
			plan = remaining[len(remaining)-1].Plan
		}
		if _, err := s.admin.AdminSetSubscription(ctx, tenantID, paidUntil, plan, status); err != nil {
			return err
		}
		return s.audit(ctx, actor, AuditPaymentDelete, &tenantID, t.Name, map[string]any{
			"payment_id": deleted.Id, "amount": deleted.Amount, "months": deleted.Months, "plan": deleted.Plan,
			"paid_at": deleted.PaidAt, "paid_until_from": t.PaidUntil, "paid_until_to": paidUntil,
			"status_from": t.Status, "status_to": status,
		})
	})
	if err != nil {
		return response.AdminPaymentResult{}, err
	}
	tenant, err := s.tenantResponse(ctx, tenantID, s.now())
	if err != nil {
		return response.AdminPaymentResult{}, err
	}
	return response.AdminPaymentResult{Tenant: tenant}, nil
}
