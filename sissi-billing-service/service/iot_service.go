package service

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"log"
	"net"
	"net/http"
	"net/url"
	"strings"
	"sync"
	"time"

	"sissi-billing/data/response"
	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/repository"

	"github.com/google/uuid"
)

const (
	IoTActionOn  = "on"
	IoTActionOff = "off"

	// DeviceEventStationPower: perintah kontrol daya / HDMI-CEC ke perangkat TV.
	DeviceEventStationPower = "station.power"

	iotHTTPTimeout   = 4 * time.Second
	iotMaxConcurrent = 16
)

// IoTService mengelola kontrol daya smart plug (Tasmota, ESPHome, Webhook,
// Tuya Bridge) dan HDMI-CEC TV secara aman dan non-blocking.
type IoTService interface {
	SetPower(ctx context.Context, stationID uuid.UUID, action string) (response.StationPowerResponse, error)
	OnSessionStart(ctx context.Context, stationID uuid.UUID)
	OnSessionStop(ctx context.Context, stationID uuid.UUID)
	ExecutePower(ctx context.Context, st entity.Station, action string) (tvNotified bool, err error)
}

type iotService struct {
	workerCtx context.Context
	stations  repository.StationRepository
	sessions  repository.SessionRepository
	devices   repository.DeviceRepository
	realtime  RealtimeService
	client    *http.Client
	sem       chan struct{}

	mu         sync.Mutex
	pendingOff map[uuid.UUID]context.CancelFunc
}

func NewIoTService(workerCtx context.Context, stations repository.StationRepository, sessions repository.SessionRepository,
	devices repository.DeviceRepository, realtime RealtimeService) IoTService {
	if workerCtx == nil {
		workerCtx = context.Background()
	}
	return &iotService{
		workerCtx:  workerCtx,
		stations:   stations,
		sessions:   sessions,
		devices:    devices,
		realtime:   realtime,
		client:     &http.Client{Timeout: iotHTTPTimeout},
		sem:        make(chan struct{}, iotMaxConcurrent),
		pendingOff: map[uuid.UUID]context.CancelFunc{},
	}
}

// ValidateIoTEndpoint memeriksa agar endpoint IoT hanya memakai skema HTTP/HTTPS
// yang valid dan tidak mengarah ke alamat metadata cloud.
func ValidateIoTEndpoint(raw string) (*url.URL, error) {
	trimmed := strings.TrimSpace(raw)
	if trimmed == "" {
		return nil, helper.NewBadRequest("URL endpoint IoT wajib diisi")
	}
	u, err := url.Parse(trimmed)
	if err != nil || u.Host == "" {
		return nil, helper.NewBadRequest("Format URL endpoint IoT tidak valid")
	}
	scheme := strings.ToLower(u.Scheme)
	if scheme != "http" && scheme != "https" {
		return nil, helper.NewBadRequest("Endpoint IoT harus menggunakan http:// atau https://")
	}
	host := strings.ToLower(u.Hostname())
	if host == "" || host == "169.254.169.254" || host == "metadata.google.internal" {
		return nil, helper.NewBadRequest("Host endpoint IoT tidak diizinkan")
	}
	if ip := net.ParseIP(host); ip != nil && ip.IsLinkLocalUnicast() {
		return nil, helper.NewBadRequest("Alamat link-local tidak diizinkan untuk endpoint IoT")
	}
	return u, nil
}

func (s *iotService) cancelPendingOff(stationID uuid.UUID) {
	s.mu.Lock()
	if cancel, ok := s.pendingOff[stationID]; ok {
		cancel()
		delete(s.pendingOff, stationID)
	}
	s.mu.Unlock()
}

func (s *iotService) SetPower(ctx context.Context, stationID uuid.UUID, action string) (response.StationPowerResponse, error) {
	action = strings.ToLower(strings.TrimSpace(action))
	if action != IoTActionOn && action != IoTActionOff {
		return response.StationPowerResponse{}, helper.NewBadRequest("Aksi daya harus 'on' atau 'off'")
	}
	st, err := s.stations.FindById(ctx, stationID)
	if repository.IsNoRows(err) {
		return response.StationPowerResponse{}, helper.NewNotFound("Stasiun tidak ditemukan")
	}
	if err != nil {
		return response.StationPowerResponse{}, err
	}
	if !st.IotEnabled {
		return response.StationPowerResponse{}, helper.NewConflict("Kontrol daya IoT belum diaktifkan di stasiun ini")
	}
	s.cancelPendingOff(stationID)
	var tvNotified bool
	if st.IotProvider == entity.IotProviderHdmiCec {
		tvNotified, err = s.powerViaTv(ctx, st, action)
	} else {
		tvNotified, err = s.ExecutePower(ctx, st, action)
	}
	if err != nil {
		return response.StationPowerResponse{}, err
	}
	return response.StationPowerResponse{
		StationId:   st.Id,
		StationCode: st.Code,
		Action:      action,
		Provider:    st.IotProvider,
		TvNotified:  tvNotified,
	}, nil
}

// powerViaTv: tombol daya kasir untuk stasiun yang dayanya lewat aplikasi di
// TV / STB. Menunggu hasilnya supaya kasir tidak melihat "dimatikan" padahal
// TV tidak menerima apa pun.
func (s *iotService) powerViaTv(ctx context.Context, st entity.Station, action string) (bool, error) {
	dev, err := s.devices.FindByStation(ctx, st.Id)
	if err != nil || dev.Kind != entity.DeviceKindTV {
		return false, helper.NewConflict("Belum ada TV yang dipasangkan ke stasiun ini")
	}
	data := powerEvent(st, action, entity.IotProviderHdmiCec)
	data["manual"] = true
	res, err := s.realtime.AskDevice(ctx, dev.Id, DeviceEventStationPower, data, tvCommandWait)
	if err != nil {
		return false, err
	}
	if !res.Ok {
		return true, tvCommandFailed(res)
	}
	return true, nil
}

func powerEvent(st entity.Station, action, mode string) map[string]any {
	return map[string]any{"action": action, "mode": mode, "station_id": st.Id, "station_code": st.Code}
}

func (s *iotService) OnSessionStart(ctx context.Context, stationID uuid.UUID) {
	s.cancelPendingOff(stationID)
	bgCtx := context.WithoutCancel(ctx)
	s.runAsync(func() {
		st, err := s.stations.FindById(bgCtx, stationID)
		if err != nil || !st.IotEnabled || !st.IotAutoOn {
			return
		}
		callCtx, cancel := context.WithTimeout(bgCtx, iotHTTPTimeout+time.Second)
		defer cancel()
		if _, err := s.ExecutePower(callCtx, st, IoTActionOn); err != nil {
			log.Printf("⚠️ iot auto-on %s (%s): %v", st.Code, st.IotProvider, err)
		}
	})
}

func (s *iotService) OnSessionStop(ctx context.Context, stationID uuid.UUID) {
	bgCtx := context.WithoutCancel(ctx)
	st, err := s.stations.FindById(bgCtx, stationID)
	if err != nil || !st.IotEnabled || !st.IotAutoOff {
		return
	}
	delay := time.Duration(st.IotOffDelaySec) * time.Second
	if delay < 0 {
		delay = 0
	}

	s.cancelPendingOff(stationID)
	timerCtx, cancel := context.WithCancel(s.workerCtx)
	s.mu.Lock()
	s.pendingOff[stationID] = cancel
	s.mu.Unlock()

	go func() {
		defer func() {
			s.mu.Lock()
			delete(s.pendingOff, stationID)
			s.mu.Unlock()
			cancel()
		}()
		if delay > 0 {
			timer := time.NewTimer(delay)
			defer timer.Stop()
			select {
			case <-timerCtx.Done():
				return
			case <-timer.C:
			}
		} else if timerCtx.Err() != nil {
			return
		}
		// Pastikan stasiun tidak sedang dipakai sesi baru sebelum mematikan daya.
		if s.sessions != nil {
			if active, err := s.sessions.FindActiveByStation(bgCtx, stationID); err == nil &&
				(active.Status == entity.SessionRunning || active.Status == entity.SessionPaused) {
				return
			}
		}
		latest, err := s.stations.FindById(bgCtx, stationID)
		if err != nil || !latest.IotEnabled || !latest.IotAutoOff {
			return
		}
		s.runAsync(func() {
			callCtx, c := context.WithTimeout(bgCtx, iotHTTPTimeout+time.Second)
			defer c()
			if _, err := s.ExecutePower(callCtx, latest, IoTActionOff); err != nil {
				log.Printf("⚠️ iot auto-off %s (%s): %v", latest.Code, latest.IotProvider, err)
			}
		})
	}()
}

func (s *iotService) runAsync(fn func()) {
	go func() {
		select {
		case s.sem <- struct{}{}:
			defer func() { <-s.sem }()
			fn()
		case <-s.workerCtx.Done():
		}
	}()
}

// ExecutePower mengirim perintah daya ke provider IoT stasiun serta menyiarkan
// event WebSocket station.power ke perangkat TV yang terpasang (bila ada).
func (s *iotService) ExecutePower(ctx context.Context, st entity.Station, action string) (bool, error) {
	provider := strings.ToLower(strings.TrimSpace(st.IotProvider))
	if provider == "" {
		return false, helper.NewBadRequest("Provider IoT stasiun belum dipilih")
	}

	tvNotified := false
	if s.devices != nil && s.realtime != nil {
		if dev, err := s.devices.FindByStation(ctx, st.Id); err == nil && dev.Kind == entity.DeviceKindTV {
			mode := provider
			if mode == "" {
				mode = entity.IotProviderHdmiCec
			}
			tvNotified = s.realtime.Device(dev.Id, DeviceEventStationPower, powerEvent(st, action, mode))
		}
	}

	if provider == entity.IotProviderHdmiCec {
		return tvNotified, nil
	}

	u, err := ValidateIoTEndpoint(st.IotEndpoint)
	if err != nil {
		return tvNotified, err
	}

	var req *http.Request
	switch provider {
	case entity.IotProviderTasmota:
		cmnd := "Power Off"
		if action == IoTActionOn {
			cmnd = "Power On"
		}
		base := strings.TrimRight(u.String(), "/")
		target := base + "/cm?cmnd=" + url.QueryEscape(cmnd)
		token := strings.TrimSpace(st.IotToken)
		if user, pass, ok := strings.Cut(token, ":"); ok && user != "" {
			target += "&user=" + url.QueryEscape(user) + "&password=" + url.QueryEscape(pass)
		}
		req, err = http.NewRequestWithContext(ctx, http.MethodGet, target, nil)
		if err != nil {
			return tvNotified, err
		}
		if token != "" && !strings.Contains(token, ":") {
			req.Header.Set("Authorization", "Bearer "+token)
		}

	case entity.IotProviderESPHome:
		deviceID := strings.TrimSpace(st.IotDeviceId)
		if deviceID == "" {
			return tvNotified, helper.NewBadRequest("Device ID wajib diisi untuk ESPHome")
		}
		verb := "turn_off"
		if action == IoTActionOn {
			verb = "turn_on"
		}
		base := strings.TrimRight(u.String(), "/")
		target := fmt.Sprintf("%s/switch/%s/%s", base, url.PathEscape(deviceID), verb)
		req, err = http.NewRequestWithContext(ctx, http.MethodPost, target, nil)
		if err != nil {
			return tvNotified, err
		}
		if token := strings.TrimSpace(st.IotToken); token != "" {
			req.Header.Set("Authorization", "Bearer "+token)
		}

	case entity.IotProviderWebhook, entity.IotProviderTuyaBridge:
		event := "power_off"
		if action == IoTActionOn {
			event = "power_on"
		}
		body, err := json.Marshal(map[string]any{
			"event":        event,
			"station_id":   st.Id,
			"station_code": st.Code,
			"device_id":    strings.TrimSpace(st.IotDeviceId),
		})
		if err != nil {
			return tvNotified, err
		}
		req, err = http.NewRequestWithContext(ctx, http.MethodPost, u.String(), bytes.NewReader(body))
		if err != nil {
			return tvNotified, err
		}
		req.Header.Set("Content-Type", "application/json")
		if token := strings.TrimSpace(st.IotToken); token != "" {
			req.Header.Set("Authorization", "Bearer "+token)
			req.Header.Set("X-IoT-Token", token)
		}

	default:
		return tvNotified, helper.NewBadRequest("Provider IoT tidak dikenal: " + provider)
	}

	resp, err := s.client.Do(req)
	if err != nil {
		return tvNotified, fmt.Errorf("perangkat IoT tidak merespons: %w", err)
	}
	defer resp.Body.Close()
	_, _ = io.Copy(io.Discard, io.LimitReader(resp.Body, 4096))
	if resp.StatusCode >= 400 {
		return tvNotified, fmt.Errorf("perangkat IoT menolak perintah (HTTP %d)", resp.StatusCode)
	}
	return tvNotified, nil
}
