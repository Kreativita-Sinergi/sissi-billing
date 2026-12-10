package service

import (
	"testing"

	"sissi-billing/data/request"
	"sissi-billing/entity"
)

// Rental campuran: stasiun PlayStation dan PC warnet memakai billing yang sama.
func TestPcWarnetStation(t *testing.T) {
	e := newTestEnv(t)
	ctx := e.ctx

	plan, err := e.catalog.CreateRatePlan(ctx, request.RatePlanRequest{Name: "PC Reguler", ConsoleType: "PC Reguler", PricePerHour: 5000, RoundingMinutes: 1})
	if err != nil {
		t.Fatal(err)
	}
	pc, err := e.stations.Create(ctx, request.StationRequest{Code: "pc01", Name: "PC 01", Kind: entity.StationKindPC, ConsoleType: "PC Reguler", RatePlanId: plan.Id})
	if err != nil {
		t.Fatal(err)
	}
	if pc.Kind != entity.StationKindPC || pc.Code != "PC01" {
		t.Fatalf("stasiun PC salah: kind=%q code=%q", pc.Kind, pc.Code)
	}
	// Stasiun lama (tanpa kind) tetap konsol.
	ps, err := e.stations.View(ctx, e.id(t, `SELECT id FROM stations WHERE code='TV01'`))
	if err != nil || ps.Kind != entity.StationKindConsole {
		t.Fatalf("stasiun PS harus console: %q %v", ps.Kind, err)
	}

	// Klien PC mendaftar dengan spesifikasinya.
	reg, err := e.devices.Register(ctx, request.DeviceRegisterRequest{Model: "DESKTOP-01", AppVersion: "1.0.0", Kind: entity.DeviceKindPC,
		Specs: &request.DeviceSpecsRequest{Hostname: "DESKTOP-01", Os: "Windows 11", RamGb: 16, Mac: "aa:bb:cc:dd:ee:ff"}}, "10.0.0.21")
	if err != nil {
		t.Fatal(err)
	}
	// PC tidak boleh dipasangkan ke stasiun PlayStation.
	if _, err := e.devices.Pair(ctx, request.PairDeviceRequest{PairCode: reg.PairCode, StationId: ps.Id}); err == nil {
		t.Fatal("PC tidak boleh dipasangkan ke stasiun PlayStation")
	}
	paired, err := e.devices.Pair(ctx, request.PairDeviceRequest{PairCode: reg.PairCode, StationId: pc.Id})
	if err != nil {
		t.Fatal(err)
	}
	if paired.Kind != entity.DeviceKindPC || paired.Specs.Mac != "AA:BB:CC:DD:EE:FF" || paired.Specs.RamGb != 16 {
		t.Fatalf("perangkat PC salah: %+v", paired)
	}
	// TV juga tidak boleh dipasangkan ke stasiun PC.
	tv, err := e.devices.Register(ctx, request.DeviceRegisterRequest{Model: "Tes TV"}, "10.0.0.30")
	if err != nil {
		t.Fatal(err)
	}
	if _, err := e.devices.Pair(ctx, request.PairDeviceRequest{PairCode: tv.PairCode, StationId: pc.Id}); err == nil {
		t.Fatal("TV tidak boleh dipasangkan ke stasiun PC")
	}
	// Jenis stasiun tidak bisa diganti selama PC masih terpasang.
	if _, err := e.stations.Update(ctx, pc.Id, request.StationRequest{Code: "PC01", Name: "PC 01", Kind: entity.StationKindConsole,
		ConsoleType: "PS4", RatePlanId: plan.Id}); err == nil {
		t.Fatal("jenis stasiun yang masih dipegang PC tidak boleh diganti")
	}

	device, err := e.devices.Authenticate(ctx, reg.Token)
	if err != nil {
		t.Fatal(err)
	}
	state, err := e.devices.State(ctx, device)
	if err != nil {
		t.Fatal(err)
	}
	if state.DeviceKind != entity.DeviceKindPC || state.Station == nil || state.Station.Kind != entity.StationKindPC || state.PcOfflineGraceMinutes != 10 {
		t.Fatalf("state PC salah: %+v", state)
	}
	// Spesifikasi diperbarui saat PC tersambung lagi.
	if err := e.devices.ReportSpecs(ctx, device, request.DeviceSpecsRequest{Hostname: "DESKTOP-01", Os: "Windows 11", RamGb: 32}); err != nil {
		t.Fatal(err)
	}
	if device, _ = e.devices.Authenticate(ctx, reg.Token); device.Specs.RamGb != 32 {
		t.Fatalf("spesifikasi tidak tersimpan: %+v", device.Specs)
	}

	// Billing argo di PC sama persis dengan konsol: mulai, tagih, bayar.
	view, err := e.sessions.Start(ctx, e.actor, pc.Id, request.StartSessionRequest{BillingMode: "open", CustomerName: "Andi"})
	if err != nil {
		t.Fatal(err)
	}
	if view.Device == nil || view.Device.Kind != entity.DeviceKindPC {
		t.Fatalf("stasiun PC harus membawa perangkat PC: %+v", view.Device)
	}
	// Sesi PC tidak boleh dipindah ke stasiun PlayStation.
	if _, err := e.sessions.Move(ctx, e.actor, view.Session.Id, request.MoveSessionRequest{StationId: ps.Id}); err == nil {
		t.Fatal("sesi PC tidak boleh dipindah ke stasiun PlayStation")
	}
	if _, err := e.sessions.Checkout(ctx, e.actor, view.Session.Id, request.CheckoutRequest{PaymentMethod: "cash", Paid: 5000}); err != nil {
		t.Fatal(err)
	}

	// Perintah jarak jauh: PC tidak tersambung WebSocket → konflik; TV ditolak.
	if err := e.devices.Command(ctx, e.actor, paired.Id, entity.PcCommandLock); err == nil {
		t.Fatal("PC offline harus dilaporkan")
	}
	tvDevice, err := e.devices.Pair(ctx, request.PairDeviceRequest{PairCode: tv.PairCode, StationId: ps.Id})
	if err != nil {
		t.Fatal(err)
	}
	if err := e.devices.Command(ctx, e.actor, tvDevice.Id, entity.PcCommandShutdown); err == nil {
		t.Fatal("perintah PC tidak boleh dikirim ke TV")
	}

	// Pengaturan masa tenggang offline tersimpan; kasir lama (tanpa field) tidak mengubahnya.
	grace := 25
	if _, err := e.catalog.SaveSetting(ctx, request.SettingRequest{BusinessName: "Sissi", PcOfflineGraceMinutes: &grace}); err != nil {
		t.Fatal(err)
	}
	saved, err := e.catalog.SaveSetting(ctx, request.SettingRequest{BusinessName: "Sissi"})
	if err != nil {
		t.Fatal(err)
	}
	if saved.PcOfflineGraceMinutes != 25 {
		t.Fatalf("masa tenggang hilang: %d", saved.PcOfflineGraceMinutes)
	}
}
