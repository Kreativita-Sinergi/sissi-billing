package service

import (
	"context"
	"strings"
	"time"

	"sissi-billing/data/request"
	"sissi-billing/data/response"
	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/helper/mapper"
	"sissi-billing/realtime"
	"sissi-billing/repository"

	"github.com/google/uuid"
)

const StationIdle = "idle"
const StationMaintenance = "maintenance"

type StationService interface {
	Create(ctx context.Context, in request.StationRequest) (response.StationResponse, error)
	Update(ctx context.Context, id uuid.UUID, in request.StationRequest) (response.StationResponse, error)
	Delete(ctx context.Context, id uuid.UUID) error
	ListViews(ctx context.Context) ([]response.StationResponse, error)
	View(ctx context.Context, id uuid.UUID) (response.StationResponse, error)
	SessionView(ctx context.Context, s entity.Session, withEvents bool) (response.SessionResponse, error)
}

type stationService struct {
	bookings repository.BookingRepository
	stations repository.StationRepository
	sessions repository.SessionRepository
	devices  repository.DeviceRepository
	pricing  repository.PricingRepository
	hub      *realtime.Hub
}

func NewStationService(stations repository.StationRepository, sessions repository.SessionRepository,
	devices repository.DeviceRepository, pricing repository.PricingRepository, bookings repository.BookingRepository,
	hub *realtime.Hub) StationService {
	return &stationService{stations: stations, sessions: sessions, devices: devices, pricing: pricing, bookings: bookings, hub: hub}
}

func (s *stationService) entityFrom(ctx context.Context, in request.StationRequest, existing *entity.Station) (entity.Station, error) {
	if _, err := s.pricing.FindRatePlan(ctx, in.RatePlanId); err != nil {
		return entity.Station{}, helper.NewBadRequest("Tarif yang dipilih tidak ditemukan")
	}
	kind := in.Kind
	if kind == "" {
		kind = entity.StationKindConsole
	}
	st := entity.Station{
		Code: strings.ToUpper(strings.TrimSpace(in.Code)), Name: strings.TrimSpace(in.Name), Kind: kind,
		ConsoleType: strings.TrimSpace(in.ConsoleType), RatePlanId: in.RatePlanId, SortOrder: in.SortOrder,
		IsActive: in.IsActive == nil || *in.IsActive, Note: in.Note,
		IotAutoOn: true, IotAutoOff: true, IotOffDelaySec: 15,
	}
	if existing != nil {
		st.IotEnabled = existing.IotEnabled
		st.IotProvider = existing.IotProvider
		st.IotEndpoint = existing.IotEndpoint
		st.IotDeviceId = existing.IotDeviceId
		st.IotToken = existing.IotToken
		st.IotAutoOn = existing.IotAutoOn
		st.IotAutoOff = existing.IotAutoOff
		st.IotOffDelaySec = existing.IotOffDelaySec
	}
	if in.IotEnabled != nil {
		st.IotEnabled = *in.IotEnabled
		st.IotProvider = strings.ToLower(strings.TrimSpace(in.IotProvider))
		st.IotEndpoint = strings.TrimSpace(in.IotEndpoint)
		st.IotDeviceId = strings.TrimSpace(in.IotDeviceId)
	}
	if in.IotToken != nil {
		st.IotToken = strings.TrimSpace(*in.IotToken)
	}
	if in.IotAutoOn != nil {
		st.IotAutoOn = *in.IotAutoOn
	}
	if in.IotAutoOff != nil {
		st.IotAutoOff = *in.IotAutoOff
	}
	if in.IotOffDelaySec != nil {
		st.IotOffDelaySec = *in.IotOffDelaySec
	}
	if st.IotEnabled {
		if st.IotProvider == "" {
			return entity.Station{}, helper.NewBadRequest("Pilih provider IoT saat kontrol daya diaktifkan")
		}
		if st.IotProvider != entity.IotProviderHdmiCec {
			if _, err := ValidateIoTEndpoint(st.IotEndpoint); err != nil {
				return entity.Station{}, err
			}
		}
		if st.IotProvider == entity.IotProviderESPHome && st.IotDeviceId == "" {
			return entity.Station{}, helper.NewBadRequest("Device ID wajib diisi untuk ESPHome")
		}
	}
	return st, nil
}

func (s *stationService) Create(ctx context.Context, in request.StationRequest) (response.StationResponse, error) {
	st, err := s.entityFrom(ctx, in, nil)
	if err != nil {
		return response.StationResponse{}, err
	}
	st, err = s.stations.Create(ctx, st)
	if repository.IsUniqueViolation(err) {
		return response.StationResponse{}, helper.NewConflict("Kode stasiun sudah dipakai")
	}
	if err != nil {
		return response.StationResponse{}, err
	}
	return s.View(ctx, st.Id)
}

func (s *stationService) Update(ctx context.Context, id uuid.UUID, in request.StationRequest) (response.StationResponse, error) {
	existing, err := s.stations.FindById(ctx, id)
	if repository.IsNoRows(err) {
		return response.StationResponse{}, helper.NewNotFound("Stasiun tidak ditemukan")
	}
	if err != nil {
		return response.StationResponse{}, err
	}
	st, err := s.entityFrom(ctx, in, &existing)
	if err != nil {
		return response.StationResponse{}, err
	}
	st.Id = id
	if d, err := s.devices.FindByStation(ctx, id); err == nil && entity.StationKindFor(d.Kind) != st.Kind {
		return response.StationResponse{}, helper.NewConflict("Stasiun ini masih dipegang " + DeviceKindLabel(d.Kind) +
			" \"" + d.Name + "\". Lepas dulu perangkatnya sebelum mengganti jenis stasiun.")
	}
	_, err = s.stations.Update(ctx, st)
	if repository.IsUniqueViolation(err) {
		return response.StationResponse{}, helper.NewConflict("Kode stasiun sudah dipakai")
	}
	if repository.IsNoRows(err) {
		return response.StationResponse{}, helper.NewNotFound("Stasiun tidak ditemukan")
	}
	if err != nil {
		return response.StationResponse{}, err
	}
	return s.View(ctx, id)
}

func (s *stationService) Delete(ctx context.Context, id uuid.UUID) error {
	if _, err := s.stations.FindById(ctx, id); err != nil {
		return helper.NewNotFound("Stasiun tidak ditemukan")
	}
	if _, err := s.sessions.FindActiveByStation(ctx, id); err == nil {
		return helper.NewConflict("Stasiun sedang dipakai. Selesaikan sesinya dulu.")
	}
	// TV di stasiun ini kembali ke status belum dipasangkan (kode baru).
	if d, err := s.devices.FindByStation(ctx, id); err == nil {
		if _, err := s.devices.Unpair(ctx, d.Id, newPairCode(ctx, s.devices)); err != nil {
			return err
		}
		s.hub.SendDevice(d.Id, DeviceEventUnpaired, nil)
	}
	return s.stations.Delete(ctx, id)
}

func buildSessionView(sess entity.Session, orders []entity.SessionOrder, now time.Time, pb priceBook) response.SessionResponse {
	price, rateName := pb.currentPrice(sess.RatePlanId, sess.PricePerHour, now)
	view := response.SessionResponse{
		Id: sess.Id, Number: sess.Number, StationId: sess.StationId, BillingMode: sess.BillingMode, Status: sess.Status,
		CustomerName: sess.CustomerName, PackageName: sess.PackageName, PricePerHour: sess.PricePerHour,
		MinMinutes: sess.MinMinutes, RoundingMinutes: sess.RoundingMinutes,
		BookedMinutes: sess.BookedMinutes, StartedAt: sess.StartedAt, EndsAt: sess.EndsAt, EndedAt: sess.EndedAt,
		PausedAt: sess.PausedAt, PlayedSeconds: sess.PlayedSeconds(now), RemainingSeconds: sess.RemainingSeconds(now),
		RentalAmount: pb.rental(sess, now), CurrentPricePerHour: price, ActiveRateName: rateName, MemberId: sess.MemberId,
		MemberMinutes: sess.MemberMinutes, MemberMinutesReturned: sess.MemberMinutesReturned,
		Note: sess.Note, Orders: []response.SessionOrderResponse{}, ServerTime: now,
	}
	view.Prepaid, view.RentalPaid = sess.Prepaid, sess.RentalPaid
	view.PaidAmount = min(sess.RentalPaid, view.RentalAmount)
	for _, o := range orders {
		mapped := mapper.SessionOrder(o)
		view.FnbAmount += mapped.Subtotal
		if mapped.Paid {
			view.PaidAmount += mapped.Subtotal
		}
		view.Orders = append(view.Orders, mapped)
	}
	view.TotalAmount = view.RentalAmount + view.FnbAmount
	view.AmountDue = max(0, view.TotalAmount-view.PaidAmount)
	return view
}

func (s *stationService) SessionView(ctx context.Context, sess entity.Session, withEvents bool) (response.SessionResponse, error) {
	orders, err := s.sessions.FindOrders(ctx, sess.Id)
	if err != nil {
		return response.SessionResponse{}, err
	}
	pb, err := loadPriceBook(ctx, s.pricing, s.sessions, []uuid.UUID{sess.Id})
	if err != nil {
		return response.SessionResponse{}, err
	}
	view := buildSessionView(sess, orders, time.Now(), pb)
	if withEvents {
		events, err := s.sessions.FindEvents(ctx, sess.Id)
		if err != nil {
			return response.SessionResponse{}, err
		}
		view.Events = mapper.SessionEvents(events)
	}
	return view, nil
}

func (s *stationService) ListViews(ctx context.Context) ([]response.StationResponse, error) {
	stations, err := s.stations.FindAll(ctx)
	if err != nil {
		return nil, err
	}
	return s.buildViews(ctx, stations)
}

func (s *stationService) View(ctx context.Context, id uuid.UUID) (response.StationResponse, error) {
	st, err := s.stations.FindById(ctx, id)
	if err != nil {
		return response.StationResponse{}, helper.NewNotFound("Stasiun tidak ditemukan")
	}
	views, err := s.buildViews(ctx, []entity.Station{st})
	if err != nil {
		return response.StationResponse{}, err
	}
	return views[0], nil
}

func (s *stationService) buildViews(ctx context.Context, stations []entity.Station) ([]response.StationResponse, error) {
	plans, _, err := s.pricing.FindRatePlans(ctx)
	if err != nil {
		return nil, err
	}
	planByID := map[uuid.UUID]entity.RatePlan{}
	for _, p := range plans {
		planByID[p.Id] = p
	}
	active, err := s.sessions.FindActive(ctx)
	if err != nil {
		return nil, err
	}
	sessionByStation := map[uuid.UUID]entity.Session{}
	ids := make([]uuid.UUID, 0, len(active))
	for _, sess := range active {
		sessionByStation[sess.StationId] = sess
		ids = append(ids, sess.Id)
	}
	orders, err := s.sessions.FindOrdersBySessions(ctx, ids)
	if err != nil {
		return nil, err
	}
	pb, err := loadPriceBook(ctx, s.pricing, s.sessions, ids)
	if err != nil {
		return nil, err
	}
	now := time.Now()
	nextBookings, err := s.bookings.NextByStation(ctx, now, now.Add(24*time.Hour))
	if err != nil {
		return nil, err
	}
	devices, err := s.devices.FindAll(ctx)
	if err != nil {
		return nil, err
	}
	deviceByStation := map[uuid.UUID]entity.Device{}
	for _, d := range devices {
		if d.StationId != nil {
			deviceByStation[*d.StationId] = d
		}
	}

	out := make([]response.StationResponse, 0, len(stations))
	for _, st := range stations {
		plan := planByID[st.RatePlanId]
		planID := st.RatePlanId
		price, rateName := pb.currentPrice(&planID, plan.PricePerHour, now)
		view := response.StationResponse{
			Id: st.Id, Code: st.Code, Name: st.Name, Kind: st.Kind, ConsoleType: st.ConsoleType, RatePlanId: st.RatePlanId,
			RatePlanName: plan.Name, PricePerHour: price, BasePricePerHour: plan.PricePerHour, ActiveRateName: rateName,
			SortOrder: st.SortOrder, IsActive: st.IsActive, Note: st.Note,
			IotEnabled: st.IotEnabled, IotProvider: st.IotProvider, IotEndpoint: st.IotEndpoint,
			IotDeviceId: st.IotDeviceId, IotTokenSet: st.IotToken != "",
			IotAutoOn: st.IotAutoOn, IotAutoOff: st.IotAutoOff, IotOffDelaySec: st.IotOffDelaySec,
			Status: StationIdle, ServerTime: now,
		}
		if b, ok := nextBookings[st.Id]; ok {
			view.NextBooking = &response.BookingBrief{
				Id: b.Id, CustomerName: b.CustomerName, StartAt: b.StartAt, EndAt: b.EndAt(), DurationMinutes: b.DurationMinutes,
			}
		}
		if !st.IsActive {
			view.Status = StationMaintenance
		}
		if d, ok := deviceByStation[st.Id]; ok {
			view.Device = &response.DeviceBrief{Id: d.Id, Kind: d.Kind, Name: d.Name, Online: s.hub.IsOnline(d.Id), LastSeenAt: d.LastSeenAt}
		}
		if sess, ok := sessionByStation[st.Id]; ok {
			sv := buildSessionView(sess, orders[sess.Id], now, pb)
			view.Session = &sv
			view.Status = sess.Status
		}
		out = append(out, view)
	}
	return out, nil
}
