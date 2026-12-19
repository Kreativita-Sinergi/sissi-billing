package routes

import (
	"encoding/base64"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"
)

// Background layar TV lewat HTTP: hanya pemilik yang boleh mengganti, TV
// yang dipasangkan mengunduh gambar mentahnya, TV tanpa rental tidak bisa.
func TestTvBackgroundRoutes(t *testing.T) {
	e := newHTTPEnv(t)
	owner := e.login("admin", "admin123")
	kasir := e.login("kasir", "kasir123")
	pngB64 := "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII="
	body := map[string]any{"background": "custom", "dim": 40, "image": "data:image/png;base64," + pngB64}

	e.want(http.MethodPut, "/settings/tv-background", kasir.Token, body, http.StatusForbidden, "")
	var bg struct {
		Background string   `json:"background"`
		Image      string   `json:"image"`
		Presets    []string `json:"presets"`
	}
	e.ok(http.MethodPut, "/settings/tv-background", owner.Token, body, &bg)
	if bg.Background != "custom" || bg.Image == "" || len(bg.Presets) == 0 {
		t.Fatalf("simpan: %+v", bg)
	}
	// Kasir boleh melihat (pratinjau di pengaturan).
	e.ok(http.MethodGet, "/settings/tv-background", kasir.Token, nil, &bg)

	register := func() (token, code string) {
		var out struct {
			Token    string `json:"token"`
			PairCode string `json:"pair_code"`
		}
		e.ok(http.MethodPost, "/device/register", "", map[string]string{"model": "tes", "app_version": "1.3.0"}, &out)
		return out.Token, out.PairCode
	}
	image := func(token string) *httptest.ResponseRecorder {
		req := httptest.NewRequest(http.MethodGet, "/api/v1/device/tv-background?v=1", nil)
		req.Header.Set("X-Device-Token", token)
		w := httptest.NewRecorder()
		e.r.ServeHTTP(w, req)
		return w
	}

	loose, _ := register()
	if w := image(loose); w.Code != http.StatusNotFound {
		t.Fatalf("TV tanpa rental: HTTP %d", w.Code)
	}

	token, code := register()
	station := e.uuidOf(`SELECT id FROM stations ORDER BY code LIMIT 1`)
	e.ok(http.MethodPost, "/devices/pair", owner.Token, map[string]any{"pair_code": code, "station_id": station}, nil)

	var state struct {
		TvBackground struct {
			Id           string `json:"id"`
			Dim          int    `json:"dim"`
			ImageVersion int64  `json:"image_version"`
		} `json:"tv_background"`
	}
	req := httptest.NewRequest(http.MethodGet, "/api/v1/device/state", nil)
	req.Header.Set("X-Device-Token", token)
	w := httptest.NewRecorder()
	e.r.ServeHTTP(w, req)
	var res apiResp
	if err := json.Unmarshal(w.Body.Bytes(), &res); err != nil || json.Unmarshal(res.Data, &state) != nil {
		t.Fatalf("state: %v %s", err, w.Body.String())
	}
	if state.TvBackground.Id != "custom" || state.TvBackground.Dim != 40 || state.TvBackground.ImageVersion == 0 {
		t.Fatalf("state TV: %+v", state.TvBackground)
	}

	w = image(token)
	want, _ := base64.StdEncoding.DecodeString(pngB64)
	if w.Code != http.StatusOK || w.Header().Get("Content-Type") != "image/png" || w.Body.String() != string(want) {
		t.Fatalf("gambar TV: HTTP %d %q (%d byte)", w.Code, w.Header().Get("Content-Type"), w.Body.Len())
	}

	e.want(http.MethodDelete, "/settings/tv-background/image", kasir.Token, nil, http.StatusForbidden, "")
	e.ok(http.MethodDelete, "/settings/tv-background/image", owner.Token, nil, nil)
	if w := image(token); w.Code != http.StatusNotFound {
		t.Fatalf("setelah hapus: HTTP %d", w.Code)
	}
}
