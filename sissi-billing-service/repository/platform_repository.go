package repository

import (
	"context"
	"time"

	"sissi-billing/entity"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

// PlatformRepository: data milik platform Sissi sendiri, bukan milik rental
// mana pun — pengaturan platform (satu baris) dan pengumuman untuk semua
// rental. Tidak menyentuh tabel data rental, jadi tidak memakai tenant di
// ctx. Perubahan hanya dilakukan lewat AdminService (rute /admin/*).
type PlatformRepository interface {
	GetSettings(ctx context.Context) (entity.PlatformSettings, error)
	SaveSettings(ctx context.Context, s entity.PlatformSettings) (entity.PlatformSettings, error)

	// ListAnnouncements: semua pengumuman (untuk admin), terbaru dulu.
	ListAnnouncements(ctx context.Context) ([]entity.Announcement, error)
	// ListLiveAnnouncements: pengumuman aktif yang sedang tayang pada `now`.
	ListLiveAnnouncements(ctx context.Context, now time.Time) ([]entity.Announcement, error)
	FindAnnouncement(ctx context.Context, id uuid.UUID) (entity.Announcement, error)
	CreateAnnouncement(ctx context.Context, a entity.Announcement) (entity.Announcement, error)
	UpdateAnnouncement(ctx context.Context, a entity.Announcement) (entity.Announcement, error)
	DeleteAnnouncement(ctx context.Context, id uuid.UUID) (entity.Announcement, error)
}

type platformConnection struct{ db *pgxpool.Pool }

func NewPlatformRepository(db *pgxpool.Pool) PlatformRepository { return &platformConnection{db: db} }

const platformSettingsColumns = `trial_days, contact_whatsapp, contact_email, pricing_note, show_pricing, enforce_expiry, updated_at, updated_by`

func scanPlatformSettings(row pgx.Row) (s entity.PlatformSettings, err error) {
	err = row.Scan(&s.TrialDays, &s.ContactWhatsapp, &s.ContactEmail, &s.PricingNote, &s.ShowPricing, &s.EnforceExpiry,
		&s.UpdatedAt, &s.UpdatedBy)
	return
}

func (c *platformConnection) GetSettings(ctx context.Context) (entity.PlatformSettings, error) {
	s, err := scanPlatformSettings(conn(ctx, c.db).QueryRow(ctx, `SELECT `+platformSettingsColumns+` FROM platform_settings WHERE id`))
	if IsNoRows(err) {
		// Baris dibuat migrasi 000010; bila hilang (mis. tabel dikosongkan)
		// pakai nilai bawaan.
		return entity.PlatformSettings{}, nil
	}
	return s, err
}

func (c *platformConnection) SaveSettings(ctx context.Context, s entity.PlatformSettings) (entity.PlatformSettings, error) {
	return scanPlatformSettings(conn(ctx, c.db).QueryRow(ctx, `INSERT INTO platform_settings
		(id, trial_days, contact_whatsapp, contact_email, pricing_note, show_pricing, enforce_expiry, updated_at, updated_by)
		VALUES (TRUE, $1, $2, $3, $4, $5, $6, NOW(), $7)
		ON CONFLICT (id) DO UPDATE SET trial_days = EXCLUDED.trial_days, contact_whatsapp = EXCLUDED.contact_whatsapp,
			contact_email = EXCLUDED.contact_email, pricing_note = EXCLUDED.pricing_note, show_pricing = EXCLUDED.show_pricing,
			enforce_expiry = EXCLUDED.enforce_expiry, updated_at = NOW(), updated_by = EXCLUDED.updated_by
		RETURNING `+platformSettingsColumns,
		s.TrialDays, s.ContactWhatsapp, s.ContactEmail, s.PricingNote, s.ShowPricing, s.EnforceExpiry, s.UpdatedBy))
}

const announcementColumns = `id, title, body, level, starts_at, ends_at, is_active, created_by, created_at, updated_at`

func scanAnnouncement(row pgx.Row) (a entity.Announcement, err error) {
	err = row.Scan(&a.Id, &a.Title, &a.Body, &a.Level, &a.StartsAt, &a.EndsAt, &a.IsActive, &a.CreatedBy, &a.CreatedAt, &a.UpdatedAt)
	return
}

func collectAnnouncements(rows pgx.Rows, err error) ([]entity.Announcement, error) {
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []entity.Announcement{}
	for rows.Next() {
		a, err := scanAnnouncement(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, a)
	}
	return out, rows.Err()
}

func (c *platformConnection) ListAnnouncements(ctx context.Context) ([]entity.Announcement, error) {
	return collectAnnouncements(conn(ctx, c.db).Query(ctx, `SELECT `+announcementColumns+` FROM platform_announcements
		ORDER BY starts_at DESC, created_at DESC LIMIT 200`))
}

func (c *platformConnection) ListLiveAnnouncements(ctx context.Context, now time.Time) ([]entity.Announcement, error) {
	return collectAnnouncements(conn(ctx, c.db).Query(ctx, `SELECT `+announcementColumns+` FROM platform_announcements
		WHERE is_active AND starts_at <= $1 AND (ends_at IS NULL OR ends_at > $1)
		ORDER BY starts_at DESC, created_at DESC LIMIT 20`, now))
}

func (c *platformConnection) FindAnnouncement(ctx context.Context, id uuid.UUID) (entity.Announcement, error) {
	return scanAnnouncement(conn(ctx, c.db).QueryRow(ctx, `SELECT `+announcementColumns+` FROM platform_announcements WHERE id = $1`, id))
}

func (c *platformConnection) CreateAnnouncement(ctx context.Context, a entity.Announcement) (entity.Announcement, error) {
	return scanAnnouncement(conn(ctx, c.db).QueryRow(ctx, `INSERT INTO platform_announcements
		(title, body, level, starts_at, ends_at, is_active, created_by) VALUES ($1, $2, $3, $4, $5, $6, $7)
		RETURNING `+announcementColumns, a.Title, a.Body, a.Level, a.StartsAt, a.EndsAt, a.IsActive, a.CreatedBy))
}

func (c *platformConnection) UpdateAnnouncement(ctx context.Context, a entity.Announcement) (entity.Announcement, error) {
	return scanAnnouncement(conn(ctx, c.db).QueryRow(ctx, `UPDATE platform_announcements SET title = $1, body = $2, level = $3,
		starts_at = $4, ends_at = $5, is_active = $6, updated_at = NOW() WHERE id = $7 RETURNING `+announcementColumns,
		a.Title, a.Body, a.Level, a.StartsAt, a.EndsAt, a.IsActive, a.Id))
}

func (c *platformConnection) DeleteAnnouncement(ctx context.Context, id uuid.UUID) (entity.Announcement, error) {
	return scanAnnouncement(conn(ctx, c.db).QueryRow(ctx, `DELETE FROM platform_announcements WHERE id = $1 RETURNING `+announcementColumns, id))
}
