package service

import (
	"context"
	"testing"

	"sissi-billing/data/request"
	"sissi-billing/data/response"
	"sissi-billing/entity"

	"github.com/google/uuid"
)

func TestBuildTvControl(t *testing.T) {
	step := func(s entity.TvStep) map[string][]entity.TvStep {
		return map[string][]entity.TvStep{entity.TvCommandPS: {s}}
	}
	bad := map[string]request.TvControlRequest{
		"broadlink tanpa IP":  {Mode: "broadlink"},
		"broadlink host aneh": {Mode: "broadlink", Host: "1.2.3.4/x"},
		"broadlink loopback":  {Mode: "broadlink", Host: "127.0.0.1"},
		"kode bukan base64":   {Mode: "broadlink", Host: "192.168.1.60", Commands: step(entity.TvStep{Code: "??"})},
		"url bukan http":      {Mode: "http", Commands: step(entity.TvStep{Url: "file:///etc/passwd"})},
		"metode tidak boleh":  {Mode: "http", Commands: step(entity.TvStep{Method: "DELETE", Url: "http://192.168.1.60"})},
		"jeda terlalu lama":   {Mode: "http", Commands: step(entity.TvStep{Url: "http://192.168.1.60", DelayMs: 60000})},
		"perintah asing":      {Mode: "http", Commands: map[string][]entity.TvStep{"volume": nil}},
		"port sama":           {Mode: "cec", PsPort: 1, StbPort: 1},
	}
	for name, in := range bad {
		if _, err := buildTvControl(in, entity.TvControl{}); err == nil {
			t.Errorf("%s: seharusnya ditolak", name)
		}
	}

	stored := entity.TvControl{Mode: "http", Token: "Bearer rahasia"}
	got, err := buildTvControl(request.TvControlRequest{Mode: "http", Commands: step(entity.TvStep{Url: "http://192.168.1.60/cm?cmnd=x"})}, stored)
	if err != nil {
		t.Fatal(err)
	}
	if got.Token != stored.Token || got.Commands["ps"][0].Method != "GET" || got.WakeDelaySec != tvDefaultWake {
		t.Fatalf("hasil tidak sesuai: %#v", got)
	}
	if v := tvControlView(got); v.Token != "" || !v.TokenSet {
		t.Fatalf("token bocor ke kasir: %#v", v)
	}
	empty := ""
	if got, _ = buildTvControl(request.TvControlRequest{Mode: "http", Token: &empty}, stored); got.Token != "" {
		t.Fatal("token seharusnya terhapus")
	}
}

func TestDeviceRepliesOnlyFromAskedDevice(t *testing.T) {
	var r deviceReplies
	tv := uuid.New()
	id, ch := r.add(tv)
	if r.resolve(uuid.New(), id, response.TvControlResult{Ok: true}) {
		t.Fatal("jawaban dari TV lain diterima")
	}
	if !r.resolve(tv, id, response.TvControlResult{Ok: true}) || !(<-ch).Ok {
		t.Fatal("jawaban TV yang benar ditolak")
	}
	if r.resolve(tv, id, response.TvControlResult{}) {
		t.Fatal("jawaban kedua diterima")
	}
}

func TestPowerViaTvReportsFailure(t *testing.T) {
	st := entity.Station{Id: uuid.New(), IotEnabled: true, IotProvider: entity.IotProviderHdmiCec}
	devs := &stubDeviceRepo{byStation: map[uuid.UUID]entity.Device{st.Id: {Id: uuid.New(), Kind: entity.DeviceKindTV}}}
	rt := &stubRealtime{}
	svc := NewIoTService(context.Background(), &stubStationRepo{station: st}, nil, devs, rt)
	if _, err := svc.SetPower(context.Background(), st.Id, "off"); err == nil {
		t.Fatal("TV offline seharusnya gagal")
	}
	rt.online = true
	rt.reply = response.TvControlResult{Message: "alat IR tidak merespons"}
	if _, err := svc.SetPower(context.Background(), st.Id, "off"); err == nil || err.Error() != "alat IR tidak merespons" {
		t.Fatalf("pesan TV tidak diteruskan: %v", err)
	}
	rt.reply = response.TvControlResult{Ok: true}
	if res, err := svc.SetPower(context.Background(), st.Id, "off"); err != nil || !res.TvNotified {
		t.Fatalf("seharusnya berhasil: %v", err)
	}
}
