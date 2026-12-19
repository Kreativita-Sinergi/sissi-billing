package service

import (
	"context"
	"log"
	"time"

	"sissi-billing/data/response"
	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/helper/mapper"
	"sissi-billing/realtime"
	"sissi-billing/repository"

	"github.com/google/uuid"
)

// Tipe pesan WebSocket.
const (
	EventStationUpdated     = "station.updated"
	EventStationRemoved     = "station.removed"
	EventStationsSnapshot   = "stations.snapshot"
	EventSessionWarning     = "session.warning"
	EventSessionTimeUp      = "session.timeup"
	EventTransactionCreated = "transaction.created"
	EventCallCreated        = "call.created"
	EventCallUpdated        = "call.updated"
	EventDeviceUpdated      = "device.updated"
	// EventTvControlFailed: perintah otomatis ke TV gagal (mis. alat IR mati).
	EventTvControlFailed = "device.tv_control_failed"

	DeviceEventState    = "state"
	DeviceEventWarning  = "warning"
	DeviceEventTimeUp   = "timeup"
	DeviceEventIdentify = "identify"
	DeviceEventMessage  = "message"
	DeviceEventUnpaired = "unpaired"
	// DeviceEventOpenInput: pindah ke input HDMI tertentu (tombol "Coba" di kasir).
	DeviceEventOpenInput = "open_input"
	// DeviceEventTvControl: jalankan / rekam / cari perintah kontrol TV eksternal.
	DeviceEventTvControl = "tv_control"
)

// Pengaturan netral untuk TV yang belum dipasangkan ke rental mana pun.
const (
	neutralBusinessName = "Sissi Billing"
	neutralIdleMessage  = "Masukkan kode pairing di aplikasi kasir"
	neutralWarnMinutes  = 5
	// PC yang belum dipasangkan tidak punya sesi; nilai ini hanya pengisi.
	neutralPcGraceMinutes = 10
)

// RealtimeService mendorong perubahan ke monitor kasir dan ke TV. Semua
// siaran ke monitor kasir hanya sampai ke tenant di ctx.
type RealtimeService interface {
	StationChanged(ctx context.Context, stationID uuid.UUID)
	BroadcastAllStations(ctx context.Context)
	RefreshAllDevices(ctx context.Context)
	PushDeviceState(ctx context.Context, device entity.Device)
	DeviceState(ctx context.Context, device entity.Device) (response.DeviceStateResponse, error)
	// Admins menyiarkan ke monitor kasir milik tenant di ctx.
	Admins(ctx context.Context, typ string, data any)
	// Device mengirim langsung ke satu TV; pemanggil harus sudah memastikan
	// TV itu milik tenant yang benar.
	Device(deviceID uuid.UUID, typ string, data any) bool
	// TenantDevice mengirim ke TV hanya bila TV itu milik tenant di ctx.
	TenantDevice(ctx context.Context, deviceID uuid.UUID, typ string, data any) bool
	// AskDevice mengirim perintah ke TV lalu menunggu jawabannya
	// (PUT /device/tv-control/result). "id" ditambahkan ke data.
	AskDevice(ctx context.Context, deviceID uuid.UUID, typ string, data map[string]any, wait time.Duration) (response.TvControlResult, error)
	// DeviceReplied meneruskan jawaban TV; false bila tidak ada yang menunggu.
	DeviceReplied(deviceID uuid.UUID, id string, result response.TvControlResult) bool
}

type realtimeService struct {
	replies  deviceReplies
	hub      *realtime.Hub
	stations StationService
	devices  repository.DeviceRepository
	settings repository.SettingRepository
	pricing  repository.PricingRepository
	products repository.ProductRepository
}

func NewRealtimeService(hub *realtime.Hub, stations StationService, devices repository.DeviceRepository,
	settings repository.SettingRepository, pricing repository.PricingRepository, products repository.ProductRepository) RealtimeService {
	return &realtimeService{hub: hub, stations: stations, devices: devices, settings: settings, pricing: pricing, products: products}
}

func (s *realtimeService) Admins(ctx context.Context, typ string, data any) {
	if tid, ok := helper.TenantID(ctx); ok {
		s.hub.BroadcastAdmins(tid, typ, data)
	}
}

func (s *realtimeService) Device(deviceID uuid.UUID, typ string, data any) bool {
	return s.hub.SendDevice(deviceID, typ, data)
}

func (s *realtimeService) TenantDevice(ctx context.Context, deviceID uuid.UUID, typ string, data any) bool {
	if _, err := s.devices.FindById(ctx, deviceID); err != nil {
		return false
	}
	return s.hub.SendDevice(deviceID, typ, data)
}

// StationChanged dipanggil SETELAH transaksi database selesai (bukan di
// dalamnya) supaya yang dikirim adalah data yang sudah tersimpan.
func (s *realtimeService) StationChanged(ctx context.Context, stationID uuid.UUID) {
	ctx = context.WithoutCancel(ctx)
	view, err := s.stations.View(ctx, stationID)
	if err != nil {
		log.Printf("⚠️ realtime: gagal memuat stasiun %s: %v", stationID, err)
		return
	}
	s.Admins(ctx, EventStationUpdated, view)
	if device, err := s.devices.FindByStation(ctx, stationID); err == nil {
		s.PushDeviceState(ctx, device)
	}
}

func (s *realtimeService) BroadcastAllStations(ctx context.Context) {
	ctx = context.WithoutCancel(ctx)
	views, err := s.stations.ListViews(ctx)
	if err != nil {
		return
	}
	s.Admins(ctx, EventStationsSnapshot, views)
	s.RefreshAllDevices(ctx)
}

func (s *realtimeService) RefreshAllDevices(ctx context.Context) {
	ctx = context.WithoutCancel(ctx)
	devices, err := s.devices.FindAll(ctx)
	if err != nil {
		return
	}
	for _, d := range devices {
		if s.hub.IsOnline(d.Id) {
			s.PushDeviceState(ctx, d)
		}
	}
}

func (s *realtimeService) PushDeviceState(ctx context.Context, device entity.Device) {
	state, err := s.DeviceState(ctx, device)
	if err != nil {
		return
	}
	s.hub.SendDevice(device.Id, DeviceEventState, state)
}

// DeviceState selalu memakai tenant milik TV itu sendiri (bukan tenant
// pemanggil). TV yang belum dipasangkan mendapat pengaturan netral.
func (s *realtimeService) DeviceState(ctx context.Context, device entity.Device) (response.DeviceStateResponse, error) {
	state := response.DeviceStateResponse{
		DeviceId: device.Id, DeviceKind: device.Kind, PcOfflineGraceMinutes: neutralPcGraceMinutes, DeviceName: device.Name, Paired: device.TenantId != nil && device.StationId != nil, PairCode: device.PairCode,
		BusinessName: neutralBusinessName, IdleMessage: neutralIdleMessage, WarnBeforeMinutes: neutralWarnMinutes,
		HdmiInputId: device.HdmiInputId, TvControl: device.TvControl,
		Packages: []response.PackageResponse{}, Products: []response.ProductResponse{}, ServerTime: time.Now(),
	}
	if device.TenantId == nil {
		return state, nil
	}
	ctx = helper.WithTenant(ctx, *device.TenantId)
	setting, err := s.settings.Get(ctx)
	if err != nil {
		return response.DeviceStateResponse{}, err
	}
	state.BusinessName, state.IdleMessage, state.WarnBeforeMinutes = setting.BusinessName, setting.IdleMessage, setting.WarnBeforeMinutes
	state.PcOfflineGraceMinutes = setting.PcOfflineGraceMinutes
	state.TvBackground = effectiveTvBackground(setting)
	if device.StationId == nil {
		return state, nil
	}
	view, err := s.stations.View(ctx, *device.StationId)
	if err != nil {
		return state, nil
	}
	state.Station = &view
	packages, err := s.pricing.FindPackages(ctx, true)
	if err != nil {
		return state, err
	}
	for _, p := range packages {
		// Paket di luar jam berlakunya tidak ditawarkan; TV & PC memuat ulang
		// daftar ini setiap 30 detik.
		if (p.ConsoleType == "" || p.ConsoleType == view.ConsoleType) && packageOpen(p, state.ServerTime) {
			state.Packages = append(state.Packages, mapper.Package(p))
		}
	}
	products, err := s.products.FindAll(ctx, true)
	if err != nil {
		return state, err
	}
	for _, p := range products {
		state.Products = append(state.Products, mapper.Product(p, 0))
	}
	return state, nil
}
