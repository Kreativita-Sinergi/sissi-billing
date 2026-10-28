package service

import (
	"context"
	"time"

	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/repository"

	"github.com/google/uuid"
)

// priceBook berisi aturan tarif per rate plan dan interval jeda per sesi —
// semua yang dibutuhkan untuk menghitung argo menit demi menit.
type priceBook struct {
	rules  map[uuid.UUID][]helper.RateRule
	pauses map[uuid.UUID][]entity.SessionPause
}

func loadPriceBook(ctx context.Context, pricing repository.PricingRepository, sessions repository.SessionRepository,
	sessionIDs []uuid.UUID) (priceBook, error) {
	pb := priceBook{rules: map[uuid.UUID][]helper.RateRule{}, pauses: map[uuid.UUID][]entity.SessionPause{}}
	byPlan, err := pricing.FindRules(ctx, true)
	if err != nil {
		return pb, err
	}
	for planID, list := range byPlan {
		pb.rules[planID] = toHelperRules(list)
	}
	if len(sessionIDs) > 0 {
		if pb.pauses, err = sessions.FindPauses(ctx, sessionIDs); err != nil {
			return pb, err
		}
	}
	return pb, nil
}

func toHelperRules(list []entity.RateRule) []helper.RateRule {
	out := make([]helper.RateRule, 0, len(list))
	for _, r := range list {
		days := make([]int, len(r.Days))
		for i, d := range r.Days {
			days[i] = int(d)
		}
		out = append(out, helper.RateRule{Name: r.Name, Days: days, StartMinute: r.StartMinute, EndMinute: r.EndMinute, PricePerHour: r.PricePerHour})
	}
	return out
}

func (pb priceBook) rulesFor(planID *uuid.UUID) []helper.RateRule {
	if planID == nil {
		return nil
	}
	return pb.rules[*planID]
}

// playedIntervals: rentang main sesi sampai [until], tanpa jeda.
func playedIntervals(sess entity.Session, until time.Time, pauses []entity.SessionPause) []helper.Interval {
	cur := sess.StartedAt
	var out []helper.Interval
	for _, p := range pauses {
		if !p.PausedAt.Before(until) {
			break
		}
		if p.PausedAt.After(cur) {
			out = append(out, helper.Interval{From: cur, To: p.PausedAt})
		}
		if p.ResumedAt == nil || p.ResumedAt.After(until) {
			return out
		}
		if p.ResumedAt.After(cur) {
			cur = *p.ResumedAt
		}
	}
	if until.After(cur) {
		out = append(out, helper.Interval{From: cur, To: until})
	}
	return out
}

// rental: tagihan sewa sesi pada [at].
func (pb priceBook) rental(sess entity.Session, at time.Time) int64 {
	if sess.BillingMode == entity.BillingPackage {
		return sess.BookedAmount
	}
	if sess.Status == entity.SessionEnded || sess.Status == entity.SessionPaid || sess.Status == entity.SessionCancelled {
		return sess.RentalAmount
	}
	return pb.openAmount(sess, at)
}

// openAmount menghitung argo sampai [at] tanpa melihat status.
func (pb priceBook) openAmount(sess entity.Session, at time.Time) int64 {
	until := at
	if sess.EndedAt != nil {
		until = *sess.EndedAt
	}
	pauses := pb.pauses[sess.Id]
	// Sesi lama (sebelum jeda dicatat per interval) jatuh ke hitungan rata.
	if len(pauses) == 0 && (sess.PausedSeconds > 0 || sess.PausedAt != nil) {
		price, _ := helper.PriceAt(sess.StartedAt, sess.PricePerHour, pb.rulesFor(sess.RatePlanId))
		return helper.RentalAmount(sess.PlayedSeconds(at), price, sess.MinMinutes, sess.RoundingMinutes)
	}
	return helper.TimedRentalAmount(playedIntervals(sess, until, pauses), sess.PricePerHour, pb.rulesFor(sess.RatePlanId),
		sess.MinMinutes, sess.RoundingMinutes)
}

// currentPrice: harga per jam yang berlaku sekarang untuk sebuah rate plan.
func (pb priceBook) currentPrice(planID *uuid.UUID, base int64, at time.Time) (int64, string) {
	return helper.PriceAt(at, base, pb.rulesFor(planID))
}
