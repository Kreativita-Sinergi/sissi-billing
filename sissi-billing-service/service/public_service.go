package service

import (
	"context"
	"fmt"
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

// PublicService melayani halaman publik rental (/p/:slug) dan halaman QR meja
// (/q/:slug/:code) tanpa login kasir, terisolasi penuh per tenant berdasarkan slug.
type PublicService interface {
	Overview(ctx context.Context, slug, ip string) (response.PublicOverviewResponse, error)
	CreateBooking(ctx context.Context, slug string, in request.PublicBookingRequest, ip string) (response.BookingResponse, error)
	TableStatus(ctx context.Context, slug, code, ip string) (response.PublicTableResponse, error)
	TableOrder(ctx context.Context, slug, code string, in request.PublicTableOrderRequest, ip string) (response.DeviceCallResponse, error)
}

type publicService struct {
	tenants  repository.TenantRepository
	settings repository.SettingRepository
	stations repository.StationRepository
	pricing  repository.PricingRepository
	products repository.ProductRepository
	devices  repository.DeviceRepository
	views    StationService
	bookings BookingService
	catalog  CatalogService
	realtime RealtimeService
	readLim  *helper.LoginLimiter
	writeLim *helper.LoginLimiter
}

func NewPublicService(
	tenants repository.TenantRepository,
	settings repository.SettingRepository,
	stations repository.StationRepository,
	pricing repository.PricingRepository,
	products repository.ProductRepository,
	devices repository.DeviceRepository,
	views StationService,
	bookings BookingService,
	catalog CatalogService,
	realtime RealtimeService,
) PublicService {
	return &publicService{
		tenants:  tenants,
		settings: settings,
		stations: stations,
		pricing:  pricing,
		products: products,
		devices:  devices,
		views:    views,
		bookings: bookings,
		catalog:  catalog,
		realtime: realtime,
		readLim:  helper.NewLoginLimiter(90, time.Minute),
		writeLim: helper.NewLoginLimiter(15, 5*time.Minute),
	}
}

func (s *publicService) resolveTenant(ctx context.Context, slug string) (context.Context, entity.Tenant, response.PublicRentalInfo, error) {
	t, err := s.tenants.FindBySlug(ctx, slug)
	if repository.IsNoRows(err) || err != nil {
		return ctx, entity.Tenant{}, response.PublicRentalInfo{}, helper.NewNotFound("Halaman rental tidak ditemukan")
	}
	if t.IsPlatform() || t.Status == entity.TenantSuspended {
		return ctx, entity.Tenant{}, response.PublicRentalInfo{}, helper.NewNotFound("Halaman rental tidak aktif")
	}
	tctx := helper.WithTenant(ctx, t.Id)
	setting, err := s.settings.Get(tctx)
	if err != nil {
		return tctx, t, response.PublicRentalInfo{}, err
	}
	info := response.PublicRentalInfo{
		Slug:         t.Slug,
		BusinessName: setting.BusinessName,
		Address:      setting.Address,
		Phone:        setting.Phone,
	}
	return tctx, t, info, nil
}

func toPublicStation(v response.StationResponse) response.PublicStationAvailability {
	out := response.PublicStationAvailability{
		Id:               v.Id,
		Code:             v.Code,
		Name:             v.Name,
		Kind:             v.Kind,
		ConsoleType:      v.ConsoleType,
		Status:           v.Status,
		PricePerHour:     v.PricePerHour,
		BasePricePerHour: v.BasePricePerHour,
		ActiveRateName:   v.ActiveRateName,
		NextBooking:      v.NextBooking,
	}
	if v.Session != nil {
		out.EstimatedEndAt = v.Session.EndsAt
		out.RemainingSeconds = v.Session.RemainingSeconds
	}
	return out
}

func (s *publicService) Overview(ctx context.Context, slug, ip string) (response.PublicOverviewResponse, error) {
	if wait, blocked := s.readLim.Blocked(ip, "pub-read"); blocked {
		return response.PublicOverviewResponse{}, tooManyAttempts("Terlalu banyak permintaan. Coba lagi dalam %d menit.", wait)
	}
	s.readLim.Fail(ip, "pub-read")

	tctx, _, rental, err := s.resolveTenant(ctx, slug)
	if err != nil {
		return response.PublicOverviewResponse{}, err
	}
	views, err := s.views.ListViews(tctx)
	if err != nil {
		return response.PublicOverviewResponse{}, err
	}
	stations := make([]response.PublicStationAvailability, 0, len(views))
	for _, v := range views {
		stations = append(stations, toPublicStation(v))
	}
	pkgs, err := s.pricing.FindPackages(tctx, true)
	if err != nil {
		return response.PublicOverviewResponse{}, err
	}
	plans, err := s.catalog.ListRatePlans(tctx)
	if err != nil {
		return response.PublicOverviewResponse{}, err
	}
	activePlans := make([]response.RatePlanResponse, 0, len(plans))
	for _, p := range plans {
		if p.IsActive {
			activePlans = append(activePlans, p)
		}
	}
	prods, err := s.products.FindAll(tctx, true)
	if err != nil {
		return response.PublicOverviewResponse{}, err
	}
	prodViews := make([]response.ProductResponse, 0, len(prods))
	for _, p := range prods {
		prodViews = append(prodViews, mapper.Product(p, 0))
	}
	return response.PublicOverviewResponse{
		Rental:     rental,
		Stations:   stations,
		Packages:   mapper.Packages(pkgs),
		RatePlans:  activePlans,
		Products:   prodViews,
		ServerTime: time.Now(),
	}, nil
}

// ValidatePublicBooking memeriksa input booking mandiri pelanggan sebelum
// diteruskan ke BookingService.
func ValidatePublicBooking(in request.PublicBookingRequest) (request.BookingRequest, error) {
	name := strings.TrimSpace(in.CustomerName)
	phone := strings.TrimSpace(in.Phone)
	if name == "" {
		return request.BookingRequest{}, helper.NewBadRequest("Nama pemesan wajib diisi")
	}
	if !validPhone(phone) {
		return request.BookingRequest{}, helper.NewBadRequest("Nomor HP/WhatsApp tidak valid (8–15 angka)")
	}
	dur := in.DurationMinutes
	if in.PackageId == nil && (dur < 15 || dur > 1440) {
		return request.BookingRequest{}, helper.NewBadRequest("Pilih paket atau isi durasi antara 15 menit hingga 24 jam")
	}
	if dur <= 0 {
		dur = 60
	}
	return request.BookingRequest{
		StationId:       in.StationId,
		CustomerName:    name,
		Phone:           phone,
		StartAt:         in.StartAt,
		DurationMinutes: dur,
		PackageId:       in.PackageId,
		Note:            strings.TrimSpace(in.Note),
	}, nil
}

func (s *publicService) CreateBooking(ctx context.Context, slug string, in request.PublicBookingRequest, ip string) (response.BookingResponse, error) {
	if wait, blocked := s.writeLim.Blocked(ip, "pub-booking"); blocked {
		return response.BookingResponse{}, tooManyAttempts("Terlalu banyak permintaan booking. Coba lagi dalam %d menit.", wait)
	}
	s.writeLim.Fail(ip, "pub-booking")

	tctx, _, _, err := s.resolveTenant(ctx, slug)
	if err != nil {
		return response.BookingResponse{}, err
	}
	req, err := ValidatePublicBooking(in)
	if err != nil {
		return response.BookingResponse{}, err
	}
	return s.bookings.Create(tctx, helper.Actor{Name: "Booking Publik"}, req)
}

func (s *publicService) TableStatus(ctx context.Context, slug, code, ip string) (response.PublicTableResponse, error) {
	if wait, blocked := s.readLim.Blocked(ip, "pub-read"); blocked {
		return response.PublicTableResponse{}, tooManyAttempts("Terlalu banyak permintaan. Coba lagi dalam %d menit.", wait)
	}
	s.readLim.Fail(ip, "pub-read")

	tctx, _, rental, err := s.resolveTenant(ctx, slug)
	if err != nil {
		return response.PublicTableResponse{}, err
	}
	st, err := s.stations.FindByCode(tctx, strings.TrimSpace(code))
	if repository.IsNoRows(err) {
		return response.PublicTableResponse{}, helper.NewNotFound("Stasiun tidak ditemukan")
	}
	if err != nil {
		return response.PublicTableResponse{}, err
	}
	view, err := s.views.View(tctx, st.Id)
	if err != nil {
		return response.PublicTableResponse{}, err
	}
	var pubSess *response.PublicTableSession
	if view.Session != nil {
		pubSess = &response.PublicTableSession{
			Status:           view.Session.Status,
			BillingMode:      view.Session.BillingMode,
			PackageName:      view.Session.PackageName,
			StartedAt:        view.Session.StartedAt,
			EndsAt:           view.Session.EndsAt,
			PlayedSeconds:    view.Session.PlayedSeconds,
			RemainingSeconds: view.Session.RemainingSeconds,
			RentalAmount:     view.Session.RentalAmount,
			FnbAmount:        view.Session.FnbAmount,
			TotalAmount:      view.Session.TotalAmount,
			Orders:           view.Session.Orders,
			ServerTime:       view.Session.ServerTime,
		}
	}
	pkgs, err := s.pricing.FindPackages(tctx, true)
	if err != nil {
		return response.PublicTableResponse{}, err
	}
	matchedPkgs := make([]response.PackageResponse, 0, len(pkgs))
	for _, p := range pkgs {
		if (p.ConsoleType == "" || p.ConsoleType == view.ConsoleType) && packageOpen(p, time.Now()) {
			matchedPkgs = append(matchedPkgs, mapper.Package(p))
		}
	}
	prods, err := s.products.FindAll(tctx, true)
	if err != nil {
		return response.PublicTableResponse{}, err
	}
	prodViews := make([]response.ProductResponse, 0, len(prods))
	for _, p := range prods {
		prodViews = append(prodViews, mapper.Product(p, 0))
	}
	return response.PublicTableResponse{
		Rental:     rental,
		Station:    toPublicStation(view),
		Session:    pubSess,
		Products:   prodViews,
		Packages:   matchedPkgs,
		ServerTime: time.Now(),
	}, nil
}

func (s *publicService) TableOrder(ctx context.Context, slug, code string, in request.PublicTableOrderRequest, ip string) (response.DeviceCallResponse, error) {
	if wait, blocked := s.writeLim.Blocked(ip, "pub-order"); blocked {
		return response.DeviceCallResponse{}, tooManyAttempts("Terlalu banyak pesanan dari perangkat ini. Coba lagi dalam %d menit.", wait)
	}
	s.writeLim.Fail(ip, "pub-order")

	tctx, _, _, err := s.resolveTenant(ctx, slug)
	if err != nil {
		return response.DeviceCallResponse{}, err
	}
	st, err := s.stations.FindByCode(tctx, strings.TrimSpace(code))
	if repository.IsNoRows(err) {
		return response.DeviceCallResponse{}, helper.NewNotFound("Stasiun tidak ditemukan")
	}
	if err != nil {
		return response.DeviceCallResponse{}, err
	}

	var payload entity.CallPayload
	var parts []string
	switch in.Kind {
	case entity.CallOrder:
		if len(in.Items) == 0 {
			return response.DeviceCallResponse{}, helper.NewBadRequest("Pilih minimal satu menu F&B")
		}
		for _, it := range in.Items {
			prod, err := s.products.FindById(tctx, it.ProductId)
			if err != nil || !prod.IsActive {
				return response.DeviceCallResponse{}, helper.NewBadRequest("Ada menu yang sudah tidak tersedia. Muat ulang halaman.")
			}
			if prod.Stock != nil && *prod.Stock < it.Qty {
				return response.DeviceCallResponse{}, helper.NewConflict(fmt.Sprintf("Stok %s tinggal %d", prod.Name, *prod.Stock))
			}
			payload.Items = append(payload.Items, entity.CallItem{ProductId: prod.Id, Name: prod.Name, Qty: it.Qty, Price: prod.Price})
			parts = append(parts, fmt.Sprintf("%dx %s", it.Qty, prod.Name))
		}
	case entity.CallExtend:
		if in.PackageId == nil {
			return response.DeviceCallResponse{}, helper.NewBadRequest("Pilih paket tambah waktu")
		}
		pkg, err := s.pricing.FindPackage(tctx, *in.PackageId)
		if err != nil || !pkg.IsActive {
			return response.DeviceCallResponse{}, helper.NewBadRequest("Paket sudah tidak tersedia")
		}
		if pkg.ConsoleType != "" && pkg.ConsoleType != st.ConsoleType {
			return response.DeviceCallResponse{}, helper.NewBadRequest("Paket ini tidak berlaku untuk " + st.ConsoleType)
		}
		if err := checkPackageOpen(pkg, time.Now()); err != nil {
			return response.DeviceCallResponse{}, err
		}
		payload.PackageId, payload.PackageName, payload.Minutes = &pkg.Id, pkg.Name, pkg.DurationMinutes
		parts = append(parts, fmt.Sprintf("Tambah waktu: %s (%s)", pkg.Name, rupiah(pkg.Price)))
	case entity.CallHelp:
		if strings.TrimSpace(in.Message) == "" {
			parts = append(parts, "Panggil kasir dari QR meja")
		}
	}

	msg := strings.TrimSpace(in.Message)
	if msg == "" {
		msg = strings.Join(parts, ", ")
	}
	if cust := strings.TrimSpace(in.CustomerName); cust != "" {
		msg = fmt.Sprintf("[%s] %s", cust, msg)
	}
	msg = "QR Meja · " + msg

	var deviceID *uuid.UUID
	if dev, err := s.devices.FindByStation(tctx, st.Id); err == nil {
		id := dev.Id
		deviceID = &id
	}
	stID := st.Id
	call, err := s.devices.CreateCall(tctx, entity.DeviceCall{
		DeviceId:  deviceID,
		StationId: &stID,
		Source:    entity.CallSourceQR,
		Kind:      in.Kind,
		Message:   msg,
		Payload:   payload,
	})
	if err != nil {
		return response.DeviceCallResponse{}, err
	}
	out := mapper.DeviceCall(call)
	s.realtime.Admins(tctx, EventCallCreated, out)
	return out, nil
}
