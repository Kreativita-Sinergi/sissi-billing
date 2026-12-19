package service

import (
	"net/http"
	"testing"

	"sissi-billing/data/request"
	"sissi-billing/entity"
	"sissi-billing/repository"
)

func TestTvBackground(t *testing.T) {
	e := newTestEnv(t)
	ctx := e.ctx
	rt := NewRealtimeService(e.hub, e.stations, repository.NewDeviceRepository(e.db), repository.NewSettingRepository(e.db),
		repository.NewPricingRepository(e.db), repository.NewProductRepository(e.db))
	tid := entity.DefaultTenantID
	tv := entity.Device{TenantId: &tid}
	state := func() (id string, dim int, version int64) {
		t.Helper()
		st, err := rt.DeviceState(ctx, tv)
		if err != nil {
			t.Fatal(err)
		}
		return st.TvBackground.Id, st.TvBackground.Dim, st.TvBackground.ImageVersion
	}

	// Bawaan: animasi, tanpa gambar.
	if id, _, _ := state(); id != "" {
		t.Fatalf("bawaan = %q", id)
	}
	got, err := e.catalog.GetTvBackground(ctx)
	if err != nil || got.Background != "" || got.Image != "" || len(got.Presets) != len(TvBackgroundPresets) {
		t.Fatalf("get bawaan: %v %+v", err, got)
	}

	wantStatus(t, func() error {
		_, err := e.catalog.SaveTvBackground(ctx, request.TvBackgroundRequest{Background: "hilang", Dim: 30})
		return err
	}(), http.StatusBadRequest, "id tidak dikenal")
	wantStatus(t, func() error {
		_, err := e.catalog.SaveTvBackground(ctx, request.TvBackgroundRequest{Background: entity.TvBackgroundCustom, Dim: 30})
		return err
	}(), http.StatusBadRequest, "custom tanpa gambar")
	// Label PNG tapi isinya HTML.
	wantStatus(t, func() error {
		_, err := e.catalog.SaveTvBackground(ctx, request.TvBackgroundRequest{Background: entity.TvBackgroundCustom,
			Image: "data:image/png;base64,PGh0bWw+PC9odG1sPg=="})
		return err
	}(), http.StatusBadRequest, "bukan gambar")

	// Gambar bawaan.
	if _, err := e.catalog.SaveTvBackground(ctx, request.TvBackgroundRequest{Background: "nebula", Dim: 50}); err != nil {
		t.Fatal(err)
	}
	if id, dim, v := state(); id != "nebula" || dim != 50 || v != 0 {
		t.Fatalf("preset: %q %d %d", id, dim, v)
	}

	// Simpan pengaturan biasa tidak menghapus pilihan background.
	st, err := e.catalog.GetSetting(ctx)
	if err != nil {
		t.Fatal(err)
	}
	if _, err := e.catalog.SaveSetting(ctx, request.SettingRequest{BusinessName: st.BusinessName, WarnBeforeMinutes: 5}); err != nil {
		t.Fatal(err)
	}
	if id, dim, _ := state(); id != "nebula" || dim != 50 {
		t.Fatalf("background hilang setelah simpan pengaturan: %q %d", id, dim)
	}

	// Upload sendiri.
	png := "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII="
	got, err = e.catalog.SaveTvBackground(ctx, request.TvBackgroundRequest{Background: entity.TvBackgroundCustom, Dim: 40, Image: png})
	if err != nil || got.Background != entity.TvBackgroundCustom || got.Image != png || got.ImageUpdatedAt == nil {
		t.Fatalf("upload: %v %+v", err, got)
	}
	id, _, version := state()
	if id != entity.TvBackgroundCustom || version == 0 {
		t.Fatalf("custom: %q %d", id, version)
	}
	img, mime, err := e.catalog.TvImage(ctx)
	if err != nil || mime != "image/png" || len(img) == 0 {
		t.Fatalf("gambar TV: %v %q %d", err, mime, len(img))
	}
	// Pindah ke gambar bawaan lalu kembali ke upload tanpa mengirim ulang gambar.
	if _, err := e.catalog.SaveTvBackground(ctx, request.TvBackgroundRequest{Background: "retro", Dim: 40}); err != nil {
		t.Fatal(err)
	}
	if _, err := e.catalog.SaveTvBackground(ctx, request.TvBackgroundRequest{Background: entity.TvBackgroundCustom, Dim: 40}); err != nil {
		t.Fatalf("kembali ke upload: %v", err)
	}

	// Rental lain tidak melihat gambar ini.
	ctxB, _ := e.register(t, "Rental Bunga", "bunga-bg@example.com", "10.9.0.1")
	if b, err := e.catalog.GetTvBackground(ctxB); err != nil || b.Image != "" || b.Background != "" {
		t.Fatalf("B melihat background A: %v %+v", err, b)
	}
	_, _, err = e.catalog.TvImage(ctxB)
	wantStatus(t, err, http.StatusNotFound, "B mengunduh gambar A")

	// Hapus gambar: TV kembali ke animasi bawaan.
	if got, err = e.catalog.DeleteTvImage(ctx); err != nil || got.Image != "" || got.Background != "" {
		t.Fatalf("hapus: %v %+v", err, got)
	}
	if id, _, _ := state(); id != "" {
		t.Fatalf("setelah hapus: %q", id)
	}

	// Id lama yang sudah tidak ada di aplikasi TV jatuh ke animasi bawaan.
	if _, err := e.db.Exec(ctx, `UPDATE settings SET tv_background='lama' WHERE tenant_id=$1`, tid); err != nil {
		t.Fatal(err)
	}
	if id, _, _ := state(); id != "" {
		t.Fatalf("id tak dikenal: %q", id)
	}
}
