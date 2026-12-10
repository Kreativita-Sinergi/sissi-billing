package response

import "time"

// SyncStatusResponse: GET /sync/status — dua sisi sekaligus.
//
//   - local: server ini (di rental) mengirim datanya ke cloud.
//   - cloud: rental ini di server cloud menerima data dari server lokal.
type SyncStatusResponse struct {
	Local SyncLocalStatus `json:"local"`
	Cloud SyncCloudStatus `json:"cloud"`
}

type SyncLocalStatus struct {
	Enabled     bool       `json:"enabled"`
	CloudUrl    string     `json:"cloud_url"`
	Pending     int64      `json:"pending"`
	PushedTotal int64      `json:"pushed_total"`
	LastPushAt  *time.Time `json:"last_push_at"`
	LastError   string     `json:"last_error"`
	LastErrorAt *time.Time `json:"last_error_at"`
	// Online: kiriman terakhir berhasil dan tidak ada galat sesudahnya.
	Online bool `json:"online"`
}

type SyncCloudStatus struct {
	// Linked: sudah ada kunci sinkron untuk rental ini.
	Linked bool `json:"linked"`
	// Mirror: rental ini sudah menerima data dari server lokal (read-only).
	Mirror      bool       `json:"mirror"`
	CreatedAt   *time.Time `json:"created_at"`
	CreatedBy   string     `json:"created_by"`
	LastPushAt  *time.Time `json:"last_push_at"`
	LastIp      string     `json:"last_ip"`
	PushedTotal int64      `json:"pushed_total"`
}

// SyncKeyResponse: kunci sinkron, hanya tampil sekali saat dibuat.
type SyncKeyResponse struct {
	SyncKey string `json:"sync_key"`
}

// SyncPushResponse: jawaban cloud untuk satu kiriman.
type SyncPushResponse struct {
	// Accepted: seq yang sudah diterapkan (atau sengaja dilewati) — boleh
	// dibuang dari antrean lokal.
	Accepted   []int64 `json:"accepted"`
	Skipped    int     `json:"skipped"`
	TenantName string  `json:"tenant_name"`
}

// SyncPingResponse: cek kunci sebelum menyambungkan server lokal.
type SyncPingResponse struct {
	TenantName string `json:"tenant_name"`
}
