package entity

import (
	"encoding/json"
	"time"

	"github.com/google/uuid"
)

// Mode sinkron tenant (kolom tenants.sync_mode).
const (
	SyncModeNone = "none"
	// SyncModeMirror: rental di cloud adalah salinan read-only dari server
	// lokal di rental itu. Data hanya berubah lewat /sync/push.
	SyncModeMirror = "mirror"
)

// Operasi di antrean sinkron.
const (
	SyncOpUpsert = "upsert"
	SyncOpDelete = "delete"
	// SyncOpReset: hapus semua data rental di cloud (sebelum snapshot penuh).
	SyncOpReset = "reset"
)

// SyncTables: tabel data rental yang disalin ke cloud, berurutan induk →
// anak (urutan snapshot penuh). Perangkat TV/PC, panggilan, dan penomoran
// tetap lokal.
var SyncTables = []string{
	"settings", "rate_plans", "rate_rules", "packages", "products", "stations",
	"members", "shifts", "sessions", "session_events", "session_orders", "session_pauses",
	"transactions", "transaction_items", "member_ledger", "bookings", "member_time_ledger",
}

// IsSyncTable: tabel boleh diterima /sync/push.
func IsSyncTable(name string) bool {
	for _, t := range SyncTables {
		if t == name {
			return true
		}
	}
	return false
}

// SyncConfig: konfigurasi server LOKAL (satu baris).
type SyncConfig struct {
	Enabled     bool
	TenantId    *uuid.UUID
	CloudUrl    string
	SyncKey     string
	LastPushAt  *time.Time
	LastError   string
	LastErrorAt *time.Time
	PushedTotal int64
	UpdatedAt   time.Time
}

// SyncUserColumns: kolom yang menunjuk akun pengguna lokal; di cloud dikosongkan.
var SyncUserColumns = map[string][]string{
	"sessions": {"created_by"}, "transactions": {"cashier_id"}, "shifts": {"user_id"},
}

// SyncChange: satu baris antrean (lokal) / satu perubahan yang diterima (cloud).
type SyncChange struct {
	Seq   int64           `json:"seq"`
	Table string          `json:"table"`
	Op    string          `json:"op"`
	RowId string          `json:"row_id"`
	Row   json.RawMessage `json:"row,omitempty"`
}

// SyncLink: kunci sinkron di sisi CLOUD untuk satu rental.
type SyncLink struct {
	TenantId    uuid.UUID
	CreatedBy   string
	CreatedAt   time.Time
	LastPushAt  *time.Time
	LastIp      string
	PushedTotal int64
}
