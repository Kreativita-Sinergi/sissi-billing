package service

import (
	"context"
	"fmt"
	"log"
	"strings"
	"time"

	"sissi-billing/data/request"
	"sissi-billing/data/response"
	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/helper/mapper"
	"sissi-billing/repository"

	"github.com/google/uuid"
)

const EventBookingUpdated = "booking.updated"

// BookingService: reservasi stasiun. Satu stasiun tidak boleh punya dua
// booking aktif yang waktunya bertumpuk. Booking yang tidak datang sampai
// lewat masa tunggu (booking_hold_minutes) otomatis menjadi no_show.
type BookingService interface {
	List(ctx context.Context, from, to time.Time) ([]response.BookingResponse, error)
	Create(ctx context.Context, actor helper.Actor, in request.BookingRequest) (response.BookingResponse, error)
	Update(ctx context.Context, id uuid.UUID, in request.BookingRequest) (response.BookingResponse, error)
	Cancel(ctx context.Context, id uuid.UUID) (response.BookingResponse, error)
	MarkNoShow(ctx context.Context, id uuid.UUID) (response.BookingResponse, error)
	// CheckIn memulai sesi dari booking. Tanpa body: paket booking bila ada,
	// selain itu durasi booking sebagai paket durasi bebas.
	CheckIn(ctx context.Context, actor helper.Actor, id uuid.UUID, in *request.StartSessionRequest) (response.StationResponse, error)
	ExpireNoShows(ctx context.Context)
}

type bookingService struct {
	tx       repository.TxManager
	bookings repository.BookingRepository
	stations repository.StationRepository
	members  repository.MemberRepository
	pricing  repository.PricingRepository
	settings repository.SettingRepository
	sessions SessionService
	realtime RealtimeService
}

func NewBookingService(tx repository.TxManager, bookings repository.BookingRepository, stations repository.StationRepository,
	members repository.MemberRepository, pricing repository.PricingRepository, settings repository.SettingRepository,
	sessions SessionService, realtime RealtimeService) BookingService {
	return &bookingService{tx: tx, bookings: bookings, stations: stations, members: members, pricing: pricing, settings: settings,
		sessions: sessions, realtime: realtime}
}

func (s *bookingService) List(ctx context.Context, from, to time.Time) ([]response.BookingResponse, error) {
	items, err := s.bookings.Find(ctx, from, to)
	if err != nil {
		return nil, err
	}
	out := make([]response.BookingResponse, 0, len(items))
	for _, b := range items {
		out = append(out, mapper.Booking(b))
	}
	return out, nil
}

func (s *bookingService) validate(ctx context.Context, in request.BookingRequest, b *entity.Booking) error {
	st, err := s.stations.FindById(ctx, in.StationId)
	if err != nil {
		return helper.NewNotFound("Stasiun tidak ditemukan")
	}
	if !st.IsActive {
		return helper.NewConflict(st.Name + " sedang perawatan")
	}
	b.StationId = st.Id
	b.CustomerName = strings.TrimSpace(in.CustomerName)
	b.Phone = strings.TrimSpace(in.Phone)
	b.MemberId = nil
	if in.MemberId != nil {
		m, err := s.members.FindById(ctx, *in.MemberId)
		if err != nil {
			return helper.NewBadRequest("Member tidak ditemukan")
		}
		b.MemberId = &m.Id
		if b.CustomerName == "" {
			b.CustomerName = m.Name
		}
		if b.Phone == "" {
			b.Phone = m.Phone
		}
	}
	if b.CustomerName == "" {
		return helper.NewBadRequest("Isi nama pemesan")
	}
	b.StartAt = in.StartAt
	b.DurationMinutes = in.DurationMinutes
	b.PackageId = nil
	if in.PackageId != nil {
		pkg, err := s.pricing.FindPackage(ctx, *in.PackageId)
		if err != nil || !pkg.IsActive {
			return helper.NewBadRequest("Paket tidak ditemukan atau nonaktif")
		}
		if pkg.ConsoleType != "" && pkg.ConsoleType != st.ConsoleType {
			return helper.NewBadRequest("Paket ini untuk " + pkg.ConsoleType + ", bukan " + st.ConsoleType)
		}
		if err := checkPackageOpen(pkg, b.StartAt); err != nil {
			return err
		}
		b.PackageId = &pkg.Id
		b.DurationMinutes = pkg.DurationMinutes
	}
	b.Note = in.Note
	if b.EndAt().Before(time.Now()) {
		return helper.NewBadRequest("Waktu booking sudah lewat")
	}
	if err := s.bookings.LockStation(ctx, b.StationId); err != nil {
		return err
	}
	overlap, err := s.bookings.HasOverlap(ctx, b.StationId, b.StartAt, b.EndAt(), b.Id)
	if err != nil {
		return err
	}
	if overlap {
		return helper.NewConflict(fmt.Sprintf("%s sudah dipesan orang lain di sekitar %s", st.Name, b.StartAt.In(helper.Location).Format("15:04")))
	}
	return nil
}

func (s *bookingService) notify(ctx context.Context, b response.BookingResponse) {
	s.realtime.Admins(ctx, EventBookingUpdated, b)
	s.realtime.StationChanged(ctx, b.StationId)
}

func (s *bookingService) Create(ctx context.Context, actor helper.Actor, in request.BookingRequest) (response.BookingResponse, error) {
	var id uuid.UUID
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		b := entity.Booking{CreatedBy: actor.Name}
		if err := s.validate(ctx, in, &b); err != nil {
			return err
		}
		var err error
		id, err = s.bookings.Create(ctx, b)
		return err
	})
	if err != nil {
		return response.BookingResponse{}, err
	}
	return s.reload(ctx, id)
}

func (s *bookingService) Update(ctx context.Context, id uuid.UUID, in request.BookingRequest) (response.BookingResponse, error) {
	var oldStation uuid.UUID
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		b, err := s.bookings.FindById(ctx, id)
		if err != nil {
			return helper.NewNotFound("Booking tidak ditemukan")
		}
		if b.Status != entity.BookingBooked {
			return helper.NewConflict("Booking ini sudah tidak aktif")
		}
		oldStation = b.StationId
		if err := s.validate(ctx, in, &b); err != nil {
			return err
		}
		return s.bookings.Update(ctx, b)
	})
	if err != nil {
		return response.BookingResponse{}, err
	}
	if oldStation != in.StationId {
		s.realtime.StationChanged(ctx, oldStation)
	}
	return s.reload(ctx, id)
}

func (s *bookingService) reload(ctx context.Context, id uuid.UUID) (response.BookingResponse, error) {
	b, err := s.bookings.FindById(ctx, id)
	if err != nil {
		return response.BookingResponse{}, err
	}
	out := mapper.Booking(b)
	s.notify(ctx, out)
	return out, nil
}

func (s *bookingService) setStatus(ctx context.Context, id uuid.UUID, status string) (response.BookingResponse, error) {
	b, err := s.bookings.FindById(ctx, id)
	if err != nil {
		return response.BookingResponse{}, helper.NewNotFound("Booking tidak ditemukan")
	}
	if b.Status != entity.BookingBooked {
		return response.BookingResponse{}, helper.NewConflict("Booking ini sudah tidak aktif")
	}
	if err := s.bookings.SetStatus(ctx, id, status, nil); err != nil {
		return response.BookingResponse{}, err
	}
	return s.reload(ctx, id)
}

func (s *bookingService) Cancel(ctx context.Context, id uuid.UUID) (response.BookingResponse, error) {
	return s.setStatus(ctx, id, entity.BookingCancelled)
}

func (s *bookingService) MarkNoShow(ctx context.Context, id uuid.UUID) (response.BookingResponse, error) {
	return s.setStatus(ctx, id, entity.BookingNoShow)
}

func (s *bookingService) CheckIn(ctx context.Context, actor helper.Actor, id uuid.UUID, in *request.StartSessionRequest) (response.StationResponse, error) {
	b, err := s.bookings.FindById(ctx, id)
	if err != nil {
		return response.StationResponse{}, helper.NewNotFound("Booking tidak ditemukan")
	}
	if b.Status != entity.BookingBooked {
		return response.StationResponse{}, helper.NewConflict("Booking ini sudah tidak aktif")
	}
	start := request.StartSessionRequest{BillingMode: entity.BillingPackage, Minutes: b.DurationMinutes}
	if b.PackageId != nil {
		start = request.StartSessionRequest{BillingMode: entity.BillingPackage, PackageId: b.PackageId}
	}
	if in != nil && in.BillingMode != "" {
		start = *in
	}
	// Jam berlaku paket sudah diperiksa terhadap jam booking; datang sedikit
	// lebih awal atau terlambat tetap memakai paket yang dipesan.
	if b.PackageId != nil && start.PackageId != nil && *start.PackageId == *b.PackageId {
		start.PackageAt = b.StartAt
	}
	start.CustomerName = b.CustomerName
	start.MemberId = b.MemberId
	if start.Note == "" {
		start.Note = "Booking " + b.StartAt.In(helper.Location).Format("15:04")
	}
	view, err := s.sessions.Start(ctx, actor, b.StationId, start)
	if err != nil {
		return view, err
	}
	if view.Session != nil {
		_ = s.bookings.SetStatus(ctx, id, entity.BookingCheckedIn, &view.Session.Id)
	}
	if out, err := s.bookings.FindById(ctx, id); err == nil {
		s.realtime.Admins(ctx, EventBookingUpdated, mapper.Booking(out))
	}
	s.realtime.StationChanged(ctx, b.StationId)
	return view, nil
}

// ExpireNoShows dijalankan scheduler untuk SEMUA tenant, masing-masing
// dengan masa tunggu booking-nya sendiri. Tenant di ctx diabaikan.
func (s *bookingService) ExpireNoShows(ctx context.Context) {
	tenants, err := s.bookings.TenantsWithOverdueBookings(ctx, time.Now())
	if err != nil {
		log.Printf("⚠️ booking: %v", err)
		return
	}
	for _, tid := range tenants {
		s.expireTenantNoShows(helper.WithTenant(ctx, tid))
	}
}

func (s *bookingService) expireTenantNoShows(ctx context.Context) {
	setting, err := s.settings.Get(ctx)
	if err != nil {
		return
	}
	hold := setting.BookingHoldMinutes
	if hold <= 0 {
		hold = 15
	}
	expired, err := s.bookings.ExpireNoShows(ctx, time.Now().Add(-time.Duration(hold)*time.Minute))
	if err != nil {
		log.Printf("⚠️ booking: %v", err)
		return
	}
	for _, b := range expired {
		s.notify(ctx, mapper.Booking(b))
	}
}
