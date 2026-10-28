package realtime

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/google/uuid"
	"github.com/gorilla/websocket"
)

// Siaran ke monitor kasir hanya sampai ke tenant yang dituju.
func TestBroadcastAdminsIsolatedPerTenant(t *testing.T) {
	hub := NewHub()
	tenantA, tenantB := uuid.New(), uuid.New()
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		tid, _ := uuid.Parse(r.URL.Query().Get("tenant"))
		hub.ServeAdmin(w, r, tid, map[string]any{"ok": true})
	}))
	defer srv.Close()
	dial := func(tid uuid.UUID) *websocket.Conn {
		c, _, err := websocket.DefaultDialer.Dial("ws"+strings.TrimPrefix(srv.URL, "http")+"?tenant="+tid.String(), nil)
		if err != nil {
			t.Fatal(err)
		}
		// Lewati pesan hello.
		_ = c.SetReadDeadline(time.Now().Add(2 * time.Second))
		if _, _, err := c.ReadMessage(); err != nil {
			t.Fatal(err)
		}
		return c
	}
	a, b := dial(tenantA), dial(tenantB)
	defer a.Close()
	defer b.Close()

	// Tunggu kedua klien terdaftar di hub.
	deadline := time.Now().Add(2 * time.Second)
	for {
		hub.mu.RLock()
		n := len(hub.admins[tenantA]) + len(hub.admins[tenantB])
		hub.mu.RUnlock()
		if n == 2 || time.Now().After(deadline) {
			break
		}
		time.Sleep(10 * time.Millisecond)
	}

	hub.BroadcastAdmins(tenantA, "station.updated", map[string]string{"name": "TV 01"})
	_ = a.SetReadDeadline(time.Now().Add(2 * time.Second))
	_, msg, err := a.ReadMessage()
	if err != nil || !strings.Contains(string(msg), "station.updated") {
		t.Fatalf("tenant A harus menerima siarannya: %s %v", msg, err)
	}
	_ = b.SetReadDeadline(time.Now().Add(300 * time.Millisecond))
	if _, msg, err := b.ReadMessage(); err == nil {
		t.Fatalf("tenant B tidak boleh menerima siaran tenant A: %s", msg)
	}

	// Tanpa tenant: tidak ada yang menerima, dan koneksi tanpa tenant ditolak.
	hub.BroadcastAdmins(uuid.Nil, "x", nil)
	if _, _, err := websocket.DefaultDialer.Dial("ws"+strings.TrimPrefix(srv.URL, "http"), nil); err == nil {
		t.Fatal("monitor kasir tanpa tenant harus ditolak")
	}
}
