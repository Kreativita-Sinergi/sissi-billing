package service

import (
	"context"
	"fmt"
	"log"
	"slices"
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

type DeviceService interface {
	// Untuk aplikasi TV.
	Register(ctx context.Context, in request.DeviceRegisterRequest, ip string) (response.DeviceRegisterResponse, error)
	Authenticate(ctx context.Context, token string) (entity.Device, error)
	State(ctx context.Context, device entity.Device) (response.DeviceStateResponse, error)
	Call(ctx context.Context, device entity.Device, in request.DeviceCallRequest) (response.DeviceCallResponse, error)
	Touch(ctx context.Context, device entity.Device, ip, model, appVersion string)
	ReportInputs(ctx context.Context, device entity.Device, in request.DeviceInputsRequest) error
	// ReportSpecs: spesifikasi yang dilaporkan PC warnet (tidak berlaku untuk TV).
	ReportSpecs(ctx context.Context, device entity.Device, in request.DeviceSpecsRequest) error
	TvControlResult(ctx context.Context, device entity.Device, in request.TvControlResultRequest) error

	// Untuk monitor kasir.
	List(ctx context.Context) ([]response.DeviceResponse, error)
	Pair(ctx context.Context, in request.PairDeviceRequest) (response.DeviceResponse, error)
	Update(ctx context.Context, id uuid.UUID, in request.UpdateDeviceRequest) (response.DeviceResponse, error)
	Unpair(ctx context.Context, id uuid.UUID) (response.DeviceResponse, error)
	Delete(ctx context.Context, id uuid.UUID) error
	Identify(ctx context.Context, id uuid.UUID) error
	TestHdmiInput(ctx context.Context, id uuid.UUID, inputID string) error
	// TvControl menjalankan satu perintah kontrol TV lewat aplikasi di TV/STB dan menunggu hasilnya.
	TvControl(ctx context.Context, id uuid.UUID, in request.TvControlActionRequest) (response.TvControlResult, error)
	Message(ctx context.Context, actor helper.Actor, id uuid.UUID, text string) error
	Calls(ctx context.Context, status string) ([]response.DeviceCallResponse, error)
	CloseCall(ctx context.Context, actor helper.Actor, id uuid.UUID) (response.DeviceCallResponse, error)
	// Command mengirim perintah jarak jauh (kunci/buka/restart/matikan/logoff) ke PC warnet.
	Command(ctx context.Context, actor helper.Actor, id uuid.UUID, command string) error

	// OnStatus dipasang ke Hub: TV tersambung/terputus.
	OnStatus(deviceID uuid.UUID, online bool)
}

type deviceService struct {
	devices  repository.DeviceRepository
	stations repository.StationRepository
	products repository.ProductRepository
	pricing  repository.PricingRepository
	hub      *realtime.Hub
	realtime RealtimeService
}

func NewDeviceService(devices repository.DeviceRepository, stations repository.StationRepository, products repository.ProductRepository,
	pricing repository.PricingRepository, hub *realtime.Hub, realtime RealtimeService) DeviceService {
	return &deviceService{devices: devices, stations: stations, products: products, pricing: pricing, hub: hub, realtime: realtime}
}

// newPairCode membuat kode pairing 6 angka yang belum dipakai TV mana pun
// (kode berlaku global karena diketik kasir rental mana saja).
func newPairCode(ctx context.Context, devices repository.DeviceRepository) string {
	for i := 0; i < 20; i++ {
		code := helper.RandomDigits(6)
		if exists, err := devices.PairCodeExists(ctx, code); err == nil && !exists {
			return code
		}
	}
	return helper.RandomDigits(6)
}

func (s *deviceService) newPairCode(ctx context.Context) string { return newPairCode(ctx, s.devices) }

func (s *deviceService) Register(ctx context.Context, in request.DeviceRegisterRequest, ip string) (response.DeviceRegisterResponse, error) {
	token := helper.RandomToken(32)
	code := s.newPairCode(ctx)
	kind := in.Kind
	if kind == "" {
		kind = entity.DeviceKindTV
	}
	var specs entity.DeviceSpecs
	if in.Specs != nil && kind == entity.DeviceKindPC {
		specs = specsFrom(*in.Specs)
	}
	d, err := s.devices.Create(ctx, entity.Device{
		Kind: kind, Specs: specs,
		Name: strings.TrimSpace(in.Model), TokenHash: helper.HashToken(token), PairCode: &code,
		Model: in.Model, AppVersion: in.AppVersion, IpAddress: ip,
	})
	if err != nil {
		return response.DeviceRegisterResponse{}, err
	}
	// TV baru belum milik rental mana pun, jadi tidak disiarkan ke kasir:
	// kasir mengklaimnya dengan mengetik kode pairing.
	return response.DeviceRegisterResponse{DeviceId: d.Id, Token: token, PairCode: code}, nil
}

func (s *deviceService) Authenticate(ctx context.Context, token string) (entity.Device, error) {
	if token == "" {
		return entity.Device{}, helper.NewUnauthorized("Token perangkat kosong")
	}
	d, err := s.devices.FindByTokenHash(ctx, helper.HashToken(token))
	if err != nil {
		return entity.Device{}, helper.NewUnauthorized("Perangkat tidak dikenal. Daftarkan ulang TV ini.")
	}
	return d, nil
}

func (s *deviceService) State(ctx context.Context, device entity.Device) (response.DeviceStateResponse, error) {
	return s.realtime.DeviceState(ctx, device)
}

func (s *deviceService) Touch(ctx context.Context, device entity.Device, ip, model, appVersion string) {
	_ = s.devices.Touch(ctx, device.Id, ip, model, appVersion)
}

// deviceContext: untuk permintaan dari TV, tenant selalu diambil dari TV
// itu sendiri, bukan dari pemanggil. ok=false bila TV belum dipasangkan.
func deviceContext(ctx context.Context, device entity.Device) (context.Context, bool) {
	if device.TenantId == nil {
		return ctx, false
	}
	return helper.WithTenant(ctx, *device.TenantId), true
}

func (s *deviceService) Call(ctx context.Context, device entity.Device, in request.DeviceCallRequest) (response.DeviceCallResponse, error) {
	ctx, paired := deviceContext(ctx, device)
	if !paired || device.StationId == nil {
		return response.DeviceCallResponse{}, helper.NewConflict("TV belum dipasangkan ke stasiun")
	}
	payload, summary, err := s.callPayload(ctx, in)
	if err != nil {
		return response.DeviceCallResponse{}, err
	}
	message := strings.TrimSpace(in.Message)
	if message == "" {
		message = summary
	}
	devID := device.Id
	call, err := s.devices.CreateCall(ctx, entity.DeviceCall{
		DeviceId: &devID, StationId: device.StationId, Source: entity.CallSourceDevice, Kind: in.Kind, Message: message, Payload: payload,
	})
	if err != nil {
		return response.DeviceCallResponse{}, err
	}
	out := mapper.DeviceCall(call)
	s.realtime.Admins(ctx, EventCallCreated, out)
	return out, nil
}

// callPayload memeriksa item/paket dari TV terhadap katalog (harga & nama
// diambil dari server, bukan dari TV) dan menyusun ringkasan teksnya.
func (s *deviceService) callPayload(ctx context.Context, in request.DeviceCallRequest) (entity.CallPayload, string, error) {
	var p entity.CallPayload
	var parts []string
	if in.Kind == entity.CallOrder {
		for _, it := range in.Items {
			product, err := s.products.FindById(ctx, it.ProductId)
			if err != nil || !product.IsActive {
				return p, "", helper.NewBadRequest("Ada menu yang sudah tidak tersedia. Muat ulang menu.")
			}
			p.Items = append(p.Items, entity.CallItem{ProductId: product.Id, Name: product.Name, Qty: it.Qty, Price: product.Price})
			parts = append(parts, fmt.Sprintf("%dx %s", it.Qty, product.Name))
		}
	}
	if in.Kind == entity.CallExtend && in.PackageId != nil {
		pkg, err := s.pricing.FindPackage(ctx, *in.PackageId)
		if err != nil || !pkg.IsActive {
			return p, "", helper.NewBadRequest("Paket sudah tidak tersedia")
		}
		if err := checkPackageOpen(pkg, time.Now()); err != nil {
			return p, "", err
		}
		p.PackageId, p.PackageName, p.Minutes = &pkg.Id, pkg.Name, pkg.DurationMinutes
		parts = append(parts, fmt.Sprintf("Tambah waktu: %s (%s)", pkg.Name, rupiah(pkg.Price)))
	}
	return p, strings.Join(parts, ", "), nil
}

func (s *deviceService) view(ctx context.Context, d entity.Device, names map[uuid.UUID]string) response.DeviceResponse {
	out := response.DeviceResponse{
		Id: d.Id, Kind: d.Kind, Specs: response.DeviceSpecsResponse(d.Specs), Name: d.Name, PairCode: d.PairCode, StationId: d.StationId, Model: d.Model, AppVersion: d.AppVersion,
		IpAddress: d.IpAddress, HdmiInputId: d.HdmiInputId, TvControl: tvControlView(d.TvControl), HdmiInputs: make([]response.HdmiInputResponse, 0, len(d.HdmiInputs)),
		Online: s.hub.IsOnline(d.Id), LastSeenAt: d.LastSeenAt, PairedAt: d.PairedAt, CreatedAt: d.CreatedAt,
	}
	for _, in := range d.HdmiInputs {
		out.HdmiInputs = append(out.HdmiInputs, response.HdmiInputResponse{Id: in.Id, Label: in.Label})
	}
	if d.StationId != nil {
		if names != nil {
			out.StationName = names[*d.StationId]
		} else if st, err := s.stations.FindById(ctx, *d.StationId); err == nil {
			out.StationName = st.Name
		}
	}
	return out
}

func (s *deviceService) List(ctx context.Context) ([]response.DeviceResponse, error) {
	devices, err := s.devices.FindAll(ctx)
	if err != nil {
		return nil, err
	}
	stations, err := s.stations.FindAll(ctx)
	if err != nil {
		return nil, err
	}
	names := map[uuid.UUID]string{}
	for _, st := range stations {
		names[st.Id] = st.Name
	}
	out := make([]response.DeviceResponse, 0, len(devices))
	for _, d := range devices {
		out = append(out, s.view(ctx, d, names))
	}
	return out, nil
}

// Pair mengklaim TV yang sedang menunggu pairing (dari kode di layarnya)
// untuk rental pemanggil dan memasangnya ke salah satu stasiun rental itu.
func (s *deviceService) Pair(ctx context.Context, in request.PairDeviceRequest) (response.DeviceResponse, error) {
	code := strings.TrimSpace(in.PairCode)
	d, err := s.devices.FindPendingByPairCode(ctx, code)
	if err != nil {
		return response.DeviceResponse{}, helper.NewNotFound("Kode pairing tidak ditemukan. Cek kode di layar TV.")
	}
	station, err := s.stations.FindById(ctx, in.StationId)
	if err != nil {
		return response.DeviceResponse{}, helper.NewNotFound("Stasiun tidak ditemukan")
	}
	if err := checkKindMatch(d, station); err != nil {
		return response.DeviceResponse{}, err
	}
	name := strings.TrimSpace(in.Name)
	if name == "" {
		name = station.Name
	}
	// Stasiun hanya boleh dipegang satu TV: TV lama dikembalikan ke status
	// belum dipasangkan (dengan kode baru) sebelum TV baru diklaim.
	s.releaseStation(ctx, station.Id, d.Id)
	if d, err = s.devices.Claim(ctx, d.Id, code, station.Id, name); err != nil {
		if repository.IsNoRows(err) {
			return response.DeviceResponse{}, helper.NewConflict("Kode pairing ini baru saja dipakai. Cek kode di layar TV.")
		}
		return response.DeviceResponse{}, err
	}
	s.realtime.StationChanged(ctx, station.Id)
	out := s.view(ctx, d, nil)
	s.realtime.Admins(ctx, EventDeviceUpdated, out)
	return out, nil
}

func (s *deviceService) Update(ctx context.Context, id uuid.UUID, in request.UpdateDeviceRequest) (response.DeviceResponse, error) {
	before, err := s.devices.FindById(ctx, id)
	if err != nil {
		return response.DeviceResponse{}, helper.NewNotFound("Perangkat tidak ditemukan")
	}
	if in.StationId != nil {
		station, err := s.stations.FindById(ctx, *in.StationId)
		if err != nil {
			return response.DeviceResponse{}, helper.NewNotFound("Stasiun tidak ditemukan")
		}
		if err := checkKindMatch(before, station); err != nil {
			return response.DeviceResponse{}, err
		}
	}
	name := strings.TrimSpace(in.Name)
	if name == "" {
		name = before.Name
	}
	if in.HdmiInputId != nil && *in.HdmiInputId != "" && !hasInput(before.HdmiInputs, *in.HdmiInputId) {
		return response.DeviceResponse{}, helper.NewBadRequest("Input HDMI itu tidak ada di TV ini")
	}
	var control *entity.TvControl
	if in.TvControl != nil {
		if before.Kind != entity.DeviceKindTV {
			return response.DeviceResponse{}, helper.NewBadRequest("Kontrol TV hanya untuk perangkat TV")
		}
		c, err := buildTvControl(*in.TvControl, before.TvControl)
		if err != nil {
			return response.DeviceResponse{}, err
		}
		control = &c
	}
	if in.StationId != nil {
		s.releaseStation(ctx, *in.StationId, id)
	}
	d, err := s.devices.Update(ctx, id, name, in.StationId)
	if err != nil {
		return response.DeviceResponse{}, err
	}
	if in.HdmiInputId != nil && *in.HdmiInputId != d.HdmiInputId {
		if d, err = s.devices.SetHdmiInput(ctx, id, *in.HdmiInputId); err != nil {
			return response.DeviceResponse{}, err
		}
	}
	if control != nil {
		if d, err = s.devices.SetTvControl(ctx, id, *control); err != nil {
			return response.DeviceResponse{}, err
		}
	}
	if before.StationId != nil {
		s.realtime.StationChanged(ctx, *before.StationId)
	}
	if d.StationId != nil {
		s.realtime.StationChanged(ctx, *d.StationId)
	}
	s.realtime.PushDeviceState(ctx, d)
	out := s.view(ctx, d, nil)
	s.realtime.Admins(ctx, EventDeviceUpdated, out)
	return out, nil
}

// releaseStation melepas TV lain (milik tenant yang sama) dari stasiun itu
// dan mengembalikannya ke status belum dipasangkan.
func (s *deviceService) releaseStation(ctx context.Context, stationID, keep uuid.UUID) {
	old, err := s.devices.FindByStation(ctx, stationID)
	if err != nil || old.Id == keep {
		return
	}
	if old, err = s.devices.Unpair(ctx, old.Id, s.newPairCode(ctx)); err == nil {
		s.realtime.Device(old.Id, DeviceEventUnpaired, nil)
		s.realtime.PushDeviceState(ctx, old)
		s.realtime.Admins(ctx, EventDeviceUpdated, s.view(ctx, old, nil))
	}
}

func (s *deviceService) Unpair(ctx context.Context, id uuid.UUID) (response.DeviceResponse, error) {
	before, err := s.devices.FindById(ctx, id)
	if err != nil {
		return response.DeviceResponse{}, helper.NewNotFound("Perangkat tidak ditemukan")
	}
	d, err := s.devices.Unpair(ctx, id, s.newPairCode(ctx))
	if err != nil {
		return response.DeviceResponse{}, err
	}
	if before.StationId != nil {
		s.realtime.StationChanged(ctx, *before.StationId)
	}
	s.realtime.Device(d.Id, DeviceEventUnpaired, nil)
	s.realtime.PushDeviceState(ctx, d)
	out := s.view(ctx, d, nil)
	s.realtime.Admins(ctx, EventDeviceUpdated, out)
	return out, nil
}

func (s *deviceService) Delete(ctx context.Context, id uuid.UUID) error {
	before, err := s.devices.FindById(ctx, id)
	if err != nil {
		return helper.NewNotFound("Perangkat tidak ditemukan")
	}
	s.realtime.Device(id, DeviceEventUnpaired, map[string]any{"deleted": true})
	if err := s.devices.Delete(ctx, id); err != nil {
		return err
	}
	s.hub.DisconnectDevice(id)
	if before.StationId != nil {
		s.realtime.StationChanged(ctx, *before.StationId)
	}
	return nil
}

func (s *deviceService) Identify(ctx context.Context, id uuid.UUID) error {
	d, err := s.devices.FindById(ctx, id)
	if err != nil {
		return helper.NewNotFound("Perangkat tidak ditemukan")
	}
	if !s.realtime.Device(d.Id, DeviceEventIdentify, map[string]any{"name": d.Name}) {
		return helper.NewConflict(offlineMessage(d.Kind))
	}
	return nil
}

// ReportInputs menyimpan daftar input HDMI yang dilaporkan TV. Pilihan kasir
// yang sudah tidak ada lagi di TV (mis. TV diganti) kembali ke otomatis.
func (s *deviceService) ReportInputs(ctx context.Context, device entity.Device, in request.DeviceInputsRequest) error {
	ctx, _ = deviceContext(ctx, device)
	inputs := make([]entity.HdmiInput, 0, len(in.Inputs))
	for _, i := range in.Inputs {
		inputs = append(inputs, entity.HdmiInput{Id: i.Id, Label: strings.TrimSpace(i.Label)})
	}
	if slices.Equal(inputs, device.HdmiInputs) {
		return nil
	}
	clearChoice := device.HdmiInputId != "" && !hasInput(inputs, device.HdmiInputId)
	d, err := s.devices.SetOwnHdmiInputs(ctx, device.Id, inputs, clearChoice)
	if err != nil {
		return err
	}
	if clearChoice {
		s.realtime.PushDeviceState(ctx, d)
	}
	// ctx membawa tenant TV (kosong bila belum dipasangkan → tidak disiarkan).
	if _, ok := helper.TenantID(ctx); !ok {
		return nil
	}
	s.realtime.Admins(ctx, EventDeviceUpdated, s.view(ctx, d, nil))
	return nil
}

// TestHdmiInput menyuruh TV langsung pindah ke input itu, supaya kasir bisa
// memastikan PlayStation-nya memang di port tersebut.
func (s *deviceService) TestHdmiInput(ctx context.Context, id uuid.UUID, inputID string) error {
	d, err := s.devices.FindById(ctx, id)
	if err != nil {
		return helper.NewNotFound("Perangkat tidak ditemukan")
	}
	if d.Kind != entity.DeviceKindTV {
		return helper.NewBadRequest("Input HDMI hanya ada di TV")
	}
	if inputID == "" {
		inputID = d.HdmiInputId
	} else if !hasInput(d.HdmiInputs, inputID) {
		return helper.NewBadRequest("Input HDMI itu tidak ada di TV ini")
	}
	if !s.realtime.Device(d.Id, DeviceEventOpenInput, map[string]any{"input_id": inputID}) {
		return helper.NewConflict("TV sedang offline")
	}
	return nil
}

func hasInput(inputs []entity.HdmiInput, id string) bool {
	return slices.ContainsFunc(inputs, func(i entity.HdmiInput) bool { return i.Id == id })
}

func (s *deviceService) Message(ctx context.Context, actor helper.Actor, id uuid.UUID, text string) error {
	d, err := s.devices.FindById(ctx, id)
	if err != nil {
		return helper.NewNotFound("Perangkat tidak ditemukan")
	}
	if !s.realtime.Device(id, DeviceEventMessage, map[string]any{"text": strings.TrimSpace(text), "from": actor.Name}) {
		return helper.NewConflict(offlineMessage(d.Kind))
	}
	return nil
}

func (s *deviceService) Calls(ctx context.Context, status string) ([]response.DeviceCallResponse, error) {
	calls, err := s.devices.FindCalls(ctx, status, 100)
	if err != nil {
		return nil, err
	}
	out := make([]response.DeviceCallResponse, 0, len(calls))
	for _, c := range calls {
		out = append(out, mapper.DeviceCall(c))
	}
	return out, nil
}

func (s *deviceService) CloseCall(ctx context.Context, actor helper.Actor, id uuid.UUID) (response.DeviceCallResponse, error) {
	call, err := s.devices.CloseCall(ctx, id, actor.Name)
	if repository.IsNoRows(err) {
		return response.DeviceCallResponse{}, helper.NewNotFound("Panggilan tidak ditemukan")
	}
	if err != nil {
		return response.DeviceCallResponse{}, err
	}
	out := mapper.DeviceCall(call)
	s.realtime.Admins(ctx, EventCallUpdated, out)
	// Beri tahu TV bahwa panggilannya sudah ditangani (bila panggilan berasal dari TV
	// dan TV itu masih milik rental ini).
	if call.DeviceId != nil {
		s.realtime.TenantDevice(ctx, *call.DeviceId, DeviceEventMessage, map[string]any{"text": "Kasir sedang menuju ke tempatmu 👋", "from": actor.Name})
	}
	return out, nil
}

// OnStatus dipanggil hub tanpa ctx tenant: tenant diambil dari TV-nya.
func (s *deviceService) OnStatus(deviceID uuid.UUID, online bool) {
	ctx := context.Background()
	d, err := s.devices.FindAnyById(ctx, deviceID)
	if err != nil {
		return
	}
	_ = s.devices.Touch(ctx, deviceID, "", "", "")
	log.Printf("📺 %s %s", d.Name, map[bool]string{true: "online", false: "offline"}[online])
	if d.TenantId == nil {
		return
	}
	ctx = helper.WithTenant(ctx, *d.TenantId)
	if d.StationId != nil {
		s.realtime.StationChanged(ctx, *d.StationId)
	}
	s.realtime.Admins(ctx, EventDeviceUpdated, s.view(ctx, d, nil))
}
