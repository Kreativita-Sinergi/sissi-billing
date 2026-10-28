package service

import (
	"context"
	"log"
	"time"

	"sissi-billing/data/response"
	"sissi-billing/entity"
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

	DeviceEventState    = "state"
	DeviceEventWarning  = "warning"
	DeviceEventTimeUp   = "timeup"
	DeviceEventIdentify = "identify"
	DeviceEventMessage  = "message"
	DeviceEventUnpaired = "unpaired"
	// DeviceEventOpenInput: pindah ke input HDMI tertentu (tombol "Coba" di kasir).
	DeviceEventOpenInput = "open_input"
)

// RealtimeService mendorong perubahan ke monitor kasir dan ke TV.
type RealtimeService interface {
	StationChanged(ctx context.Context, stationID uuid.UUID)
	BroadcastAllStations(ctx context.Context)
	RefreshAllDevices(ctx context.Context)
	PushDeviceState(ctx context.Context, device entity.Device)
	DeviceState(ctx context.Context, device entity.Device) (response.DeviceStateResponse, error)
	Admins(typ string, data any)
	Device(deviceID uuid.UUID, typ string, data any) bool
}

type realtimeService struct {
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

func (s *realtimeService) Admins(typ string, data any) { s.hub.BroadcastAdmins(typ, data) }

func (s *realtimeService) Device(deviceID uuid.UUID, typ string, data any) bool {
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
	s.hub.BroadcastAdmins(EventStationUpdated, view)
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
	s.hub.BroadcastAdmins(EventStationsSnapshot, views)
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

func (s *realtimeService) DeviceState(ctx context.Context, device entity.Device) (response.DeviceStateResponse, error) {
	setting, err := s.settings.Get(ctx)
	if err != nil {
		return response.DeviceStateResponse{}, err
	}
	state := response.DeviceStateResponse{
		DeviceId: device.Id, DeviceName: device.Name, Paired: device.StationId != nil, PairCode: device.PairCode,
		BusinessName: setting.BusinessName, IdleMessage: setting.IdleMessage, WarnBeforeMinutes: setting.WarnBeforeMinutes,
		HdmiInputId: device.HdmiInputId,
		Packages:    []response.PackageResponse{}, Products: []response.ProductResponse{}, ServerTime: time.Now(),
	}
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
		if p.ConsoleType == "" || p.ConsoleType == view.ConsoleType {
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
