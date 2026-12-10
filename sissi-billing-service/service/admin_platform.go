package service

import (
	"context"
	"log"
	"regexp"
	"strings"
	"unicode/utf8"

	"sissi-billing/data/request"
	"sissi-billing/data/response"
	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/helper/mapper"
	"sissi-billing/repository"

	"github.com/google/uuid"
)

// Pengumuman, pengaturan platform, dan tim Admin Sissi.

const (
	maxAnnouncementTitle = 120
	maxAnnouncementBody  = 1000
	maxPricingNote       = 1000
	// AdminTempPasswordLength: password sementara akun Admin Sissi baru / reset.
	AdminTempPasswordLength = 12
)

var errAnnouncementNotFound = helper.NewNotFound("Pengumuman tidak ditemukan")

// ── Pengumuman ───────────────────────────────────────────────────────────

func (s *adminService) ListAnnouncements(ctx context.Context) ([]response.AdminAnnouncementResponse, error) {
	items, err := s.content.ListAnnouncements(ctx)
	if err != nil {
		return nil, err
	}
	now := s.now()
	out := make([]response.AdminAnnouncementResponse, 0, len(items))
	for _, a := range items {
		out = append(out, mapper.AdminAnnouncement(a, now))
	}
	return out, nil
}

// announcementFrom memvalidasi isian; base = pengumuman lama (ubah) atau kosong.
func (s *adminService) announcementFrom(base entity.Announcement, in request.AnnouncementRequest) (entity.Announcement, error) {
	a := base
	a.Title = strings.TrimSpace(in.Title)
	a.Body = strings.TrimSpace(in.Body)
	a.Level = strings.ToLower(strings.TrimSpace(in.Level))
	if a.Level == "" {
		a.Level = entity.AnnouncementInfo
	}
	switch {
	case a.Title == "" || utf8.RuneCountInString(a.Title) > maxAnnouncementTitle:
		return a, helper.NewBadRequest("Judul pengumuman wajib diisi (maksimal 120 karakter)")
	case utf8.RuneCountInString(a.Body) > maxAnnouncementBody:
		return a, helper.NewBadRequest("Isi pengumuman maksimal 1000 karakter")
	case a.Level != entity.AnnouncementInfo && a.Level != entity.AnnouncementWarning && a.Level != entity.AnnouncementDanger:
		return a, helper.NewBadRequest("Jenis pengumuman harus info, warning, atau danger")
	}
	switch {
	case in.StartsAt != nil && !in.StartsAt.IsZero():
		a.StartsAt = *in.StartsAt
	case a.StartsAt.IsZero():
		a.StartsAt = s.now()
	}
	a.EndsAt = nil
	if in.EndsAt != nil && !in.EndsAt.IsZero() {
		if !in.EndsAt.After(a.StartsAt) {
			return a, helper.NewBadRequest("Waktu selesai harus setelah waktu mulai")
		}
		end := *in.EndsAt
		a.EndsAt = &end
	}
	if in.IsActive != nil {
		a.IsActive = *in.IsActive
	} else if base.Id == uuid.Nil {
		a.IsActive = true
	}
	return a, nil
}

func announcementDetail(a entity.Announcement) map[string]any {
	return map[string]any{
		"announcement_id": a.Id, "title": a.Title, "level": a.Level, "starts_at": a.StartsAt, "ends_at": a.EndsAt, "is_active": a.IsActive,
	}
}

func (s *adminService) CreateAnnouncement(ctx context.Context, actor helper.Actor, in request.AnnouncementRequest) (response.AdminAnnouncementResponse, error) {
	a, err := s.announcementFrom(entity.Announcement{}, in)
	if err != nil {
		return response.AdminAnnouncementResponse{}, err
	}
	a.CreatedBy = actor.Name
	err = s.tx.Do(ctx, func(ctx context.Context) error {
		if a, err = s.content.CreateAnnouncement(ctx, a); err != nil {
			return err
		}
		return s.audit(ctx, actor, AuditAnnouncementCreate, nil, a.Title, announcementDetail(a))
	})
	if err != nil {
		return response.AdminAnnouncementResponse{}, err
	}
	return mapper.AdminAnnouncement(a, s.now()), nil
}

func (s *adminService) UpdateAnnouncement(ctx context.Context, actor helper.Actor, id uuid.UUID, in request.AnnouncementRequest) (response.AdminAnnouncementResponse, error) {
	var a entity.Announcement
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		cur, err := s.content.FindAnnouncement(ctx, id)
		if repository.IsNoRows(err) {
			return errAnnouncementNotFound
		}
		if err != nil {
			return err
		}
		if a, err = s.announcementFrom(cur, in); err != nil {
			return err
		}
		if a, err = s.content.UpdateAnnouncement(ctx, a); err != nil {
			return notFoundAs(err, errAnnouncementNotFound.Message)
		}
		detail := announcementDetail(a)
		if cur.Title != a.Title {
			detail["title_from"] = cur.Title
		}
		if cur.IsActive != a.IsActive {
			detail["is_active_from"] = cur.IsActive
		}
		return s.audit(ctx, actor, AuditAnnouncementUpdate, nil, a.Title, detail)
	})
	if err != nil {
		return response.AdminAnnouncementResponse{}, err
	}
	return mapper.AdminAnnouncement(a, s.now()), nil
}

func (s *adminService) DeleteAnnouncement(ctx context.Context, actor helper.Actor, id uuid.UUID) error {
	return s.tx.Do(ctx, func(ctx context.Context) error {
		a, err := s.content.DeleteAnnouncement(ctx, id)
		if repository.IsNoRows(err) {
			return errAnnouncementNotFound
		}
		if err != nil {
			return err
		}
		return s.audit(ctx, actor, AuditAnnouncementDelete, nil, a.Title, announcementDetail(a))
	})
}

// ── Pengaturan platform ─────────────────────────────────────────────────

func (s *adminService) GetSettings(ctx context.Context) (response.PlatformSettingsResponse, error) {
	// Selalu baca langsung (bukan cache) supaya halaman admin akurat.
	v, err := s.content.GetSettings(ctx)
	if err != nil {
		return response.PlatformSettingsResponse{}, err
	}
	return platformSettingsResponse(v), nil
}

func (s *adminService) SaveSettings(ctx context.Context, actor helper.Actor, in request.PlatformSettingsRequest) (response.PlatformSettingsResponse, error) {
	var saved entity.PlatformSettings
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		cur, err := s.content.GetSettings(ctx)
		if err != nil {
			return err
		}
		next := cur
		if in.TrialDays != nil {
			if *in.TrialDays < 1 || *in.TrialDays > maxTrialExtensionDays {
				return helper.NewBadRequest("Lama trial harus 1–365 hari")
			}
			days := *in.TrialDays
			next.TrialDays = &days
		}
		if in.ContactWhatsapp != nil {
			wa := strings.TrimSpace(*in.ContactWhatsapp)
			if wa != "" && whatsappNumber(wa) == "" {
				return helper.NewBadRequest("Nomor WhatsApp harus diawali 08 atau 62 (9–15 angka)")
			}
			next.ContactWhatsapp = wa
		}
		if in.ContactEmail != nil {
			email := strings.TrimSpace(*in.ContactEmail)
			if email != "" && !validEmail(strings.ToLower(email)) {
				return helper.NewBadRequest("Email kontak tidak valid")
			}
			next.ContactEmail = email
		}
		if in.PricingNote != nil {
			note := strings.TrimSpace(*in.PricingNote)
			if utf8.RuneCountInString(note) > maxPricingNote {
				return helper.NewBadRequest("Catatan harga maksimal 1000 karakter")
			}
			next.PricingNote = note
		}
		if in.ShowPricing != nil {
			next.ShowPricing = *in.ShowPricing
		}
		if in.EnforceExpiry != nil {
			next.EnforceExpiry = *in.EnforceExpiry
		}
		next.UpdatedBy = actor.Name
		if saved, err = s.content.SaveSettings(ctx, next); err != nil {
			return err
		}
		changes := settingsChanges(cur, saved)
		if len(changes) == 0 {
			return nil
		}
		return s.audit(ctx, actor, AuditSettingsUpdate, nil, "Pengaturan platform", changes)
	})
	if err != nil {
		return response.PlatformSettingsResponse{}, err
	}
	// Setelah commit: cache lama dibuang, pemblokiran & /public/config langsung berubah.
	s.platform.Invalidate()
	return platformSettingsResponse(saved), nil
}

// settingsChanges: kolom yang berubah {kolom: {from, to}}.
func settingsChanges(a, b entity.PlatformSettings) map[string]any {
	out := map[string]any{}
	add := func(key string, from, to any, changed bool) {
		if changed {
			out[key] = map[string]any{"from": from, "to": to}
		}
	}
	add("trial_days", effectiveTrialDays(a), effectiveTrialDays(b),
		(a.TrialDays == nil) != (b.TrialDays == nil) || (a.TrialDays != nil && b.TrialDays != nil && *a.TrialDays != *b.TrialDays))
	add("contact_whatsapp", a.ContactWhatsapp, b.ContactWhatsapp, a.ContactWhatsapp != b.ContactWhatsapp)
	add("contact_email", a.ContactEmail, b.ContactEmail, a.ContactEmail != b.ContactEmail)
	add("pricing_note", excerpt(a.PricingNote), excerpt(b.PricingNote), a.PricingNote != b.PricingNote)
	add("show_pricing", a.ShowPricing, b.ShowPricing, a.ShowPricing != b.ShowPricing)
	add("enforce_expiry", a.EnforceExpiry, b.EnforceExpiry, a.EnforceExpiry != b.EnforceExpiry)
	return out
}

// ── Tim Admin Sissi ──────────────────────────────────────────────────────
// Akun tim = akun di tenant platform (lihat helper.IsPlatformAdmin). Semua
// query lewat UserRepository yang disaring tenant platform di ctx.

var adminUsernameRe = regexp.MustCompile(`^[A-Za-z0-9._@-]{3,50}$`)

var (
	errTeamMemberNotFound = helper.NewNotFound("Akun admin tidak ditemukan")
	errLastAdmin          = helper.NewBadRequest("Minimal harus ada satu Admin Sissi aktif")
)

func platformCtx(ctx context.Context) context.Context {
	return helper.WithTenant(ctx, entity.PlatformTenantID)
}

func (s *adminService) ListTeam(ctx context.Context, actor helper.Actor) ([]response.AdminTeamMemberResponse, error) {
	users, err := s.users.FindAll(platformCtx(ctx))
	if err != nil {
		return nil, err
	}
	out := make([]response.AdminTeamMemberResponse, 0, len(users))
	for _, u := range users {
		out = append(out, mapper.AdminTeamMember(u, actor.Id))
	}
	return out, nil
}

func (s *adminService) AddTeamMember(ctx context.Context, actor helper.Actor, in request.AdminTeamRequest) (response.TempPasswordResponse, error) {
	name := strings.TrimSpace(in.Name)
	username := strings.TrimSpace(in.Username)
	switch {
	case name == "" || utf8.RuneCountInString(name) > 100:
		return response.TempPasswordResponse{}, helper.NewBadRequest("Nama wajib diisi (maksimal 100 karakter)")
	case !adminUsernameRe.MatchString(username):
		return response.TempPasswordResponse{}, helper.NewBadRequest("Username 3–50 karakter: huruf, angka, . _ @ -")
	}
	password := helper.RandomPassword(AdminTempPasswordLength)
	hash, err := helper.HashPassword(password)
	if err != nil {
		return response.TempPasswordResponse{}, err
	}
	pctx := platformCtx(ctx)
	var user entity.User
	err = s.tx.Do(pctx, func(ctx context.Context) error {
		// Username unik di SEMUA tenant karena dipakai untuk login.
		if _, err := s.users.FindByUsername(ctx, username); err == nil {
			return helper.NewConflict(usernameTaken)
		} else if !repository.IsNoRows(err) {
			return err
		}
		user, err = s.users.Create(ctx, entity.User{
			Name: name, Username: username, PasswordHash: hash, Role: entity.RoleOwner, IsActive: true, MustChangePassword: true,
		})
		if repository.IsUniqueViolation(err) {
			return helper.NewConflict(usernameTaken)
		}
		if err != nil {
			return err
		}
		return s.audit(ctx, actor, AuditAdminCreate, nil, user.Username, map[string]any{"user_id": user.Id, "username": user.Username, "name": user.Name})
	})
	if err != nil {
		return response.TempPasswordResponse{}, err
	}
	log.Printf("🛡️ Admin Sissi %s menambah akun admin %s", actor.Name, user.Username)
	return response.TempPasswordResponse{User: mapper.AdminTeamMember(user, actor.Id), Password: password}, nil
}

// guardTeamChange: tidak boleh mengubah akun sendiri, dan (bila removing)
// tidak boleh menyisakan nol admin aktif. Dipanggil di dalam transaksi:
// akun aktif dikunci supaya dua admin tidak saling menonaktifkan bersamaan.
func (s *adminService) guardTeamChange(ctx context.Context, actor helper.Actor, id uuid.UUID, selfMessage string, removing bool) (entity.User, error) {
	if id == actor.Id {
		return entity.User{}, helper.NewBadRequest(selfMessage)
	}
	active, err := s.users.LockActiveIDs(ctx)
	if err != nil {
		return entity.User{}, err
	}
	user, err := s.users.FindById(ctx, id)
	if repository.IsNoRows(err) {
		return entity.User{}, errTeamMemberNotFound
	}
	if err != nil {
		return entity.User{}, err
	}
	if removing && user.IsActive && len(active) <= 1 {
		return entity.User{}, errLastAdmin
	}
	return user, nil
}

func (s *adminService) SetTeamMemberActive(ctx context.Context, actor helper.Actor, id uuid.UUID, active bool) (response.AdminTeamMemberResponse, error) {
	var user entity.User
	err := s.tx.Do(platformCtx(ctx), func(ctx context.Context) error {
		cur, err := s.guardTeamChange(ctx, actor, id, "Tidak bisa mengubah status akun sendiri", !active)
		if err != nil {
			return err
		}
		if user, err = s.users.SetActive(ctx, id, active); err != nil {
			return notFoundAs(err, errTeamMemberNotFound.Message)
		}
		if cur.IsActive == active {
			return nil
		}
		action := AuditAdminDeactivate
		if active {
			action = AuditAdminActivate
		}
		return s.audit(ctx, actor, action, nil, user.Username, map[string]any{"user_id": user.Id, "username": user.Username, "name": user.Name})
	})
	if err != nil {
		return response.AdminTeamMemberResponse{}, err
	}
	return mapper.AdminTeamMember(user, actor.Id), nil
}

func (s *adminService) ResetTeamMemberPassword(ctx context.Context, actor helper.Actor, id uuid.UUID) (response.TempPasswordResponse, error) {
	password := helper.RandomPassword(AdminTempPasswordLength)
	hash, err := helper.HashPassword(password)
	if err != nil {
		return response.TempPasswordResponse{}, err
	}
	var user entity.User
	err = s.tx.Do(platformCtx(ctx), func(ctx context.Context) error {
		if _, err := s.guardTeamChange(ctx, actor, id, "Ganti password akun sendiri lewat menu Ganti password", false); err != nil {
			return err
		}
		if user, err = s.users.SetPassword(ctx, id, hash, true); err != nil {
			return notFoundAs(err, errTeamMemberNotFound.Message)
		}
		return s.audit(ctx, actor, AuditAdminResetPassword, nil, user.Username, map[string]any{"user_id": user.Id, "username": user.Username, "name": user.Name})
	})
	if err != nil {
		return response.TempPasswordResponse{}, err
	}
	return response.TempPasswordResponse{User: mapper.AdminTeamMember(user, actor.Id), Password: password}, nil
}

func (s *adminService) DeleteTeamMember(ctx context.Context, actor helper.Actor, id uuid.UUID) error {
	return s.tx.Do(platformCtx(ctx), func(ctx context.Context) error {
		user, err := s.guardTeamChange(ctx, actor, id, "Tidak bisa menghapus akun sendiri", true)
		if err != nil {
			return err
		}
		if err := s.users.Delete(ctx, id); err != nil {
			return notFoundAs(err, errTeamMemberNotFound.Message)
		}
		return s.audit(ctx, actor, AuditAdminDelete, nil, user.Username, map[string]any{"user_id": user.Id, "username": user.Username, "name": user.Name})
	})
}
