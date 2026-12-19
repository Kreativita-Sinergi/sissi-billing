// Package mapper mengubah entity menjadi DTO response.
package mapper

import (
	"encoding/json"
	"time"

	"sissi-billing/data/response"
	"sissi-billing/entity"
	"sissi-billing/helper"

	"github.com/google/uuid"
)

func User(u entity.User) response.UserResponse {
	return response.UserResponse{
		Id: u.Id, Name: u.Name, Username: u.Username, Role: u.Role,
		IsActive: u.IsActive, LastLoginAt: u.LastLoginAt, CreatedAt: u.CreatedAt,
		IsPlatformAdmin:    u.IsActive && helper.IsPlatformAdmin(u.Username, u.TenantId),
		MustChangePassword: u.MustChangePassword,
		StationScope:       u.EffectiveScope(),
	}
}

func Tenant(t entity.Tenant, now time.Time) response.TenantResponse {
	out := response.TenantResponse{Id: t.Id, Name: t.Name, Slug: t.Slug, Status: t.Status, IsPlatform: t.IsPlatform(), Access: t.Access(now), SyncMode: t.SyncMode}
	// Tenant platform bukan rental: tidak punya masa uji coba / langganan.
	if !out.IsPlatform {
		out.TrialEndsAt, out.DaysLeft = t.TrialEndsAt, t.DaysLeft(now)
		out.PaidUntil, out.Plan = t.PaidUntil, t.Plan
	}
	return out
}

func Setting(s entity.Setting) response.SettingResponse {
	return response.SettingResponse{
		BusinessName: s.BusinessName, Address: s.Address, Phone: s.Phone,
		WarnBeforeMinutes: s.WarnBeforeMinutes, TaxPercent: s.TaxPercent,
		ReceiptFooter: s.ReceiptFooter, IdleMessage: s.IdleMessage, BookingHoldMinutes: s.BookingHoldMinutes,
		PcOfflineGraceMinutes: s.PcOfflineGraceMinutes,
		LoyaltyEnabled:        s.LoyaltyEnabled,
		LoyaltyEarnPerRp:      s.LoyaltyEarnPerRp,
		LoyaltyPointValueRp:   s.LoyaltyPointValueRp,
		EnableConsole:         s.EnableConsole,
		EnablePc:              s.EnablePc,
		PrepayPackages:        s.PrepayPackages,
		HasQris:               s.HasQris, QrisUpdatedAt: s.QrisUpdatedAt,
		TvBackground: s.TvBackground, TvBackgroundDim: s.TvBackgroundDim, UpdatedAt: s.UpdatedAt,
	}
}

func RatePlan(r entity.RatePlan, stationCount int, rules []entity.RateRule) response.RatePlanResponse {
	out := response.RatePlanResponse{
		Id: r.Id, Name: r.Name, ConsoleType: r.ConsoleType, PricePerHour: r.PricePerHour,
		MinMinutes: r.MinMinutes, RoundingMinutes: r.RoundingMinutes, IsActive: r.IsActive, StationCount: stationCount,
		Rules: []response.RateRuleResponse{},
	}
	for _, rule := range rules {
		out.Rules = append(out.Rules, RateRule(rule))
	}
	return out
}

func Package(p entity.Package) response.PackageResponse {
	items := make([]response.PackageItemResponse, 0, len(p.Items))
	for _, it := range p.Items {
		items = append(items, response.PackageItemResponse{
			ProductId:    it.ProductId,
			ProductName:  it.ProductName,
			ProductPrice: it.ProductPrice,
			Qty:          it.Qty,
		})
	}
	_, offset := time.Now().In(helper.Location).Zone()
	days := p.AvailableDays
	if days == nil {
		days = []int32{}
	}
	return response.PackageResponse{
		Id: p.Id, Name: p.Name, ConsoleType: p.ConsoleType, DurationMinutes: p.DurationMinutes,
		Price: p.Price, IsActive: p.IsActive, Items: items,
		AvailableDays: days, AvailableStart: p.AvailableStart, AvailableEnd: p.AvailableEnd,
		UtcOffsetMinutes: offset / 60,
	}
}

func Packages(items []entity.Package) []response.PackageResponse {
	out := make([]response.PackageResponse, 0, len(items))
	for _, p := range items {
		out = append(out, Package(p))
	}
	return out
}

func Product(p entity.Product, soldToday int) response.ProductResponse {
	return response.ProductResponse{
		Id: p.Id, Name: p.Name, Category: p.Category, Price: p.Price, Stock: p.Stock,
		IsActive: p.IsActive, SoldToday: soldToday,
	}
}

func SessionOrder(o entity.SessionOrder) response.SessionOrderResponse {
	return response.SessionOrderResponse{
		Id: o.Id, ProductId: o.ProductId, ProductName: o.ProductName, Price: o.Price, Qty: o.Qty,
		Subtotal: o.Price * int64(o.Qty), Note: o.Note, IsCombo: o.IsCombo, Paid: o.TransactionId != nil, CreatedAt: o.CreatedAt,
	}
}

func SessionEvent(e entity.SessionEvent) response.SessionEventResponse {
	return response.SessionEventResponse{
		Id: e.Id, SessionId: e.SessionId, StationId: e.StationId, StationName: e.StationName,
		Type: e.Type, Message: e.Message, UserName: e.UserName, CreatedAt: e.CreatedAt,
	}
}

func SessionEvents(items []entity.SessionEvent) []response.SessionEventResponse {
	out := make([]response.SessionEventResponse, 0, len(items))
	for _, e := range items {
		out = append(out, SessionEvent(e))
	}
	return out
}

func DeviceCall(c entity.DeviceCall) response.DeviceCallResponse {
	source := c.Source
	if source == "" {
		source = entity.CallSourceDevice
	}
	out := response.DeviceCallResponse{
		Id: c.Id, DeviceId: c.DeviceId, StationId: c.StationId, StationName: c.StationName, Source: source, Kind: c.Kind,
		Message: c.Message, Items: []response.CallItem{}, PackageId: c.Payload.PackageId, PackageName: c.Payload.PackageName,
		Status: c.Status, HandledBy: c.HandledBy, CreatedAt: c.CreatedAt, HandledAt: c.HandledAt,
	}
	for _, it := range c.Payload.Items {
		out.Items = append(out.Items, response.CallItem{ProductId: it.ProductId, Name: it.Name, Qty: it.Qty, Price: it.Price})
	}
	out.Actionable = c.Status == "open" &&
		((c.Kind == entity.CallOrder && len(out.Items) > 0) || (c.Kind == entity.CallExtend && c.Payload.PackageId != nil))
	return out
}

func Shift(s entity.Shift, t entity.ShiftTotals, topups map[string]int64) response.ShiftResponse {
	out := response.ShiftResponse{
		Id: s.Id, UserName: s.UserName, Status: s.Status, OpeningCash: s.OpeningCash, ClosingCash: s.ClosingCash,
		CashSales: t.CashSales, NonCashSales: t.NonCashSales, Transactions: t.Transactions, Voided: t.Voided,
		ByMethod: t.ByMethod, Note: s.Note, ClosedBy: s.ClosedBy, OpenedAt: s.OpenedAt, ClosedAt: s.ClosedAt,
	}
	for method, v := range topups {
		if method == entity.PaymentCash {
			out.TopupCash += v
		} else {
			out.TopupNonCash += v
		}
	}
	// Uang isi ulang saldo tunai juga masuk laci.
	out.ExpectedCash = s.OpeningCash + t.CashSales + out.TopupCash
	if s.ClosingCash != nil {
		diff := *s.ClosingCash - out.ExpectedCash
		out.Difference = &diff
	}
	return out
}

func Transaction(t entity.Transaction, items []entity.TransactionItem) response.TransactionResponse {
	out := response.TransactionResponse{
		Id: t.Id, Number: t.Number, SessionId: t.SessionId, StationName: t.StationName, CustomerName: t.CustomerName,
		RentalAmount: t.RentalAmount, FnbAmount: t.FnbAmount, Discount: t.Discount, Tax: t.Tax, Total: t.Total,
		Paid: t.Paid, ChangeAmount: t.ChangeAmount, PaymentMethod: t.PaymentMethod, PlaySeconds: t.PlaySeconds,
		Status: t.Status, Note: t.Note, CashierName: t.CashierName, MemberId: t.MemberId,
		PointsEarned: t.PointsEarned, PointsRedeemed: t.PointsRedeemed, PointsDiscount: t.PointsDiscount,
		CreatedAt: t.CreatedAt, VoidedAt: t.VoidedAt, BoughtMinutes: t.MemberTimeMinutes,
	}
	for _, it := range items {
		out.Items = append(out.Items, response.TransactionItemResponse{
			Id: it.Id, Kind: it.Kind, ProductId: it.ProductId, Name: it.Name, Qty: it.Qty, Price: it.Price, Subtotal: it.Subtotal,
		})
	}
	return out
}

func RateRule(r entity.RateRule) response.RateRuleResponse {
	return response.RateRuleResponse{
		Id: r.Id, RatePlanId: r.RatePlanId, Name: r.Name, Days: r.Days, StartMinute: r.StartMinute,
		EndMinute: r.EndMinute, PricePerHour: r.PricePerHour, IsActive: r.IsActive,
	}
}

func Member(m entity.Member, st entity.MemberStats) response.MemberResponse {
	return response.MemberResponse{
		Id: m.Id, Code: m.Code, Name: m.Name, Phone: m.Phone, Balance: m.Balance, LoyaltyPoints: m.LoyaltyPoints, TimeMinutes: m.TimeMinutes,
		Note: m.Note, IsActive: m.IsActive, Visits: st.Visits, TotalSpent: st.TotalSpent, LastVisit: st.LastVisit, CreatedAt: m.CreatedAt,
	}
}

func MemberLedger(l entity.MemberLedger) response.MemberLedgerResponse {
	return response.MemberLedgerResponse{
		Id: l.Id, Type: l.Type, Amount: l.Amount, Bonus: l.Bonus, BalanceAfter: l.BalanceAfter, PaymentMethod: l.PaymentMethod,
		Paid: l.Paid, TransactionId: l.TransactionId, Note: l.Note, UserName: l.UserName, CreatedAt: l.CreatedAt,
	}
}

func MemberPointLedger(l entity.MemberPointLedger) response.MemberPointLedgerResponse {
	return response.MemberPointLedgerResponse{
		Id: l.Id, TransactionId: l.TransactionId, Delta: l.Delta, BalanceAfter: l.BalanceAfter,
		Kind: l.Kind, Note: l.Note, UserName: l.UserName, CreatedAt: l.CreatedAt,
	}
}

func Booking(b entity.Booking) response.BookingResponse {
	return response.BookingResponse{
		Id: b.Id, StationId: b.StationId, StationName: b.StationName, MemberId: b.MemberId, CustomerName: b.CustomerName,
		Phone: b.Phone, StartAt: b.StartAt, EndAt: b.EndAt(), DurationMinutes: b.DurationMinutes, PackageId: b.PackageId,
		PackageName: b.PackageName, Status: b.Status, SessionId: b.SessionId, Note: b.Note, CreatedBy: b.CreatedBy,
		CreatedAt: b.CreatedAt,
	}
}

// AdminTenant: rental untuk halaman Admin Sissi. own = tenant akun admin
// yang sedang login.
func AdminTenant(o entity.TenantOverview, now time.Time, own uuid.UUID) response.AdminTenantResponse {
	return response.AdminTenantResponse{
		Id: o.Id, Name: o.Name, Status: o.Status, TrialEndsAt: o.TrialEndsAt,
		DaysLeft: o.DaysLeft(now), TrialExpired: o.TrialExpired(now), IsOwn: o.Id == own,
		PaidUntil: o.PaidUntil, Plan: o.Plan, Access: o.Access(now), EndsAt: o.AccessEndsAt(),
		CreatedAt: o.CreatedAt, UpdatedAt: o.UpdatedAt,
		Owner:  response.AdminTenantOwner{Name: o.OwnerName, Username: o.OwnerUsername, Phone: o.ContactPhone},
		Counts: response.AdminTenantCounts{Stations: o.Stations, Devices: o.Devices, Users: o.Users},
		Activity: response.AdminTenantActivity{
			LastSessionAt: o.LastSessionAt, LastLoginAt: o.LastLoginAt, Sessions30d: o.Sessions30d, Revenue30d: o.Revenue30d,
		},
	}
}

func SubscriptionPayment(p entity.SubscriptionPayment) response.SubscriptionPaymentResponse {
	return response.SubscriptionPaymentResponse{
		Id: p.Id, TenantId: p.TenantId, Amount: p.Amount, Months: p.Months, Plan: p.Plan, Method: p.Method,
		PaidAt: p.PaidAt, Note: p.Note, PeriodStart: p.PeriodStart, PeriodEnd: p.PeriodEnd,
		RecordedBy: p.RecordedByName, CreatedAt: p.CreatedAt,
	}
}

func TenantNote(n entity.TenantNote) response.TenantNoteResponse {
	return response.TenantNoteResponse{Id: n.Id, TenantId: n.TenantId, Body: n.Body, Author: n.Author, CreatedAt: n.CreatedAt}
}

func Announcement(a entity.Announcement) response.AnnouncementResponse {
	return response.AnnouncementResponse{Id: a.Id, Title: a.Title, Body: a.Body, Level: a.Level, StartsAt: a.StartsAt, EndsAt: a.EndsAt}
}

func AdminAnnouncement(a entity.Announcement, now time.Time) response.AdminAnnouncementResponse {
	return response.AdminAnnouncementResponse{
		AnnouncementResponse: Announcement(a), IsActive: a.IsActive, State: a.State(now),
		CreatedBy: a.CreatedBy, CreatedAt: a.CreatedAt, UpdatedAt: a.UpdatedAt,
	}
}

func AdminTeamMember(u entity.User, self uuid.UUID) response.AdminTeamMemberResponse {
	return response.AdminTeamMemberResponse{
		Id: u.Id, Name: u.Name, Username: u.Username, IsActive: u.IsActive, LastLoginAt: u.LastLoginAt,
		CreatedAt: u.CreatedAt, MustChangePassword: u.MustChangePassword, IsSelf: u.Id == self,
	}
}

func AuditEntry(e entity.AuditEntry) response.AuditEntryResponse {
	var detail any = map[string]any{}
	if len(e.Detail) > 0 {
		_ = json.Unmarshal(e.Detail, &detail)
	}
	return response.AuditEntryResponse{
		Id: e.Id, ActorId: e.ActorId, ActorName: e.ActorName, Action: e.Action, TenantId: e.TenantId,
		TenantName: e.TenantName, Target: e.Target, Detail: detail, CreatedAt: e.CreatedAt,
	}
}

func MemberTimeLedger(l entity.MemberTimeLedger) response.MemberTimeLedgerResponse {
	return response.MemberTimeLedgerResponse{
		Id: l.Id, Kind: l.Kind, DeltaMinutes: l.DeltaMinutes, BalanceAfter: l.BalanceAfter, TransactionId: l.TransactionId,
		SessionId: l.SessionId, Note: l.Note, UserName: l.UserName, CreatedAt: l.CreatedAt,
	}
}
