package service

import (
	"testing"
	"time"

	"sissi-billing/data/request"
	"sissi-billing/entity"
	"sissi-billing/repository"

	"github.com/google/uuid"
)

// outageFixture: paket 60 menit & argo yang sudah jalan [playedMin] menit,
// lalu server terakhir berdetak [downMin] menit lalu (sempat mati).
type outageFixture struct {
	e       *testEnv
	outages OutageService
	pkg     uuid.UUID
	open    uuid.UUID
	beat    time.Time
}

func newOutageFixture(t *testing.T, playedMin, downMin int) outageFixture {
	t.Helper()
	e := newTestEnv(t)
	ctx := e.ctx
	tv01 := e.id(t, `SELECT id FROM stations WHERE code='TV01'`)
	tv05 := e.id(t, `SELECT id FROM stations WHERE code='TV05'`)
	pkgID := e.id(t, `SELECT id FROM packages WHERE console_type='PS4' AND duration_minutes=60`)
	p, err := e.sessions.Start(ctx, e.actor, tv01, request.StartSessionRequest{BillingMode: "package", PackageId: &pkgID})
	if err != nil {
		t.Fatal(err)
	}
	o, err := e.sessions.Start(ctx, e.actor, tv05, request.StartSessionRequest{BillingMode: "open"})
	if err != nil {
		t.Fatal(err)
	}
	shift := time.Duration(playedMin) * time.Minute
	e.exec(t, `UPDATE sessions SET started_at = started_at - $1::interval, ends_at = ends_at - $1::interval`, shift.String())

	beat := time.Now().Add(-time.Duration(downMin) * time.Minute).Truncate(time.Microsecond)
	e.exec(t, `UPDATE server_heartbeat SET beat_at=$1`, beat)
	e.exec(t, `DELETE FROM server_outages`)

	svc := NewOutageService(repository.NewTxManager(e.db), repository.NewOutageRepository(e.db),
		repository.NewSessionRepository(e.db), NewRealtimeService(e.hub, e.stations, repository.NewDeviceRepository(e.db),
			repository.NewSettingRepository(e.db), repository.NewPricingRepository(e.db), repository.NewProductRepository(e.db)))
	return outageFixture{e: e, outages: svc, pkg: p.Session.Id, open: o.Session.Id, beat: beat}
}

func (f outageFixture) session(t *testing.T, id uuid.UUID) entity.Session {
	t.Helper()
	s, err := repository.NewSessionRepository(f.e.db).FindById(f.e.ctx, id)
	if err != nil {
		t.Fatal(err)
	}
	return s
}

func (f outageFixture) pending(t *testing.T) []string {
	t.Helper()
	list, err := f.outages.Pending(f.e.ctx)
	if err != nil {
		t.Fatal(err)
	}
	ids := []string{}
	for _, o := range list {
		ids = append(ids, o.Id.String())
	}
	return ids
}

// near: selisih detik kecil karena waktu tes berjalan.
func near(got, want int64) bool { return got >= want-5 && got <= want+5 }

func TestOutageCompensated(t *testing.T) {
	f := newOutageFixture(t, 50, 30) // main 20 menit sebelum mati, mati 30 menit
	ctx := f.e.ctx
	f.outages.DetectOnStartup(ctx)

	for _, id := range []uuid.UUID{f.pkg, f.open} {
		s := f.session(t, id)
		if s.Status != entity.SessionPaused || s.PausedAt == nil || !s.PausedAt.Equal(f.beat) {
			t.Fatalf("sesi harus dijeda sejak detak terakhir: status=%s paused_at=%v beat=%v", s.Status, s.PausedAt, f.beat)
		}
	}
	list, err := f.outages.Pending(ctx)
	if err != nil {
		t.Fatal(err)
	}
	if len(list) != 1 || list[0].HeldCount != 2 || list[0].Minutes < 30 {
		t.Fatalf("outage tertunda salah: %+v", list)
	}
	// Detak sudah diperbarui: menyala ulang lagi tidak membuat outage baru.
	f.outages.DetectOnStartup(ctx)
	if n := len(f.pending(t)); n != 1 {
		t.Fatalf("restart singkat tidak boleh menambah outage, ada %d", n)
	}

	res, err := f.outages.Resolve(ctx, f.e.actor, list[0].Id, true)
	if err != nil {
		t.Fatal(err)
	}
	if res.Status != entity.OutageCompensated || res.HeldCount != 0 || res.ResolvedBy != "Kasir" {
		t.Fatalf("hasil keputusan salah: %+v", res)
	}
	now := time.Now()
	p := f.session(t, f.pkg)
	if p.Status != entity.SessionRunning || !near(*p.RemainingSeconds(now), 40*60) {
		t.Fatalf("paket harus tersisa 40 menit, sisa %ds (status %s)", *p.RemainingSeconds(now), p.Status)
	}
	if o := f.session(t, f.open); o.Status != entity.SessionRunning || !near(o.PlayedSeconds(now), 20*60) {
		t.Fatalf("argo harus dihitung 20 menit, dapat %ds", o.PlayedSeconds(now))
	}
	if _, err := f.outages.Resolve(ctx, f.e.actor, list[0].Id, false); err == nil {
		t.Fatal("outage yang sudah diputuskan tidak boleh diputuskan lagi")
	}
	if n := len(f.pending(t)); n != 0 {
		t.Fatalf("tidak boleh ada outage tertunda, ada %d", n)
	}
}

func TestOutageCharged(t *testing.T) {
	f := newOutageFixture(t, 50, 30)
	ctx := f.e.ctx
	f.outages.DetectOnStartup(ctx)
	list, _ := f.outages.Pending(ctx)
	if len(list) != 1 {
		t.Fatalf("harus ada 1 outage, ada %d", len(list))
	}
	if _, err := f.outages.Resolve(ctx, f.e.actor, list[0].Id, false); err != nil {
		t.Fatal(err)
	}
	now := time.Now()
	p := f.session(t, f.pkg)
	if p.Status != entity.SessionRunning || !near(*p.RemainingSeconds(now), 10*60) {
		t.Fatalf("paket harus tersisa 10 menit, sisa %ds", *p.RemainingSeconds(now))
	}
	if o := f.session(t, f.open); !near(o.PlayedSeconds(now), 50*60) {
		t.Fatalf("argo harus tetap dihitung 50 menit, dapat %ds", o.PlayedSeconds(now))
	}
	var pauses int
	_ = f.e.db.QueryRow(ctx, `SELECT COUNT(*) FROM session_pauses WHERE session_id = ANY($1)`, []uuid.UUID{f.pkg, f.open}).Scan(&pauses)
	if pauses != 0 {
		t.Fatalf("jeda otomatis harus dihapus, tersisa %d", pauses)
	}
}

// Paket yang habis selama server mati: bila tetap dihitung, sesi diakhiri
// tepat saat jatahnya habis (bukan saat kasir memutuskan).
func TestOutageChargedPackageExpiredDuringOutage(t *testing.T) {
	f := newOutageFixture(t, 80, 30) // 50 menit main sebelum mati, habis di tengah mati
	ctx := f.e.ctx
	f.outages.DetectOnStartup(ctx)
	list, _ := f.outages.Pending(ctx)
	if len(list) != 1 {
		t.Fatalf("harus ada 1 outage, ada %d", len(list))
	}
	if _, err := f.outages.Resolve(ctx, f.e.actor, list[0].Id, false); err != nil {
		t.Fatal(err)
	}
	f.e.sessions.ProcessTimers(ctx)
	p := f.session(t, f.pkg)
	if p.Status != entity.SessionEnded || p.EndedAt == nil {
		t.Fatalf("paket harus berakhir, status %s", p.Status)
	}
	if want := p.StartedAt.Add(60 * time.Minute); p.EndedAt.Sub(want).Abs() > 5*time.Second {
		t.Fatalf("paket harus berakhir tepat 60 menit setelah mulai: berakhir %v, seharusnya %v", p.EndedAt, want)
	}
}

func TestOutageIgnoresShortRestartAndSessionHandledByHand(t *testing.T) {
	f := newOutageFixture(t, 50, 1) // detak 1 menit lalu: restart biasa
	ctx := f.e.ctx
	f.outages.DetectOnStartup(ctx)
	if s := f.session(t, f.pkg); s.Status != entity.SessionRunning {
		t.Fatalf("restart singkat tidak boleh menjeda sesi, status %s", s.Status)
	}

	f = newOutageFixture(t, 50, 30)
	ctx = f.e.ctx
	f.outages.DetectOnStartup(ctx)
	// Kasir melanjutkan satu sesi sendiri dari monitor (= diganti).
	if _, err := f.e.sessions.Resume(ctx, f.e.actor, f.pkg); err != nil {
		t.Fatal(err)
	}
	list, _ := f.outages.Pending(ctx)
	if len(list) != 1 || list[0].HeldCount != 1 {
		t.Fatalf("tinggal 1 sesi yang perlu diputuskan: %+v", list)
	}
	if _, err := f.e.sessions.Resume(ctx, f.e.actor, f.open); err != nil {
		t.Fatal(err)
	}
	if n := len(f.pending(t)); n != 0 {
		t.Fatalf("semua sesi sudah ditangani: outage tidak perlu ditanyakan lagi, ada %d", n)
	}
}
