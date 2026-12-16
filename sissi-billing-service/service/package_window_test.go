package service

import (
	"testing"
	"time"

	"sissi-billing/data/request"
	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/repository"
)

func TestPackageOpen(t *testing.T) {
	pagi := entity.Package{Name: "Pagi", AvailableDays: []int32{1, 2, 3, 4, 5}, AvailableStart: 510, AvailableEnd: 690}
	malam := entity.Package{AvailableDays: []int32{5}, AvailableStart: 1320, AvailableEnd: 120}
	weekend := entity.Package{AvailableDays: []int32{6, 7}}
	at := func(day, h, m int) time.Time { // 14 Des 2026 = Senin
		return time.Date(2026, 12, 13+day, h, m, 0, 0, helper.Location)
	}
	for _, c := range []struct {
		name string
		pkg  entity.Package
		t    time.Time
		want bool
	}{
		{"tanpa batas", entity.Package{}, at(7, 3, 0), true},
		{"pas mulai", pagi, at(1, 8, 30), true},
		{"sebelum mulai", pagi, at(1, 8, 29), false},
		{"menit terakhir", pagi, at(5, 11, 29), true},
		{"pas selesai", pagi, at(5, 11, 30), false},
		{"sabtu", pagi, at(6, 9, 0), false},
		{"zona waktu lain", pagi, at(1, 9, 0).UTC(), true},
		{"jumat malam", malam, at(5, 23, 0), true},
		{"lewat tengah malam", malam, at(6, 1, 59), true},
		{"jumat dini hari", malam, at(5, 1, 0), false},
		{"sepanjang sabtu", weekend, at(6, 0, 0), true},
		{"senin 00.00", weekend, at(8, 0, 0), false},
	} {
		if got := packageOpen(c.pkg, c.t); got != c.want {
			t.Errorf("%s: dapat %v", c.name, got)
		}
	}
	if got := packageWindowLabel(pagi); got != "Senin–Jumat jam 08.30–11.30" {
		t.Errorf("label: %q", got)
	}
}

func TestPackageWindowFlow(t *testing.T) {
	e := newTestEnv(t)
	ctx := e.ctx
	station := e.id(t, `SELECT id FROM stations WHERE code='TV01'`)
	now := time.Now().In(helper.Location)
	min := now.Hour()*60 + now.Minute()
	all := []int32{7, 1, 2, 3, 4, 5, 6, 1}
	// Jendela tertutup: mulai 2 jam lagi selama 1 jam.
	closed := request.PackageRequest{Name: "Pagi PS4", ConsoleType: "PS4", DurationMinutes: 240, Price: 24000,
		AvailableDays: &all, AvailableStart: (min + 120) % 1440, AvailableEnd: (min + 180) % 1440}
	p, err := e.catalog.CreatePackage(ctx, closed)
	if err != nil {
		t.Fatal(err)
	}
	if len(p.AvailableDays) != 7 || p.AvailableDays[0] != 1 || p.UtcOffsetMinutes == 0 {
		t.Fatalf("paket tersimpan salah: %+v", p)
	}
	start := request.StartSessionRequest{BillingMode: "package", PackageId: &p.Id}
	if _, err := e.sessions.Start(ctx, e.actor, station, start); err == nil {
		t.Fatal("paket di luar jam berlaku harus ditolak")
	}

	// Booking diperiksa terhadap jam booking-nya, bukan jam sekarang.
	if _, err := e.bookings.Create(ctx, e.actor, request.BookingRequest{StationId: station, CustomerName: "Andi", PackageId: &p.Id, StartAt: now.Add(4 * time.Hour)}); err == nil {
		t.Fatal("booking di luar jam berlaku harus ditolak")
	}
	b, err := e.bookings.Create(ctx, e.actor, request.BookingRequest{StationId: station, CustomerName: "Andi", PackageId: &p.Id, StartAt: now.Add(150 * time.Minute)})
	if err != nil {
		t.Fatal(err)
	}
	view, err := e.bookings.CheckIn(ctx, e.actor, b.Id, nil)
	if err != nil || view.Session.RentalAmount != 24000 {
		t.Fatalf("check-in booking harus memakai paketnya: %v", err)
	}
	sid := view.Session.Id
	if _, err := e.sessions.Extend(ctx, e.actor, sid, request.ExtendSessionRequest{PackageId: &p.Id}); err == nil {
		t.Fatal("tambah waktu dengan paket di luar jam harus ditolak")
	}

	// Aplikasi lama tidak mengirim jam berlaku: nilainya tidak boleh hilang.
	old := closed
	old.AvailableDays, old.AvailableStart, old.AvailableEnd, old.Price = nil, 0, 0, 25000
	if p, err = e.catalog.UpdatePackage(ctx, p.Id, old); err != nil || len(p.AvailableDays) != 7 || p.AvailableStart != closed.AvailableStart {
		t.Fatalf("jam berlaku hilang: %+v (%v)", p, err)
	}

	// TV hanya menerima paket yang sedang berlaku.
	device := e.id(t, `INSERT INTO devices (tenant_id, station_id, name, token_hash, pair_code) VALUES ($1,$2,'TV','hash-w','WW11') RETURNING id`, entity.DefaultTenantID, station)
	rt := NewRealtimeService(e.hub, e.stations, repository.NewDeviceRepository(e.db), repository.NewSettingRepository(e.db),
		repository.NewPricingRepository(e.db), repository.NewProductRepository(e.db))
	offered := func() bool {
		var d entity.Device
		d.Id, d.StationId = device, &station
		tid := entity.DefaultTenantID
		d.TenantId = &tid
		st, err := rt.DeviceState(ctx, d)
		if err != nil {
			t.Fatal(err)
		}
		for _, x := range st.Packages {
			if x.Id == p.Id {
				return true
			}
		}
		return false
	}
	if offered() {
		t.Fatal("TV tidak boleh menampilkan paket di luar jam")
	}
	open := closed
	open.AvailableStart, open.AvailableEnd = (min+1440-60)%1440, (min+60)%1440
	if _, err = e.catalog.UpdatePackage(ctx, p.Id, open); err != nil {
		t.Fatal(err)
	}
	if !offered() {
		t.Fatal("paket yang sedang berlaku harus tampil di TV")
	}
	if _, err := e.sessions.Extend(ctx, e.actor, sid, request.ExtendSessionRequest{PackageId: &p.Id}); err != nil {
		t.Fatal(err)
	}

	// Permintaan TV yang dikirim saat berlaku tetap bisa disetujui setelah jamnya lewat.
	call := e.id(t, `INSERT INTO device_calls (tenant_id, device_id, station_id, kind, message, payload, created_at)
		VALUES ($1,$2,$3,'extend','',jsonb_build_object('package_id',$4::text,'package_name','Pagi','minutes',240), NOW() - interval '10 minutes') RETURNING id`,
		entity.DefaultTenantID, device, station, p.Id.String())
	past := closed
	past.AvailableStart, past.AvailableEnd = (min+1440-60)%1440, (min+1440-5)%1440
	if _, err = e.catalog.UpdatePackage(ctx, p.Id, past); err != nil {
		t.Fatal(err)
	}
	if _, err := e.sessions.ApproveCall(ctx, e.actor, call); err != nil {
		t.Fatalf("permintaan TV harus tetap bisa disetujui: %v", err)
	}

	none := []int32{}
	past.AvailableDays = &none
	if p, err = e.catalog.UpdatePackage(ctx, p.Id, past); err != nil || len(p.AvailableDays) != 0 || p.AvailableStart != 0 {
		t.Fatalf("batas jam harus bisa dilepas: %+v (%v)", p, err)
	}
}
