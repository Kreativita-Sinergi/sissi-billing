package service

import (
	"context"
	"encoding/json"
	"log"
	"strings"
	"time"
	"unicode/utf8"

	"sissi-billing/data/request"
	"sissi-billing/data/response"
	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/helper/mapper"
	"sissi-billing/realtime"
	"sissi-billing/repository"

	"github.com/google/uuid"
)

// AdminService: halaman Admin Sissi — tim Sissi melihat dan mengatur semua
// rental yang mendaftar, langganan, akun pemilik, pengumuman, pengaturan
// platform, tim admin, dan log aktivitas. Satu-satunya service yang memakai
// repository.PlatformAdminRepository (query lintas tenant) dan yang mengubah
// repository.PlatformRepository; hanya dipanggil dari rute /api/v1/admin/*
// di belakang middleware RequirePlatformAdmin.
//
// Setiap perubahan dicatat ke log aktivitas (admin_audit_log) dalam
// transaksi yang sama dengan perubahannya.
//
// ctx tetap membawa tenant akun admin (dari AuthorizeJWT) = tenant platform.
// Tenant platform tidak pernah tampil atau bisa diubah lewat service ini.
type AdminService interface {
	// IsPlatformAdmin: akun yang login masih aktif dan berada di tenant
	// platform (entity.PlatformTenantID).
	IsPlatformAdmin(ctx context.Context, userID uuid.UUID) (bool, error)
	Dashboard(ctx context.Context) (response.AdminDashboardResponse, error)

	ListTenants(ctx context.Context, search, status string) (response.AdminTenantListResponse, error)
	GetTenant(ctx context.Context, id uuid.UUID) (response.AdminTenantDetailResponse, error)
	UpdateTenant(ctx context.Context, actor helper.Actor, id uuid.UUID, in request.AdminTenantUpdateRequest) (response.AdminTenantResponse, error)

	ListPayments(ctx context.Context, tenantID uuid.UUID) ([]response.SubscriptionPaymentResponse, error)
	RecordPayment(ctx context.Context, actor helper.Actor, tenantID uuid.UUID, in request.AdminPaymentRequest) (response.AdminPaymentResult, error)
	DeletePayment(ctx context.Context, actor helper.Actor, tenantID, paymentID uuid.UUID) (response.AdminPaymentResult, error)

	ResetUserPassword(ctx context.Context, actor helper.Actor, tenantID, userID uuid.UUID) (response.TempPasswordResponse, error)
	SetUserActive(ctx context.Context, actor helper.Actor, tenantID, userID uuid.UUID, active bool) (response.UserResponse, error)
	ListNotes(ctx context.Context, tenantID uuid.UUID) ([]response.TenantNoteResponse, error)
	AddNote(ctx context.Context, actor helper.Actor, tenantID uuid.UUID, in request.AdminNoteRequest) (response.TenantNoteResponse, error)
	DeleteNote(ctx context.Context, actor helper.Actor, tenantID, noteID uuid.UUID) error

	ListAnnouncements(ctx context.Context) ([]response.AdminAnnouncementResponse, error)
	CreateAnnouncement(ctx context.Context, actor helper.Actor, in request.AnnouncementRequest) (response.AdminAnnouncementResponse, error)
	UpdateAnnouncement(ctx context.Context, actor helper.Actor, id uuid.UUID, in request.AnnouncementRequest) (response.AdminAnnouncementResponse, error)
	DeleteAnnouncement(ctx context.Context, actor helper.Actor, id uuid.UUID) error
	GetSettings(ctx context.Context) (response.PlatformSettingsResponse, error)
	SaveSettings(ctx context.Context, actor helper.Actor, in request.PlatformSettingsRequest) (response.PlatformSettingsResponse, error)

	ListTeam(ctx context.Context, actor helper.Actor) ([]response.AdminTeamMemberResponse, error)
	AddTeamMember(ctx context.Context, actor helper.Actor, in request.AdminTeamRequest) (response.TempPasswordResponse, error)
	SetTeamMemberActive(ctx context.Context, actor helper.Actor, id uuid.UUID, active bool) (response.AdminTeamMemberResponse, error)
	ResetTeamMemberPassword(ctx context.Context, actor helper.Actor, id uuid.UUID) (response.TempPasswordResponse, error)
	DeleteTeamMember(ctx context.Context, actor helper.Actor, id uuid.UUID) error

	ListAudit(ctx context.Context, q AuditQuery) (AuditPage, error)
}

type adminService struct {
	tx       repository.TxManager
	admin    repository.PlatformAdminRepository
	content  repository.PlatformRepository
	platform PlatformService
	tenants  repository.TenantRepository
	users    repository.UserRepository
	devices  repository.DeviceRepository
	hub      *realtime.Hub
	now      func() time.Time
}

func NewAdminService(tx repository.TxManager, admin repository.PlatformAdminRepository, content repository.PlatformRepository,
	platform PlatformService, tenants repository.TenantRepository, users repository.UserRepository,
	devices repository.DeviceRepository, hub *realtime.Hub) AdminService {
	return &adminService{tx: tx, admin: admin, content: content, platform: platform, tenants: tenants, users: users,
		devices: devices, hub: hub, now: time.Now}
}

const maxTrialExtensionDays = 365

var errTenantNotFound = helper.NewNotFound("Rental tidak ditemukan")

// Aksi di log aktivitas Admin Sissi.
const (
	AuditTenantStatus        = "tenant.status"
	AuditTenantTrial         = "tenant.trial"
	AuditTenantRename        = "tenant.rename"
	AuditPaymentCreate       = "payment.create"
	AuditPaymentDelete       = "payment.delete"
	AuditUserResetPassword   = "user.reset_password"
	AuditUserActivate        = "user.activate"
	AuditUserDeactivate      = "user.deactivate"
	AuditNoteCreate          = "note.create"
	AuditNoteDelete          = "note.delete"
	AuditAnnouncementCreate  = "announcement.create"
	AuditAnnouncementUpdate  = "announcement.update"
	AuditAnnouncementDelete  = "announcement.delete"
	AuditSettingsUpdate      = "settings.update"
	AuditAdminCreate         = "admin.create"
	AuditAdminActivate       = "admin.activate"
	AuditAdminDeactivate     = "admin.deactivate"
	AuditAdminResetPassword  = "admin.reset_password"
	AuditAdminDelete         = "admin.delete"
	auditDetailExcerptLength = 80
)

// AuditActions: semua aksi yang dikenal (untuk validasi filter).
var AuditActions = []string{
	AuditTenantStatus, AuditTenantTrial, AuditTenantRename, AuditPaymentCreate, AuditPaymentDelete,
	AuditUserResetPassword, AuditUserActivate, AuditUserDeactivate, AuditNoteCreate, AuditNoteDelete,
	AuditAnnouncementCreate, AuditAnnouncementUpdate, AuditAnnouncementDelete, AuditSettingsUpdate,
	AuditAdminCreate, AuditAdminActivate, AuditAdminDeactivate, AuditAdminResetPassword, AuditAdminDelete,
}

// audit mencatat satu perubahan. Dipanggil di dalam transaksi perubahannya.
// detail TIDAK boleh berisi password.
func (s *adminService) audit(ctx context.Context, actor helper.Actor, action string, tenantID *uuid.UUID, target string, detail map[string]any) error {
	if detail == nil {
		detail = map[string]any{}
	}
	body, err := json.Marshal(detail)
	if err != nil {
		return err
	}
	var actorID *uuid.UUID
	if actor.Id != uuid.Nil {
		id := actor.Id
		actorID = &id
	}
	return s.admin.AdminInsertAudit(ctx, entity.AuditEntry{
		ActorId: actorID, ActorName: actor.Name, Action: action, TenantId: tenantID, Target: target, Detail: body,
	})
}

func excerpt(s string) string {
	s = strings.Join(strings.Fields(s), " ")
	if utf8.RuneCountInString(s) <= auditDetailExcerptLength {
		return s
	}
	return string([]rune(s)[:auditDetailExcerptLength]) + "…"
}

func (s *adminService) IsPlatformAdmin(ctx context.Context, userID uuid.UUID) (bool, error) {
	// Disaring tenant di ctx (tenant akun yang login), bukan lintas tenant.
	user, err := s.users.FindById(ctx, userID)
	if repository.IsNoRows(err) {
		return false, nil
	}
	if err != nil {
		return false, err
	}
	return user.IsActive && helper.IsPlatformAdmin(user.Username, user.TenantId), nil
}

// ownTenant: tenant akun admin yang sedang login.
func ownTenant(ctx context.Context) uuid.UUID {
	id, _ := helper.TenantID(ctx)
	return id
}

func summaryResponse(sum entity.TenantSummary) response.AdminTenantSummary {
	return response.AdminTenantSummary{
		Total: sum.Total, Trial: sum.Trial, TrialExpired: sum.TrialExpired, Active: sum.Active,
		Subscribed: sum.Subscribed, SubscriptionExpired: sum.SubscriptionExpired, Suspended: sum.Suspended,
	}
}

func (s *adminService) mapTenants(ctx context.Context, items []entity.TenantOverview, now time.Time) []response.AdminTenantResponse {
	own := ownTenant(ctx)
	out := make([]response.AdminTenantResponse, 0, len(items))
	for _, o := range items {
		out = append(out, mapper.AdminTenant(o, now, own))
	}
	return out
}

func (s *adminService) ListTenants(ctx context.Context, search, status string) (response.AdminTenantListResponse, error) {
	status = strings.ToLower(strings.TrimSpace(status))
	switch status {
	case "", entity.TenantTrial, entity.TenantActive, entity.TenantSuspended, entity.TenantFilterTrialExpired,
		entity.TenantFilterSubscriptionExpired, entity.TenantFilterExpiring:
	default:
		return response.AdminTenantListResponse{}, helper.NewBadRequest("Filter status tidak dikenal")
	}
	now := s.now()
	f := repository.AdminTenantFilter{Search: strings.ToLower(strings.TrimSpace(search)), Status: status, Now: now}
	if status == entity.TenantFilterExpiring {
		f.Order = "ends_at"
	}
	items, err := s.admin.AdminListTenants(ctx, f)
	if err != nil {
		return response.AdminTenantListResponse{}, err
	}
	sum, err := s.admin.AdminSummarizeTenants(ctx, now)
	if err != nil {
		return response.AdminTenantListResponse{}, err
	}
	return response.AdminTenantListResponse{Items: s.mapTenants(ctx, items, now), Summary: summaryResponse(sum)}, nil
}

// signupDays: 30 hari terakhir (zona bisnis) termasuk hari ini, lama → baru.
const signupDays = 30

func (s *adminService) Dashboard(ctx context.Context) (response.AdminDashboardResponse, error) {
	now := s.now()
	local := now.In(helper.Location)
	today := startOfDay(local)
	var out response.AdminDashboardResponse

	sum, err := s.admin.AdminSummarizeTenants(ctx, now)
	if err != nil {
		return out, err
	}
	out.Summary = summaryResponse(sum)
	if out.Today.Transactions, out.Today.Revenue, err = s.admin.AdminAllSales(ctx, today); err != nil {
		return out, err
	}
	if out.Last30d.Transactions, out.Last30d.Revenue, err = s.admin.AdminAllSales(ctx, window30(now)); err != nil {
		return out, err
	}
	monthStart := time.Date(local.Year(), local.Month(), 1, 0, 0, 0, 0, helper.Location)
	if out.SubscriptionMonth.Payments, out.SubscriptionMonth.Amount, err = s.admin.AdminSubscriptionTotals(ctx, monthStart); err != nil {
		return out, err
	}
	if out.DevicesOnline, err = s.admin.AdminCountRentalDevices(ctx, s.hub.OnlineDevices()); err != nil {
		return out, err
	}

	first := today.AddDate(0, 0, -(signupDays - 1))
	times, err := s.admin.AdminSignupTimes(ctx, first)
	if err != nil {
		return out, err
	}
	perDay := map[string]int{}
	for _, t := range times {
		perDay[t.In(helper.Location).Format(time.DateOnly)]++
	}
	out.Signups = make([]response.AdminDayCount, 0, signupDays)
	for d := 0; d < signupDays; d++ {
		key := first.AddDate(0, 0, d).Format(time.DateOnly)
		out.Signups = append(out.Signups, response.AdminDayCount{Date: key, Count: perDay[key]})
	}

	expiring, err := s.admin.AdminListTenants(ctx, repository.AdminTenantFilter{
		Status: entity.TenantFilterExpiring, Order: "ends_at", Limit: 10, Now: now,
	})
	if err != nil {
		return out, err
	}
	recent, err := s.admin.AdminListTenants(ctx, repository.AdminTenantFilter{Limit: 8, Now: now})
	if err != nil {
		return out, err
	}
	out.Expiring = s.mapTenants(ctx, expiring, now)
	out.Recent = s.mapTenants(ctx, recent, now)
	return out, nil
}

func window30(now time.Time) time.Time { return now.AddDate(0, 0, -30) }

// stationStatus: sama dengan StationService (sesi berjalan menimpa perawatan).
func stationStatus(st entity.AdminStation) string {
	switch {
	case st.SessionStatus != "":
		return st.SessionStatus
	case !st.IsActive:
		return StationMaintenance
	}
	return StationIdle
}

func (s *adminService) GetTenant(ctx context.Context, id uuid.UUID) (response.AdminTenantDetailResponse, error) {
	now := s.now()
	o, err := s.admin.AdminFindTenant(ctx, id, now)
	if repository.IsNoRows(err) {
		return response.AdminTenantDetailResponse{}, errTenantNotFound
	}
	if err != nil {
		return response.AdminTenantDetailResponse{}, err
	}
	count, revenue, err := s.admin.AdminTenantSales(ctx, id, startOfDay(now.In(helper.Location)))
	if err != nil {
		return response.AdminTenantDetailResponse{}, err
	}
	users, err := s.admin.AdminListTenantUsers(ctx, id)
	if err != nil {
		return response.AdminTenantDetailResponse{}, err
	}
	stations, err := s.admin.AdminListTenantStations(ctx, id)
	if err != nil {
		return response.AdminTenantDetailResponse{}, err
	}
	devices, err := s.admin.AdminListTenantDevices(ctx, id)
	if err != nil {
		return response.AdminTenantDetailResponse{}, err
	}
	out := response.AdminTenantDetailResponse{
		AdminTenantResponse: mapper.AdminTenant(o, now, ownTenant(ctx)),
		Today:               response.AdminTenantToday{Transactions: count, Revenue: revenue},
		Users:               make([]response.UserResponse, 0, len(users)),
		Stations:            make([]response.AdminStationBrief, 0, len(stations)),
		Devices:             make([]response.AdminDeviceBrief, 0, len(devices)),
	}
	for _, u := range users {
		out.Users = append(out.Users, mapper.User(u))
	}
	for _, st := range stations {
		out.Stations = append(out.Stations, response.AdminStationBrief{
			Id: st.Id, Code: st.Code, Name: st.Name, ConsoleType: st.ConsoleType, Status: stationStatus(st), IsActive: st.IsActive,
		})
	}
	for _, d := range devices {
		out.Devices = append(out.Devices, response.AdminDeviceBrief{
			Id: d.Id, Name: d.Name, Model: d.Model, AppVersion: d.AppVersion, Online: s.hub.IsOnline(d.Id),
			LastSeenAt: d.LastSeenAt, StationName: d.StationName,
		})
	}
	return out, nil
}

// findRental: rental (bukan tenant platform) atau 404.
func (s *adminService) findRental(ctx context.Context, id uuid.UUID) (entity.Tenant, error) {
	cur, err := s.tenants.FindById(ctx, id)
	if repository.IsNoRows(err) || (err == nil && cur.IsPlatform()) {
		return entity.Tenant{}, errTenantNotFound
	}
	return cur, err
}

func (s *adminService) UpdateTenant(ctx context.Context, actor helper.Actor, id uuid.UUID, in request.AdminTenantUpdateRequest) (response.AdminTenantResponse, error) {
	if in.Name == nil && in.Status == nil && in.TrialEndsAt == nil && in.ExtendTrialDays == nil {
		return response.AdminTenantResponse{}, helper.NewBadRequest("Tidak ada perubahan")
	}
	if in.TrialEndsAt != nil && in.ExtendTrialDays != nil {
		return response.AdminTenantResponse{}, helper.NewBadRequest("Pilih salah satu: tanggal akhir trial atau tambah hari")
	}
	// Tenant platform bukan rental: tidak bisa diubah (atau dinonaktifkan).
	cur, err := s.findRental(ctx, id)
	if err != nil {
		return response.AdminTenantResponse{}, err
	}
	now := s.now()
	next := cur
	if in.Name != nil {
		name := strings.TrimSpace(*in.Name)
		if name == "" || utf8.RuneCountInString(name) > 100 {
			return response.AdminTenantResponse{}, helper.NewBadRequest("Nama rental wajib diisi (maksimal 100 karakter)")
		}
		next.Name = name
	}
	if in.Status != nil {
		switch status := strings.ToLower(strings.TrimSpace(*in.Status)); status {
		case entity.TenantTrial, entity.TenantActive, entity.TenantSuspended:
			next.Status = status
		default:
			return response.AdminTenantResponse{}, helper.NewBadRequest("Status harus trial, active, atau suspended")
		}
	}
	if in.TrialEndsAt != nil {
		if in.TrialEndsAt.IsZero() {
			return response.AdminTenantResponse{}, helper.NewBadRequest("Tanggal akhir trial tidak valid")
		}
		end := *in.TrialEndsAt
		next.TrialEndsAt = &end
	}
	if in.ExtendTrialDays != nil {
		days := *in.ExtendTrialDays
		if days < 1 || days > maxTrialExtensionDays {
			return response.AdminTenantResponse{}, helper.NewBadRequest("Perpanjangan trial harus 1–365 hari")
		}
		// Trial yang masih berjalan diperpanjang dari tanggal akhirnya; yang
		// sudah habis (atau belum punya tanggal) dari sekarang.
		base := now
		if cur.TrialEndsAt != nil && cur.TrialEndsAt.After(now) {
			base = *cur.TrialEndsAt
		}
		end := base.AddDate(0, 0, days)
		next.TrialEndsAt = &end
	}
	if next.Status == entity.TenantTrial && next.TrialEndsAt == nil {
		return response.AdminTenantResponse{}, helper.NewBadRequest("Tentukan tanggal akhir masa uji coba")
	}
	if next.Status == entity.TenantSuspended && id == ownTenant(ctx) {
		return response.AdminTenantResponse{}, helper.NewBadRequest("Tidak bisa menonaktifkan rental Anda sendiri")
	}

	err = s.tx.Do(ctx, func(ctx context.Context) error {
		if _, err := s.admin.AdminUpdateTenant(ctx, next); repository.IsNoRows(err) {
			return errTenantNotFound
		} else if err != nil {
			return err
		}
		tid := id
		if next.Name != cur.Name {
			if err := s.audit(ctx, actor, AuditTenantRename, &tid, next.Name, map[string]any{"from": cur.Name, "to": next.Name}); err != nil {
				return err
			}
		}
		if next.Status != cur.Status {
			if err := s.audit(ctx, actor, AuditTenantStatus, &tid, next.Name, map[string]any{"from": cur.Status, "to": next.Status}); err != nil {
				return err
			}
		}
		if !sameTime(cur.TrialEndsAt, next.TrialEndsAt) {
			detail := map[string]any{"from": cur.TrialEndsAt, "to": next.TrialEndsAt}
			if in.ExtendTrialDays != nil {
				detail["extend_days"] = *in.ExtendTrialDays
			}
			if err := s.audit(ctx, actor, AuditTenantTrial, &tid, next.Name, detail); err != nil {
				return err
			}
		}
		return nil
	})
	if err != nil {
		return response.AdminTenantResponse{}, err
	}
	log.Printf("🛡️ Admin Sissi %s (%s) mengubah rental %s %q: status %s→%s, trial %s→%s",
		actor.Name, actor.Id, id, next.Name, cur.Status, next.Status, fmtTrial(cur.TrialEndsAt), fmtTrial(next.TrialEndsAt))

	if next.Status == entity.TenantSuspended && cur.Status != entity.TenantSuspended {
		s.disconnectTenant(ctx, id)
	}
	return s.tenantResponse(ctx, id, now)
}

func (s *adminService) tenantResponse(ctx context.Context, id uuid.UUID, now time.Time) (response.AdminTenantResponse, error) {
	o, err := s.admin.AdminFindTenant(ctx, id, now)
	if repository.IsNoRows(err) {
		return response.AdminTenantResponse{}, errTenantNotFound
	}
	if err != nil {
		return response.AdminTenantResponse{}, err
	}
	return mapper.AdminTenant(o, now, ownTenant(ctx)), nil
}

func sameTime(a, b *time.Time) bool {
	if a == nil || b == nil {
		return a == b
	}
	return a.Equal(*b)
}

// disconnectTenant memutus WebSocket monitor kasir dan TV milik rental yang
// baru dinonaktifkan. Request HTTP berikutnya sudah ditolak middleware (status
// tenant dibaca dari database setiap request); ini menutup koneksi yang sudah
// terbuka, dan sambungan ulangnya ikut ditolak.
func (s *adminService) disconnectTenant(ctx context.Context, id uuid.UUID) {
	admins := s.hub.DisconnectTenant(id)
	devices, err := s.devices.FindAll(helper.WithTenant(ctx, id))
	if err != nil {
		log.Printf("⚠️ Admin Sissi: gagal membaca TV rental %s: %v", id, err)
	}
	for _, d := range devices {
		s.hub.DisconnectDevice(d.Id)
	}
	log.Printf("🛡️ Rental %s dinonaktifkan: %d monitor kasir & %d TV diputus", id, admins, len(devices))
}

func fmtTrial(t *time.Time) string {
	if t == nil {
		return "-"
	}
	return t.In(helper.Location).Format("2006-01-02 15:04")
}

// ── Log aktivitas ────────────────────────────────────────────────────────

// AuditQuery: filter GET /admin/audit. From/To = tanggal "YYYY-MM-DD" (zona
// bisnis, To ikut dihitung).
type AuditQuery struct {
	TenantId string
	Action   string
	From     string
	To       string
	Page     int
	Limit    int
}

type AuditPage struct {
	Items []response.AuditEntryResponse
	Page  int
	Limit int
	Total int64
}

func (s *adminService) ListAudit(ctx context.Context, q AuditQuery) (AuditPage, error) {
	f := repository.AdminAuditFilter{Page: q.Page, Limit: q.Limit}
	if f.Page < 1 {
		f.Page = 1
	}
	if f.Limit < 1 {
		f.Limit = 20
	}
	if f.Limit > 100 {
		f.Limit = 100
	}
	if v := strings.TrimSpace(q.TenantId); v != "" {
		id, err := uuid.Parse(v)
		if err != nil {
			return AuditPage{}, helper.NewBadRequest("Filter rental tidak valid")
		}
		f.TenantId = &id
	}
	if f.Action = strings.TrimSpace(q.Action); f.Action != "" {
		known := false
		for _, a := range AuditActions {
			known = known || a == f.Action
		}
		if !known {
			return AuditPage{}, helper.NewBadRequest("Filter aksi tidak dikenal")
		}
	}
	parse := func(v string) (*time.Time, error) {
		if v = strings.TrimSpace(v); v == "" {
			return nil, nil
		}
		d, err := time.ParseInLocation(time.DateOnly, v, helper.Location)
		if err != nil {
			return nil, helper.NewBadRequest("Tanggal harus berformat YYYY-MM-DD")
		}
		return &d, nil
	}
	var err error
	if f.From, err = parse(q.From); err != nil {
		return AuditPage{}, err
	}
	if f.To, err = parse(q.To); err != nil {
		return AuditPage{}, err
	}
	if f.To != nil {
		end := f.To.AddDate(0, 0, 1)
		f.To = &end
	}
	items, total, err := s.admin.AdminListAudit(ctx, f)
	if err != nil {
		return AuditPage{}, err
	}
	out := AuditPage{Items: make([]response.AuditEntryResponse, 0, len(items)), Page: f.Page, Limit: f.Limit, Total: total}
	for _, e := range items {
		out.Items = append(out.Items, mapper.AuditEntry(e))
	}
	return out, nil
}
