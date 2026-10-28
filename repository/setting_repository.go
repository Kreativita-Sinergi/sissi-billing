package repository

import (
	"context"

	"sissi-billing/entity"

	"github.com/jackc/pgx/v5/pgxpool"
)

type SettingRepository interface {
	Get(context.Context) (entity.Setting, error)
	Save(context.Context, entity.Setting) (entity.Setting, error)
}

type settingConnection struct{ db *pgxpool.Pool }

func NewSettingRepository(db *pgxpool.Pool) SettingRepository { return &settingConnection{db: db} }

const settingColumns = `business_name, address, phone, warn_before_minutes, tax_percent::float8, receipt_footer, idle_message, booking_hold_minutes, updated_at`

func (c *settingConnection) Get(ctx context.Context) (s entity.Setting, err error) {
	db := conn(ctx, c.db)
	if _, err = db.Exec(ctx, `INSERT INTO settings (id) VALUES (1) ON CONFLICT DO NOTHING`); err != nil {
		return
	}
	err = db.QueryRow(ctx, `SELECT `+settingColumns+` FROM settings WHERE id=1`).Scan(
		&s.BusinessName, &s.Address, &s.Phone, &s.WarnBeforeMinutes, &s.TaxPercent, &s.ReceiptFooter, &s.IdleMessage, &s.BookingHoldMinutes, &s.UpdatedAt)
	return
}

func (c *settingConnection) Save(ctx context.Context, in entity.Setting) (s entity.Setting, err error) {
	err = conn(ctx, c.db).QueryRow(ctx, `INSERT INTO settings (id, business_name, address, phone, warn_before_minutes, tax_percent, receipt_footer, idle_message, booking_hold_minutes)
		VALUES (1,$1,$2,$3,$4,$5,$6,$7,$8)
		ON CONFLICT (id) DO UPDATE SET business_name=EXCLUDED.business_name, address=EXCLUDED.address, phone=EXCLUDED.phone,
			warn_before_minutes=EXCLUDED.warn_before_minutes, tax_percent=EXCLUDED.tax_percent,
			receipt_footer=EXCLUDED.receipt_footer, idle_message=EXCLUDED.idle_message,
			booking_hold_minutes=EXCLUDED.booking_hold_minutes, updated_at=NOW()
		RETURNING `+settingColumns,
		in.BusinessName, in.Address, in.Phone, in.WarnBeforeMinutes, in.TaxPercent, in.ReceiptFooter, in.IdleMessage, in.BookingHoldMinutes).Scan(
		&s.BusinessName, &s.Address, &s.Phone, &s.WarnBeforeMinutes, &s.TaxPercent, &s.ReceiptFooter, &s.IdleMessage, &s.BookingHoldMinutes, &s.UpdatedAt)
	return
}
