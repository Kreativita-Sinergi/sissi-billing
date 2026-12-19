package repository

import (
	"context"
	"time"

	"sissi-billing/entity"

	"github.com/jackc/pgx/v5/pgxpool"
)

// SettingRepository: satu baris pengaturan per tenant (tenant dari ctx).
type SettingRepository interface {
	Get(context.Context) (entity.Setting, error)
	Save(context.Context, entity.Setting) (entity.Setting, error)
	// Init membuat baris pengaturan tenant baru (saat pendaftaran).
	Init(ctx context.Context, businessName, phone string) error
	// Gambar QRIS disimpan terpisah dari Get/Save supaya pengaturan biasa
	// tidak ikut membawa gambar ratusan KB.
	GetQris(context.Context) (image string, updatedAt *time.Time, err error)
	SaveQris(ctx context.Context, image string) error
	// Background layar TV. Gambar upload ada di tabel tv_backgrounds (tidak
	// ikut sync cloud); image nil = hapus.
	SaveTvBackground(ctx context.Context, background string, dim int) error
	GetTvImage(context.Context) (image []byte, mime string, updatedAt *time.Time, err error)
	SaveTvImage(ctx context.Context, image []byte, mime string) error
}

type settingConnection struct{ db *pgxpool.Pool }

func NewSettingRepository(db *pgxpool.Pool) SettingRepository { return &settingConnection{db: db} }

const settingColumns = `business_name, address, phone, warn_before_minutes, tax_percent::float8, receipt_footer, idle_message, booking_hold_minutes, pc_offline_grace_minutes, loyalty_enabled, loyalty_earn_per_rp, loyalty_point_value_rp, enable_console, enable_pc, qris_image <> '', qris_updated_at, tv_background, tv_background_dim,
	(SELECT b.updated_at FROM tv_backgrounds b WHERE b.tenant_id = settings.tenant_id), updated_at, prepay_packages`

func (c *settingConnection) Get(ctx context.Context) (s entity.Setting, err error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return
	}
	db := conn(ctx, c.db)
	scan := func() error {
		return db.QueryRow(ctx, `SELECT `+settingColumns+` FROM settings WHERE tenant_id=$1`, tid).Scan(
			&s.BusinessName, &s.Address, &s.Phone, &s.WarnBeforeMinutes, &s.TaxPercent, &s.ReceiptFooter, &s.IdleMessage,
			&s.BookingHoldMinutes, &s.PcOfflineGraceMinutes, &s.LoyaltyEnabled, &s.LoyaltyEarnPerRp, &s.LoyaltyPointValueRp,
			&s.EnableConsole, &s.EnablePc, &s.HasQris, &s.QrisUpdatedAt, &s.TvBackground, &s.TvBackgroundDim,
			&s.TvImageUpdatedAt, &s.UpdatedAt, &s.PrepayPackages)
	}
	if err = scan(); !IsNoRows(err) {
		return
	}
	// Belum ada baris (data lama): buat dengan nilai bawaan, nama dari tenant.
	if _, err = db.Exec(ctx, `INSERT INTO settings (tenant_id, business_name)
		SELECT id, name FROM tenants WHERE id=$1 ON CONFLICT (tenant_id) DO NOTHING`, tid); err != nil {
		return
	}
	err = scan()
	return
}

func (c *settingConnection) Init(ctx context.Context, businessName, phone string) error {
	tid, err := tenantID(ctx)
	if err != nil {
		return err
	}
	_, err = conn(ctx, c.db).Exec(ctx, `INSERT INTO settings (tenant_id, business_name, phone) VALUES ($1,$2,$3)
		ON CONFLICT (tenant_id) DO NOTHING`, tid, businessName, phone)
	return err
}

// Save juga menyamakan nama tenant dengan nama rental (dalam satu statement).
func (c *settingConnection) Save(ctx context.Context, in entity.Setting) (s entity.Setting, err error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return
	}
	err = conn(ctx, c.db).QueryRow(ctx, `WITH renamed AS (
			UPDATE tenants SET name=$1, updated_at=NOW() WHERE id=$9 AND name <> $1
		)
		INSERT INTO settings (tenant_id, business_name, address, phone, warn_before_minutes, tax_percent, receipt_footer, idle_message, booking_hold_minutes, pc_offline_grace_minutes, loyalty_enabled, loyalty_earn_per_rp, loyalty_point_value_rp, enable_console, enable_pc, prepay_packages)
		VALUES ($9,$1,$2,$3,$4,$5,$6,$7,$8,$10,$11,$12,$13,$14,$15,$16)
		ON CONFLICT (tenant_id) DO UPDATE SET business_name=EXCLUDED.business_name, address=EXCLUDED.address, phone=EXCLUDED.phone,
			warn_before_minutes=EXCLUDED.warn_before_minutes, tax_percent=EXCLUDED.tax_percent,
			receipt_footer=EXCLUDED.receipt_footer, idle_message=EXCLUDED.idle_message,
			booking_hold_minutes=EXCLUDED.booking_hold_minutes, pc_offline_grace_minutes=EXCLUDED.pc_offline_grace_minutes,
			loyalty_enabled=EXCLUDED.loyalty_enabled, loyalty_earn_per_rp=EXCLUDED.loyalty_earn_per_rp,
			loyalty_point_value_rp=EXCLUDED.loyalty_point_value_rp,
			enable_console=EXCLUDED.enable_console, enable_pc=EXCLUDED.enable_pc,
			prepay_packages=EXCLUDED.prepay_packages, updated_at=NOW()
		RETURNING `+settingColumns,
		in.BusinessName, in.Address, in.Phone, in.WarnBeforeMinutes, in.TaxPercent, in.ReceiptFooter, in.IdleMessage, in.BookingHoldMinutes, tid,
		in.PcOfflineGraceMinutes, in.LoyaltyEnabled, in.LoyaltyEarnPerRp, in.LoyaltyPointValueRp, in.EnableConsole, in.EnablePc, in.PrepayPackages).Scan(
		&s.BusinessName, &s.Address, &s.Phone, &s.WarnBeforeMinutes, &s.TaxPercent, &s.ReceiptFooter, &s.IdleMessage,
		&s.BookingHoldMinutes, &s.PcOfflineGraceMinutes, &s.LoyaltyEnabled, &s.LoyaltyEarnPerRp, &s.LoyaltyPointValueRp,
		&s.EnableConsole, &s.EnablePc, &s.HasQris, &s.QrisUpdatedAt, &s.TvBackground, &s.TvBackgroundDim,
		&s.TvImageUpdatedAt, &s.UpdatedAt, &s.PrepayPackages)
	return
}

func (c *settingConnection) GetQris(ctx context.Context) (image string, updatedAt *time.Time, err error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return
	}
	err = conn(ctx, c.db).QueryRow(ctx, `SELECT qris_image, qris_updated_at FROM settings WHERE tenant_id=$1`, tid).Scan(&image, &updatedAt)
	if IsNoRows(err) {
		return "", nil, nil
	}
	return
}

func (c *settingConnection) SaveQris(ctx context.Context, image string) error {
	if _, err := c.Get(ctx); err != nil { // memastikan barisnya ada
		return err
	}
	tid, _ := tenantID(ctx)
	_, err := conn(ctx, c.db).Exec(ctx, `UPDATE settings SET qris_image=$1,
		qris_updated_at=CASE WHEN $1='' THEN NULL ELSE NOW() END WHERE tenant_id=$2`, image, tid)
	return err
}

func (c *settingConnection) SaveTvBackground(ctx context.Context, background string, dim int) error {
	if _, err := c.Get(ctx); err != nil { // memastikan barisnya ada
		return err
	}
	tid, _ := tenantID(ctx)
	_, err := conn(ctx, c.db).Exec(ctx, `UPDATE settings SET tv_background=$1, tv_background_dim=$2, updated_at=NOW()
		WHERE tenant_id=$3`, background, dim, tid)
	return err
}

func (c *settingConnection) GetTvImage(ctx context.Context) (image []byte, mime string, updatedAt *time.Time, err error) {
	tid, err := tenantID(ctx)
	if err != nil {
		return
	}
	err = conn(ctx, c.db).QueryRow(ctx, `SELECT image, mime, updated_at FROM tv_backgrounds WHERE tenant_id=$1`, tid).
		Scan(&image, &mime, &updatedAt)
	if IsNoRows(err) {
		return nil, "", nil, nil
	}
	return
}

func (c *settingConnection) SaveTvImage(ctx context.Context, image []byte, mime string) error {
	tid, err := tenantID(ctx)
	if err != nil {
		return err
	}
	db := conn(ctx, c.db)
	if image == nil {
		_, err = db.Exec(ctx, `DELETE FROM tv_backgrounds WHERE tenant_id=$1`, tid)
		return err
	}
	_, err = db.Exec(ctx, `INSERT INTO tv_backgrounds (tenant_id, image, mime) VALUES ($1,$2,$3)
		ON CONFLICT (tenant_id) DO UPDATE SET image=EXCLUDED.image, mime=EXCLUDED.mime, updated_at=NOW()`, tid, image, mime)
	return err
}
