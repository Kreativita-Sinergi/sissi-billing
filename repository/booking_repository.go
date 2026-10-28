package repository

import (
	"context"
	"time"

	"sissi-billing/entity"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

const bookingSelect = `SELECT b.id, b.station_id, COALESCE(s.name,''), b.member_id, b.customer_name, b.phone, b.start_at,
	b.duration_minutes, b.package_id, COALESCE(p.name,''), b.status, b.session_id, b.note, b.created_by, b.created_at, b.updated_at
	FROM bookings b LEFT JOIN stations s ON s.id = b.station_id LEFT JOIN packages p ON p.id = b.package_id`

type BookingRepository interface {
	Create(context.Context, entity.Booking) (uuid.UUID, error)
	Update(context.Context, entity.Booking) error
	SetStatus(ctx context.Context, id uuid.UUID, status string, sessionID *uuid.UUID) error
	FindById(context.Context, uuid.UUID) (entity.Booking, error)
	Find(ctx context.Context, from, to time.Time) ([]entity.Booking, error)
	// HasOverlap: ada booking aktif lain di stasiun yang sama pada rentang itu.
	HasOverlap(ctx context.Context, stationID uuid.UUID, start, end time.Time, exclude uuid.UUID) (bool, error)
	// NextByStation: booking aktif berikutnya per stasiun sampai [until].
	NextByStation(ctx context.Context, now, until time.Time) (map[uuid.UUID]entity.Booking, error)
	// ExpireNoShows menandai booking yang lewat masa tunggu sebagai no_show.
	ExpireNoShows(ctx context.Context, before time.Time) ([]entity.Booking, error)
	LockStation(ctx context.Context, stationID uuid.UUID) error
}

type bookingConnection struct{ db *pgxpool.Pool }

func NewBookingRepository(db *pgxpool.Pool) BookingRepository { return &bookingConnection{db: db} }

func scanBooking(row pgx.Row) (b entity.Booking, err error) {
	err = row.Scan(&b.Id, &b.StationId, &b.StationName, &b.MemberId, &b.CustomerName, &b.Phone, &b.StartAt, &b.DurationMinutes,
		&b.PackageId, &b.PackageName, &b.Status, &b.SessionId, &b.Note, &b.CreatedBy, &b.CreatedAt, &b.UpdatedAt)
	return
}

func collectBookings(rows pgx.Rows, err error) ([]entity.Booking, error) {
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []entity.Booking{}
	for rows.Next() {
		b, err := scanBooking(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, b)
	}
	return out, rows.Err()
}

func (c *bookingConnection) Create(ctx context.Context, b entity.Booking) (id uuid.UUID, err error) {
	err = conn(ctx, c.db).QueryRow(ctx, `INSERT INTO bookings (station_id, member_id, customer_name, phone, start_at,
		duration_minutes, package_id, note, created_by) VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9) RETURNING id`,
		b.StationId, b.MemberId, b.CustomerName, b.Phone, b.StartAt, b.DurationMinutes, b.PackageId, b.Note, b.CreatedBy).Scan(&id)
	return
}

func (c *bookingConnection) Update(ctx context.Context, b entity.Booking) error {
	_, err := conn(ctx, c.db).Exec(ctx, `UPDATE bookings SET station_id=$1, member_id=$2, customer_name=$3, phone=$4,
		start_at=$5, duration_minutes=$6, package_id=$7, note=$8, updated_at=NOW() WHERE id=$9`,
		b.StationId, b.MemberId, b.CustomerName, b.Phone, b.StartAt, b.DurationMinutes, b.PackageId, b.Note, b.Id)
	return err
}

func (c *bookingConnection) SetStatus(ctx context.Context, id uuid.UUID, status string, sessionID *uuid.UUID) error {
	_, err := conn(ctx, c.db).Exec(ctx, `UPDATE bookings SET status=$1, session_id=COALESCE($2, session_id), updated_at=NOW()
		WHERE id=$3`, status, sessionID, id)
	return err
}

func (c *bookingConnection) FindById(ctx context.Context, id uuid.UUID) (entity.Booking, error) {
	return scanBooking(conn(ctx, c.db).QueryRow(ctx, bookingSelect+` WHERE b.id=$1`, id))
}

func (c *bookingConnection) Find(ctx context.Context, from, to time.Time) ([]entity.Booking, error) {
	return collectBookings(conn(ctx, c.db).Query(ctx, bookingSelect+` WHERE b.start_at >= $1 AND b.start_at < $2
		ORDER BY b.start_at`, from, to))
}

func (c *bookingConnection) HasOverlap(ctx context.Context, stationID uuid.UUID, start, end time.Time, exclude uuid.UUID) (bool, error) {
	var n int
	err := conn(ctx, c.db).QueryRow(ctx, `SELECT COUNT(*) FROM bookings WHERE station_id=$1 AND status='booked' AND id<>$4
		AND start_at < $3 AND start_at + make_interval(mins => duration_minutes) > $2`, stationID, start, end, exclude).Scan(&n)
	return n > 0, err
}

func (c *bookingConnection) NextByStation(ctx context.Context, now, until time.Time) (map[uuid.UUID]entity.Booking, error) {
	items, err := collectBookings(conn(ctx, c.db).Query(ctx, bookingSelect+` WHERE b.status='booked'
		AND b.start_at + make_interval(mins => b.duration_minutes) > $1 AND b.start_at < $2 ORDER BY b.start_at`, now, until))
	if err != nil {
		return nil, err
	}
	out := map[uuid.UUID]entity.Booking{}
	for _, b := range items {
		if _, ok := out[b.StationId]; !ok {
			out[b.StationId] = b
		}
	}
	return out, nil
}

func (c *bookingConnection) ExpireNoShows(ctx context.Context, before time.Time) ([]entity.Booking, error) {
	rows, err := conn(ctx, c.db).Query(ctx, `UPDATE bookings SET status='no_show', updated_at=NOW()
		WHERE status='booked' AND start_at < $1 RETURNING id`, before)
	if err != nil {
		return nil, err
	}
	var ids []uuid.UUID
	for rows.Next() {
		var id uuid.UUID
		if err := rows.Scan(&id); err != nil {
			rows.Close()
			return nil, err
		}
		ids = append(ids, id)
	}
	rows.Close()
	out := []entity.Booking{}
	for _, id := range ids {
		if b, err := c.FindById(ctx, id); err == nil {
			out = append(out, b)
		}
	}
	return out, nil
}

func (c *bookingConnection) LockStation(ctx context.Context, stationID uuid.UUID) error {
	_, err := conn(ctx, c.db).Exec(ctx, `SELECT id FROM stations WHERE id=$1 FOR UPDATE`, stationID)
	return err
}
