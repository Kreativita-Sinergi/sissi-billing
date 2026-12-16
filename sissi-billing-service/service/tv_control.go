package service

import (
	"context"
	"encoding/base64"
	"net"
	"regexp"
	"slices"
	"strings"
	"sync"
	"time"

	"sissi-billing/data/request"
	"sissi-billing/data/response"
	"sissi-billing/entity"
	"sissi-billing/helper"

	"github.com/google/uuid"
)

const (
	tvMaxSteps      = 10
	tvMaxDelayMs    = 10000
	tvDefaultWake   = 8
	tvMaxTextLength = 4096

	// Di bawah batas 20 detik milik web kasir.
	tvCommandWait = 15 * time.Second
	tvLearnWait   = 18 * time.Second
)

var (
	errDeviceOffline = helper.NewConflict("TV / STB sedang offline")
	errDeviceSilent  = helper.NewConflict("Aplikasi di TV / STB tidak menjawab. Pastikan versinya 1.2.0 ke atas.")

	tvHostPattern = regexp.MustCompile(`^[A-Za-z0-9.-]+$`)
)

func tvCommandFailed(res response.TvControlResult) error {
	if res.Message == "" {
		return helper.NewConflict("TV gagal menjalankan perintah")
	}
	return helper.NewConflict(res.Message)
}

func tvControlView(c entity.TvControl) response.TvControlResponse {
	out := response.TvControlResponse{TvControl: c, TokenSet: c.Token != ""}
	out.Token = ""
	if out.Commands == nil {
		out.Commands = map[string][]entity.TvStep{}
	}
	return out
}

// buildTvControl memeriksa isian kasir. Hanya bagian yang dipakai mode itu
// yang disimpan.
func buildTvControl(in request.TvControlRequest, stored entity.TvControl) (entity.TvControl, error) {
	out := entity.TvControl{Mode: in.Mode}
	if in.Mode == entity.TvModeAndroid || in.Mode == entity.TvModeManual {
		return out, nil
	}
	out.PowerToggle = in.PowerToggle
	out.WakeDelaySec = in.WakeDelaySec
	if out.WakeDelaySec == 0 {
		out.WakeDelaySec = tvDefaultWake
	}
	if in.Mode == entity.TvModeCec {
		if in.PsPort < 1 || in.StbPort < 1 || in.PsPort == in.StbPort {
			return out, helper.NewBadRequest("Pilih port HDMI PlayStation dan STB yang berbeda")
		}
		out.PsPort, out.StbPort, out.PowerToggle = in.PsPort, in.StbPort, false
		return out, nil
	}
	if in.Mode == entity.TvModeBroadlink {
		out.Host = strings.TrimSpace(in.Host)
		if err := validateTvHost(out.Host); err != nil {
			return out, err
		}
	}
	if in.Mode == entity.TvModeHTTP {
		out.Token = stored.Token
		if in.Token != nil {
			out.Token = strings.TrimSpace(*in.Token)
		}
		if strings.ContainsAny(out.Token, "\r\n") {
			return out, helper.NewBadRequest("Token tidak valid")
		}
	}
	out.Commands = map[string][]entity.TvStep{}
	for name, steps := range in.Commands {
		if !slices.Contains(entity.TvCommands, name) {
			return out, helper.NewBadRequest("Perintah TV tidak dikenal: " + name)
		}
		if len(steps) > tvMaxSteps {
			return out, helper.NewBadRequest("Maksimal 10 langkah per perintah")
		}
		clean := make([]entity.TvStep, 0, len(steps))
		for _, step := range steps {
			s, err := cleanTvStep(in.Mode, step)
			if err != nil {
				return out, err
			}
			clean = append(clean, s)
		}
		if len(clean) > 0 {
			out.Commands[name] = clean
		}
	}
	return out, nil
}

func validateTvHost(host string) error {
	if host == "" {
		return helper.NewBadRequest("Alamat IP alat IR wajib diisi")
	}
	if len(host) > 100 || !tvHostPattern.MatchString(host) {
		return helper.NewBadRequest("Alamat IP alat IR tidak valid")
	}
	if ip := net.ParseIP(host); ip != nil && (ip.IsLinkLocalUnicast() || ip.IsLoopback()) {
		return helper.NewBadRequest("Alamat IP alat IR tidak diizinkan")
	}
	return nil
}

func cleanTvStep(mode string, step entity.TvStep) (entity.TvStep, error) {
	if step.DelayMs < 0 || step.DelayMs > tvMaxDelayMs {
		return step, helper.NewBadRequest("Jeda antar langkah maksimal 10 detik")
	}
	if mode == entity.TvModeBroadlink {
		code := strings.TrimSpace(step.Code)
		raw, err := base64.StdEncoding.DecodeString(code)
		if err != nil || len(raw) == 0 || len(code) > tvMaxTextLength {
			return step, helper.NewBadRequest("Kode tombol remote tidak valid. Rekam ulang tombolnya.")
		}
		return entity.TvStep{Code: code, DelayMs: step.DelayMs}, nil
	}
	u, err := ValidateIoTEndpoint(step.Url)
	if err != nil {
		return step, err
	}
	method := strings.ToUpper(strings.TrimSpace(step.Method))
	if method == "" {
		method = "GET"
	}
	if method != "GET" && method != "POST" && method != "PUT" {
		return step, helper.NewBadRequest("Metode HTTP harus GET, POST, atau PUT")
	}
	if len(step.Url) > tvMaxTextLength || len(step.Body) > tvMaxTextLength {
		return step, helper.NewBadRequest("URL atau isi perintah terlalu panjang")
	}
	body := step.Body
	if method == "GET" {
		body = ""
	}
	return entity.TvStep{Method: method, Url: u.String(), Body: body, DelayMs: step.DelayMs}, nil
}

func (s *deviceService) TvControl(ctx context.Context, id uuid.UUID, in request.TvControlActionRequest) (response.TvControlResult, error) {
	var none response.TvControlResult
	d, err := s.devices.FindById(ctx, id)
	if err != nil {
		return none, helper.NewNotFound("Perangkat tidak ditemukan")
	}
	if d.Kind != entity.DeviceKindTV {
		return none, helper.NewBadRequest("Kontrol TV hanya untuk perangkat TV")
	}
	control := d.TvControl
	if in.Control != nil && in.Action != entity.TvActionDiscover {
		if control, err = buildTvControl(*in.Control, d.TvControl); err != nil {
			return none, err
		}
	}
	wait := tvCommandWait
	switch in.Action {
	case entity.TvActionLearn:
		if control.Mode != entity.TvModeBroadlink {
			return none, helper.NewBadRequest("Rekam tombol hanya untuk alat IR Broadlink")
		}
		wait = tvLearnWait
	case entity.TvActionRun:
		if in.Command == "" {
			return none, helper.NewBadRequest("Pilih perintah yang dicoba")
		}
		if control.Mode == entity.TvModeAndroid || control.Mode == entity.TvModeManual {
			return none, helper.NewBadRequest("Cara ini tidak punya perintah untuk dicoba")
		}
		if control.Mode != entity.TvModeCec && len(control.Commands[in.Command]) == 0 {
			return none, helper.NewBadRequest("Perintah ini belum diatur")
		}
	}
	res, err := s.realtime.AskDevice(ctx, d.Id, DeviceEventTvControl, map[string]any{
		"action": in.Action, "command": in.Command, "control": control,
	}, wait)
	if err != nil {
		return none, err
	}
	if !res.Ok {
		return none, tvCommandFailed(res)
	}
	return res, nil
}

// TvControlResult menerima jawaban TV. Bila tidak ada kasir yang menunggu dan
// hasilnya gagal, itu perintah otomatis (mis. pindah saat sesi mulai): semua
// kasir rental diberi tahu.
func (s *deviceService) TvControlResult(ctx context.Context, device entity.Device, in request.TvControlResultRequest) error {
	res := response.TvControlResult{Ok: in.Ok, Message: strings.TrimSpace(in.Message), Code: in.Code}
	for _, d := range in.Devices {
		res.Devices = append(res.Devices, response.TvFoundDevice(d))
	}
	if in.Id != "" {
		// Jawaban yang datang setelah kasir berhenti menunggu diabaikan.
		s.realtime.DeviceReplied(device.Id, in.Id, res)
		return nil
	}
	ctx, paired := deviceContext(ctx, device)
	if in.Ok || !paired {
		return nil
	}
	s.realtime.Admins(ctx, EventTvControlFailed, map[string]any{
		"device_id": device.Id, "device_name": device.Name, "message": res.Message,
	})
	return nil
}

// deviceReplies memasangkan perintah ke TV dengan jawabannya.
type deviceReplies struct {
	mu      sync.Mutex
	waiting map[string]pendingReply
}

type pendingReply struct {
	deviceID uuid.UUID
	ch       chan response.TvControlResult
}

func (r *deviceReplies) add(deviceID uuid.UUID) (string, chan response.TvControlResult) {
	id := uuid.NewString()
	ch := make(chan response.TvControlResult, 1)
	r.mu.Lock()
	defer r.mu.Unlock()
	if r.waiting == nil {
		r.waiting = map[string]pendingReply{}
	}
	r.waiting[id] = pendingReply{deviceID: deviceID, ch: ch}
	return id, ch
}

func (r *deviceReplies) remove(id string) {
	r.mu.Lock()
	delete(r.waiting, id)
	r.mu.Unlock()
}

// resolve hanya menerima jawaban dari TV yang diberi perintah itu.
func (r *deviceReplies) resolve(deviceID uuid.UUID, id string, res response.TvControlResult) bool {
	r.mu.Lock()
	defer r.mu.Unlock()
	p, ok := r.waiting[id]
	if !ok || p.deviceID != deviceID {
		return false
	}
	delete(r.waiting, id)
	p.ch <- res
	return true
}

func (s *realtimeService) AskDevice(ctx context.Context, deviceID uuid.UUID, typ string, data map[string]any, wait time.Duration) (response.TvControlResult, error) {
	id, ch := s.replies.add(deviceID)
	defer s.replies.remove(id)
	data["id"] = id
	if !s.Device(deviceID, typ, data) {
		return response.TvControlResult{}, errDeviceOffline
	}
	timer := time.NewTimer(wait)
	defer timer.Stop()
	select {
	case res := <-ch:
		return res, nil
	case <-timer.C:
		return response.TvControlResult{}, errDeviceSilent
	case <-ctx.Done():
		return response.TvControlResult{}, ctx.Err()
	}
}

func (s *realtimeService) DeviceReplied(deviceID uuid.UUID, id string, res response.TvControlResult) bool {
	return s.replies.resolve(deviceID, id, res)
}
