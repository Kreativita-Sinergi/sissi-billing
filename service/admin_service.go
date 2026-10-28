package service

import (
	"context"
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
// rental yang mendaftar. Satu-satunya service yang memakai
// repository.PlatformAdminRepository (query lintas tenant); hanya dipanggil
// dari rute /api/v1/admin/* di belakang middleware RequirePlatformAdmin.
//
// ctx tetap membawa tenant akun admin (dari AuthorizeJWT) = tenant platform.
// Tenant platform tidak pernah tampil atau bisa diubah lewat service ini.
type AdminService interface {
	// IsPlatformAdmin: akun yang login masih aktif, berada di tenant platform
	// (entity.PlatformTenantID), dan username-nya ada di PLATFORM_ADMINS.
	IsPlatformAdmin(ctx context.Context, userID uuid.UUID) (bool, error)
	ListTenants(ctx context.Context, search, status string) (response.AdminTenantListResponse, error)
	GetTenant(ctx context.Context, id uuid.UUID) (response.AdminTenantDetailResponse, error)
	UpdateTenant(ctx context.Context, actor helper.Actor, id uuid.UUID, in request.AdminTenantUpdateRequest) (response.AdminTenantResponse, error)
}

type adminService struct {
	admin   repository.PlatformAdminRepository
	tenants repository.TenantRepository
	users   repository.UserRepository
	devices repository.DeviceRepository
	hub     *realtime.Hub
	now     func() time.Time
}

func NewAdminService(admin repository.PlatformAdminRepository, tenants repository.TenantRepository,
	users repository.UserRepository, devices repository.DeviceRepository, hub *realtime.Hub) AdminService {
	return &adminService{admin: admin, tenants: tenants, users: users, devices: devices, hub: hub, now: time.Now}
}

const maxTrialExtensionDays = 365

var errTenantNotFound = helper.NewNotFound("Rental tidak ditemukan")

func (s *adminService) IsPlatformAdmin(ctx context.Context, userID uuid.UUID) (bool, error) {
	if !helper.PlatformAdminsConfigured() {
		return false, nil
	}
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

func (s *adminService) ListTenants(ctx context.Context, search, status string) (response.AdminTenantListResponse, error) {
	status = strings.ToLower(strings.TrimSpace(status))
	switch status {
	case "", entity.TenantTrial, entity.TenantActive, entity.TenantSuspended, entity.TenantFilterTrialExpired:
	default:
		return response.AdminTenantListResponse{}, helper.NewBadRequest("Filter status tidak dikenal")
	}
	now := s.now()
	items, err := s.admin.AdminListTenants(ctx, repository.AdminTenantFilter{
		Search: strings.ToLower(strings.TrimSpace(search)), Status: status, Now: now,
	})
	if err != nil {
		return response.AdminTenantListResponse{}, err
	}
	sum, err := s.admin.AdminSummarizeTenants(ctx, now)
	if err != nil {
		return response.AdminTenantListResponse{}, err
	}
	own := ownTenant(ctx)
	out := response.AdminTenantListResponse{
		Items: make([]response.AdminTenantResponse, 0, len(items)),
		Summary: response.AdminTenantSummary{
			Total: sum.Total, Trial: sum.Trial, TrialExpired: sum.TrialExpired, Active: sum.Active, Suspended: sum.Suspended,
		},
	}
	for _, o := range items {
		out.Items = append(out.Items, mapper.AdminTenant(o, now, own))
	}
	return out, nil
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
	out := response.AdminTenantDetailResponse{
		AdminTenantResponse: mapper.AdminTenant(o, now, ownTenant(ctx)),
		Today:               response.AdminTenantToday{Transactions: count, Revenue: revenue},
		Users:               make([]response.UserResponse, 0, len(users)),
	}
	for _, u := range users {
		out.Users = append(out.Users, mapper.User(u))
	}
	return out, nil
}

func (s *adminService) UpdateTenant(ctx context.Context, actor helper.Actor, id uuid.UUID, in request.AdminTenantUpdateRequest) (response.AdminTenantResponse, error) {
	if in.Name == nil && in.Status == nil && in.TrialEndsAt == nil && in.ExtendTrialDays == nil {
		return response.AdminTenantResponse{}, helper.NewBadRequest("Tidak ada perubahan")
	}
	if in.TrialEndsAt != nil && in.ExtendTrialDays != nil {
		return response.AdminTenantResponse{}, helper.NewBadRequest("Pilih salah satu: tanggal akhir trial atau tambah hari")
	}
	cur, err := s.tenants.FindById(ctx, id)
	// Tenant platform bukan rental: tidak bisa diubah (atau dinonaktifkan).
	if repository.IsNoRows(err) || (err == nil && cur.IsPlatform()) {
		return response.AdminTenantResponse{}, errTenantNotFound
	}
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

	if _, err := s.admin.AdminUpdateTenant(ctx, next); repository.IsNoRows(err) {
		return response.AdminTenantResponse{}, errTenantNotFound
	} else if err != nil {
		return response.AdminTenantResponse{}, err
	}
	log.Printf("🛡️ Admin Sissi %s (%s) mengubah rental %s %q: status %s→%s, trial %s→%s",
		actor.Name, actor.Id, id, next.Name, cur.Status, next.Status, fmtTrial(cur.TrialEndsAt), fmtTrial(next.TrialEndsAt))

	if next.Status == entity.TenantSuspended && cur.Status != entity.TenantSuspended {
		s.disconnectTenant(ctx, id)
	}
	o, err := s.admin.AdminFindTenant(ctx, id, now)
	if err != nil {
		return response.AdminTenantResponse{}, err
	}
	return mapper.AdminTenant(o, now, ownTenant(ctx)), nil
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
