package service

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"sync"
	"testing"
	"time"

	"sissi-billing/data/response"
	"sissi-billing/entity"
	"sissi-billing/repository"

	"github.com/google/uuid"
)

type roundTripFunc func(*http.Request) (*http.Response, error)

func (f roundTripFunc) RoundTrip(r *http.Request) (*http.Response, error) { return f(r) }

func newMockIoTService(ctx context.Context, h http.Handler, stRepo repository.StationRepository, devRepo repository.DeviceRepository, rt RealtimeService) IoTService {
	s := NewIoTService(ctx, stRepo, nil, devRepo, rt).(*iotService)
	s.client = &http.Client{
		Timeout: iotHTTPTimeout,
		Transport: roundTripFunc(func(req *http.Request) (*http.Response, error) {
			rec := httptest.NewRecorder()
			h.ServeHTTP(rec, req)
			return rec.Result(), nil
		}),
	}
	return s
}

type stubRealtime struct {
	mu     sync.Mutex
	sent   []sentDeviceMsg
	online bool
	reply  response.TvControlResult
}

type sentDeviceMsg struct {
	deviceID uuid.UUID
	typ      string
	data     any
}

func (r *stubRealtime) StationChanged(context.Context, uuid.UUID)      {}
func (r *stubRealtime) BroadcastAllStations(context.Context)           {}
func (r *stubRealtime) RefreshAllDevices(context.Context)              {}
func (r *stubRealtime) PushDeviceState(context.Context, entity.Device) {}
func (r *stubRealtime) DeviceState(context.Context, entity.Device) (response.DeviceStateResponse, error) {
	return response.DeviceStateResponse{}, nil
}
func (r *stubRealtime) Admins(context.Context, string, any) {}
func (r *stubRealtime) Device(deviceID uuid.UUID, typ string, data any) bool {
	r.mu.Lock()
	defer r.mu.Unlock()
	r.sent = append(r.sent, sentDeviceMsg{deviceID: deviceID, typ: typ, data: data})
	return r.online
}
func (r *stubRealtime) AskDevice(_ context.Context, deviceID uuid.UUID, typ string, data map[string]any, _ time.Duration) (response.TvControlResult, error) {
	if !r.Device(deviceID, typ, data) {
		return response.TvControlResult{}, errDeviceOffline
	}
	return r.reply, nil
}
func (r *stubRealtime) DeviceReplied(uuid.UUID, string, response.TvControlResult) bool { return false }
func (r *stubRealtime) TenantDevice(ctx context.Context, deviceID uuid.UUID, typ string, data any) bool {
	return r.Device(deviceID, typ, data)
}

type stubDeviceRepo struct {
	repository.DeviceRepository
	byStation map[uuid.UUID]entity.Device
}

func (d *stubDeviceRepo) FindByStation(_ context.Context, stationID uuid.UUID) (entity.Device, error) {
	if dev, ok := d.byStation[stationID]; ok {
		return dev, nil
	}
	return entity.Device{}, context.DeadlineExceeded
}

func TestValidateIoTEndpoint(t *testing.T) {
	valid := []string{
		"http://192.168.1.50",
		"http://192.168.1.50:8080/api",
		"https://plug.example.com/hook",
	}
	for _, u := range valid {
		if _, err := ValidateIoTEndpoint(u); err != nil {
			t.Errorf("expected valid endpoint %q, got error: %v", u, err)
		}
	}

	invalid := []string{
		"",
		"file:///etc/passwd",
		"ftp://192.168.1.50",
		"http://169.254.169.254/latest/meta-data",
		"http://metadata.google.internal/computeMetadata",
		"not-a-url",
	}
	for _, u := range invalid {
		if _, err := ValidateIoTEndpoint(u); err == nil {
			t.Errorf("expected invalid endpoint %q to fail", u)
		}
	}
}

func TestIoTService_Tasmota(t *testing.T) {
	var gotPath, gotCmnd, gotUser, gotPass string
	handler := http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		gotPath = r.URL.Path
		gotCmnd = r.URL.Query().Get("cmnd")
		gotUser = r.URL.Query().Get("user")
		gotPass = r.URL.Query().Get("password")
		w.WriteHeader(http.StatusOK)
		_, _ = w.Write([]byte(`{"POWER":"ON"}`))
	})

	svc := newMockIoTService(context.Background(), handler, nil, nil, nil)
	st := entity.Station{
		Id:          uuid.New(),
		Code:        "TV01",
		IotEnabled:  true,
		IotProvider: entity.IotProviderTasmota,
		IotEndpoint: "http://192.168.1.50",
		IotToken:    "admin:secret",
	}
	if _, err := svc.ExecutePower(context.Background(), st, IoTActionOn); err != nil {
		t.Fatalf("Tasmota power on failed: %v", err)
	}
	if gotPath != "/cm" || gotCmnd != "Power On" || gotUser != "admin" || gotPass != "secret" {
		t.Fatalf("unexpected tasmota request: path=%q cmnd=%q user=%q pass=%q", gotPath, gotCmnd, gotUser, gotPass)
	}

	if _, err := svc.ExecutePower(context.Background(), st, IoTActionOff); err != nil {
		t.Fatalf("Tasmota power off failed: %v", err)
	}
	if gotCmnd != "Power Off" {
		t.Fatalf("expected Power Off, got %q", gotCmnd)
	}
}

func TestIoTService_ESPHome(t *testing.T) {
	var gotMethod, gotPath, gotAuth string
	handler := http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		gotMethod = r.Method
		gotPath = r.URL.Path
		gotAuth = r.Header.Get("Authorization")
		w.WriteHeader(http.StatusOK)
	})

	svc := newMockIoTService(context.Background(), handler, nil, nil, nil)
	st := entity.Station{
		Id:          uuid.New(),
		Code:        "TV02",
		IotEnabled:  true,
		IotProvider: entity.IotProviderESPHome,
		IotEndpoint: "http://192.168.1.51",
		IotDeviceId: "relay_ps5_02",
		IotToken:    "esp-token",
	}
	if _, err := svc.ExecutePower(context.Background(), st, IoTActionOn); err != nil {
		t.Fatalf("ESPHome turn_on failed: %v", err)
	}
	if gotMethod != http.MethodPost || gotPath != "/switch/relay_ps5_02/turn_on" || gotAuth != "Bearer esp-token" {
		t.Fatalf("unexpected ESPHome request: %s %s auth=%q", gotMethod, gotPath, gotAuth)
	}
	if _, err := svc.ExecutePower(context.Background(), st, IoTActionOff); err != nil {
		t.Fatalf("ESPHome turn_off failed: %v", err)
	}
	if gotPath != "/switch/relay_ps5_02/turn_off" {
		t.Fatalf("expected turn_off path, got %q", gotPath)
	}
}

func TestIoTService_WebhookAndHdmiCecBroadcast(t *testing.T) {
	var gotBody map[string]any
	var gotAuth, gotCustomHeader string
	handler := http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		gotAuth = r.Header.Get("Authorization")
		gotCustomHeader = r.Header.Get("X-IoT-Token")
		_ = json.NewDecoder(r.Body).Decode(&gotBody)
		w.WriteHeader(http.StatusOK)
	})

	stID := uuid.New()
	devID := uuid.New()
	rt := &stubRealtime{online: true}
	devRepo := &stubDeviceRepo{
		byStation: map[uuid.UUID]entity.Device{
			stID: {Id: devID, Kind: entity.DeviceKindTV},
		},
	}

	svc := newMockIoTService(context.Background(), handler, nil, devRepo, rt)
	st := entity.Station{
		Id:          stID,
		Code:        "TV03",
		IotEnabled:  true,
		IotProvider: entity.IotProviderWebhook,
		IotEndpoint: "https://bridge.local/iot",
		IotDeviceId: "tuya-dev-03",
		IotToken:    "hook-secret",
	}

	tvNotified, err := svc.ExecutePower(context.Background(), st, IoTActionOn)
	if err != nil {
		t.Fatalf("Webhook power on failed: %v", err)
	}
	if !tvNotified {
		t.Fatalf("expected TV to be notified via station.power")
	}
	if gotAuth != "Bearer hook-secret" || gotCustomHeader != "hook-secret" {
		t.Fatalf("unexpected auth headers: %q / %q", gotAuth, gotCustomHeader)
	}
	if gotBody["event"] != "power_on" || gotBody["station_code"] != "TV03" || gotBody["device_id"] != "tuya-dev-03" {
		t.Fatalf("unexpected webhook payload: %#v", gotBody)
	}

	// Pure hdmi_cec provider (no HTTP endpoint required)
	cecStation := entity.Station{
		Id:          stID,
		Code:        "TV03",
		IotEnabled:  true,
		IotProvider: entity.IotProviderHdmiCec,
	}
	tvNotified, err = svc.ExecutePower(context.Background(), cecStation, IoTActionOff)
	if err != nil {
		t.Fatalf("HDMI-CEC power off failed: %v", err)
	}
	if !tvNotified || len(rt.sent) != 2 || rt.sent[1].typ != DeviceEventStationPower {
		t.Fatalf("expected station.power event sent to TV, got %#v", rt.sent)
	}
	payload, _ := rt.sent[1].data.(map[string]any)
	if payload["action"] != "off" || payload["mode"] != entity.IotProviderHdmiCec {
		t.Fatalf("unexpected HDMI-CEC payload: %#v", payload)
	}
}

func TestIoTService_HTTPErrorHandled(t *testing.T) {
	handler := http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.WriteHeader(http.StatusInternalServerError)
	})

	svc := newMockIoTService(context.Background(), handler, nil, nil, nil)
	st := entity.Station{
		Id:          uuid.New(),
		Code:        "TV04",
		IotEnabled:  true,
		IotProvider: entity.IotProviderWebhook,
		IotEndpoint: "http://192.168.1.54/power",
	}
	_, err := svc.ExecutePower(context.Background(), st, IoTActionOff)
	if err == nil || !strings.Contains(err.Error(), "HTTP 500") {
		t.Fatalf("expected HTTP 500 error, got %v", err)
	}
}

func TestIoTService_DelayedAutoOffCancelledByNewSession(t *testing.T) {
	hit := make(chan struct{}, 2)
	handler := http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		hit <- struct{}{}
		w.WriteHeader(http.StatusOK)
	})

	stID := uuid.New()
	stRepo := &stubStationRepo{
		station: entity.Station{
			Id:             stID,
			Code:           "TV05",
			IotEnabled:     true,
			IotProvider:    entity.IotProviderWebhook,
			IotEndpoint:    "http://192.168.1.55/power",
			IotAutoOn:      false,
			IotAutoOff:     true,
			IotOffDelaySec: 1,
		},
	}
	ctx, cancel := context.WithCancel(context.Background())
	defer cancel()

	svc := newMockIoTService(ctx, handler, stRepo, nil, nil)
	svc.OnSessionStop(ctx, stID)
	time.Sleep(100 * time.Millisecond)
	svc.OnSessionStart(ctx, stID)

	select {
	case <-hit:
		t.Fatalf("expected delayed power-off to be cancelled when new session started")
	case <-time.After(1300 * time.Millisecond):
		// Passed: no power-off request fired!
	}
}

type stubStationRepo struct {
	repository.StationRepository
	station entity.Station
}

func (s *stubStationRepo) FindById(context.Context, uuid.UUID) (entity.Station, error) {
	return s.station, nil
}
