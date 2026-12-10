package service

import (
	"context"
	"log"
	"strings"
	"sync"
	"time"

	"sissi-billing/data/response"
	"sissi-billing/entity"
	"sissi-billing/helper/mapper"
	"sissi-billing/repository"
)

// PlatformService membaca pengaturan platform (satu baris, di-cache di
// memori) dan pengumuman yang sedang tayang. Dipakai middleware (pemblokiran
// trial/langganan habis), pendaftaran (lama trial), halaman depan
// (/public/config), dan aplikasi rental (/announcements). Perubahan
// pengaturan & pengumuman hanya lewat AdminService, yang memanggil
// Invalidate setelah menyimpan.
type PlatformService interface {
	Settings(ctx context.Context) (entity.PlatformSettings, error)
	// EnforceExpiry: trial / langganan habis diblokir (402) untuk perubahan
	// data. Menyala bila pengaturan enforce_expiry = true ATAU env
	// TRIAL_ENFORCE=true.
	EnforceExpiry(ctx context.Context) bool
	// TrialDays: lama trial rental baru (pengaturan, atau env TRIAL_DAYS / 14).
	TrialDays(ctx context.Context) int
	SettingsResponse(ctx context.Context) (response.PlatformSettingsResponse, error)
	PublicConfig(ctx context.Context) (response.PublicConfigResponse, error)
	LiveAnnouncements(ctx context.Context) ([]response.AnnouncementResponse, error)
	// Invalidate membuang cache pengaturan (setelah disimpan).
	Invalidate()
}

// platformSettingsTTL: umur cache pengaturan. Perubahan dari halaman admin
// langsung berlaku (Invalidate); TTL hanya untuk perubahan di luar server
// ini (mis. SQL manual).
const platformSettingsTTL = 3 * time.Minute

type platformService struct {
	repo repository.PlatformRepository
	now  func() time.Time

	mu       sync.Mutex
	cached   *entity.PlatformSettings
	cachedAt time.Time
}

func NewPlatformService(repo repository.PlatformRepository) PlatformService {
	return &platformService{repo: repo, now: time.Now}
}

func (s *platformService) Settings(ctx context.Context) (entity.PlatformSettings, error) {
	s.mu.Lock()
	if s.cached != nil && s.now().Sub(s.cachedAt) < platformSettingsTTL {
		v := *s.cached
		s.mu.Unlock()
		return v, nil
	}
	s.mu.Unlock()
	v, err := s.repo.GetSettings(ctx)
	if err != nil {
		return entity.PlatformSettings{}, err
	}
	s.mu.Lock()
	s.cached, s.cachedAt = &v, s.now()
	s.mu.Unlock()
	return v, nil
}

func (s *platformService) Invalidate() {
	s.mu.Lock()
	s.cached = nil
	s.mu.Unlock()
}

func (s *platformService) EnforceExpiry(ctx context.Context) bool {
	if TrialEnforced() {
		return true
	}
	v, err := s.Settings(ctx)
	if err != nil {
		// Gagal baca: jangan memblokir rental (bawaan = tidak diblokir).
		log.Printf("⚠️ Pengaturan platform tidak terbaca: %v", err)
		return false
	}
	return v.EnforceExpiry
}

// defaultTrialDays: env TRIAL_DAYS, atau 14.
func defaultTrialDays() int { return envInt("TRIAL_DAYS", 14) }

func effectiveTrialDays(v entity.PlatformSettings) int {
	if v.TrialDays != nil && *v.TrialDays > 0 {
		return *v.TrialDays
	}
	return defaultTrialDays()
}

func (s *platformService) TrialDays(ctx context.Context) int {
	v, err := s.Settings(ctx)
	if err != nil {
		log.Printf("⚠️ Pengaturan platform tidak terbaca: %v", err)
		return defaultTrialDays()
	}
	return effectiveTrialDays(v)
}

func platformSettingsResponse(v entity.PlatformSettings) response.PlatformSettingsResponse {
	return response.PlatformSettingsResponse{
		TrialDays: effectiveTrialDays(v), ContactWhatsapp: v.ContactWhatsapp, ContactEmail: v.ContactEmail,
		PricingNote: v.PricingNote, ShowPricing: v.ShowPricing, EnforceExpiry: v.EnforceExpiry,
		EnforceEnvOverride: TrialEnforced(), UpdatedAt: v.UpdatedAt, UpdatedBy: v.UpdatedBy,
	}
}

func (s *platformService) SettingsResponse(ctx context.Context) (response.PlatformSettingsResponse, error) {
	v, err := s.Settings(ctx)
	if err != nil {
		return response.PlatformSettingsResponse{}, err
	}
	return platformSettingsResponse(v), nil
}

func (s *platformService) PublicConfig(ctx context.Context) (response.PublicConfigResponse, error) {
	v, err := s.Settings(ctx)
	if err != nil {
		return response.PublicConfigResponse{}, err
	}
	out := response.PublicConfigResponse{
		ContactWhatsapp: v.ContactWhatsapp, ContactEmail: v.ContactEmail, ShowPricing: v.ShowPricing,
		TrialDays: effectiveTrialDays(v),
	}
	if wa := whatsappNumber(v.ContactWhatsapp); wa != "" {
		out.WhatsappUrl = "https://wa.me/" + wa
	}
	if v.ShowPricing {
		out.PricingNote = v.PricingNote
	}
	return out, nil
}

func (s *platformService) LiveAnnouncements(ctx context.Context) ([]response.AnnouncementResponse, error) {
	items, err := s.repo.ListLiveAnnouncements(ctx, s.now())
	if err != nil {
		return nil, err
	}
	out := make([]response.AnnouncementResponse, 0, len(items))
	for _, a := range items {
		out = append(out, mapper.Announcement(a))
	}
	return out, nil
}

// whatsappNumber: nomor WhatsApp Indonesia (08…, 62…, +62…; spasi, titik,
// tanda hubung, kurung boleh) → 62… untuk wa.me. "" bila tidak valid.
func whatsappNumber(raw string) string {
	var b strings.Builder
	for i, r := range strings.TrimSpace(raw) {
		switch {
		case r >= '0' && r <= '9':
			b.WriteRune(r)
		case r == '+' && i == 0, strings.ContainsRune(" -.()", r):
		default:
			return ""
		}
	}
	digits := b.String()
	switch {
	case strings.HasPrefix(digits, "08"):
		digits = "62" + digits[1:]
	case strings.HasPrefix(digits, "62"):
	default:
		return ""
	}
	if len(digits) < 10 || len(digits) > 15 {
		return ""
	}
	return digits
}
