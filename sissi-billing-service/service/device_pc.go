package service

import (
	"context"
	"log"
	"strings"

	"sissi-billing/data/request"
	"sissi-billing/entity"
	"sissi-billing/helper"

	"github.com/google/uuid"
)

// DeviceEventCommand: perintah jarak jauh untuk PC warnet
// ({command: lock|unlock|restart|shutdown|logoff, from}).
const DeviceEventCommand = "command"

// DeviceKindLabel: nama jenis perangkat untuk pesan ke kasir.
func DeviceKindLabel(kind string) string {
	if kind == entity.DeviceKindPC {
		return "PC"
	}
	return "TV"
}

func offlineMessage(kind string) string { return DeviceKindLabel(kind) + " sedang offline" }

// checkKindMatch: TV hanya untuk stasiun konsol, PC hanya untuk stasiun PC.
func checkKindMatch(d entity.Device, st entity.Station) error {
	if entity.StationKindFor(d.Kind) == st.Kind {
		return nil
	}
	if d.Kind == entity.DeviceKindPC {
		return helper.NewBadRequest(st.Name + " adalah stasiun PlayStation. Pilih stasiun PC untuk perangkat ini.")
	}
	return helper.NewBadRequest(st.Name + " adalah stasiun PC. Pilih stasiun PlayStation untuk TV ini.")
}

func specsFrom(in request.DeviceSpecsRequest) entity.DeviceSpecs {
	return entity.DeviceSpecs{
		Hostname: strings.TrimSpace(in.Hostname), Os: strings.TrimSpace(in.Os), Cpu: strings.TrimSpace(in.Cpu),
		RamGb: in.RamGb, Gpu: strings.TrimSpace(in.Gpu), Mac: strings.ToUpper(strings.TrimSpace(in.Mac)),
	}
}

// ReportSpecs menyimpan spesifikasi PC (dikirim setiap aplikasi PC tersambung;
// spesifikasi yang sama diabaikan).
func (s *deviceService) ReportSpecs(ctx context.Context, device entity.Device, in request.DeviceSpecsRequest) error {
	if device.Kind != entity.DeviceKindPC {
		return helper.NewBadRequest("Spesifikasi hanya untuk PC")
	}
	specs := specsFrom(in)
	if specs == device.Specs {
		return nil
	}
	ctx, paired := deviceContext(ctx, device)
	d, err := s.devices.SetOwnSpecs(ctx, device.Id, specs)
	if err != nil {
		return err
	}
	if paired {
		s.realtime.Admins(ctx, EventDeviceUpdated, s.view(ctx, d, nil))
	}
	return nil
}

// Command mengirim perintah ke PC. "unlock" hanya membuka layar kunci untuk
// perawatan (tanpa sesi = tanpa tagihan) dan dicatat di log server.
func (s *deviceService) Command(ctx context.Context, actor helper.Actor, id uuid.UUID, command string) error {
	d, err := s.devices.FindById(ctx, id)
	if err != nil {
		return helper.NewNotFound("Perangkat tidak ditemukan")
	}
	if d.Kind != entity.DeviceKindPC {
		return helper.NewBadRequest("Perintah ini hanya untuk PC")
	}
	if !s.realtime.Device(d.Id, DeviceEventCommand, map[string]any{"command": command, "from": actor.Name}) {
		return helper.NewConflict(offlineMessage(d.Kind))
	}
	log.Printf("🖥️ %s: %s oleh %s", d.Name, command, actor.Name)
	return nil
}
