package routes

import (
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/seeder"

	"github.com/google/uuid"
)

// Tes HTTP fitur Admin Sissi lanjutan: langganan, bantuan pemilik,
// pengumuman, pengaturan platform, tim admin, dan log aktivitas.

const adminTestPassword = "admin-sissi-kuat-1"

// newAdmin membuat akun Admin Sissi di tenant platform lalu login.
func (e *httpEnv) newAdmin(username string) loginOut {
	e.t.Helper()
	if _, err := seeder.CreatePlatformAdmin(context.Background(), e.db, username, "Admin "+username, false, adminTestPassword); err != nil {
		e.t.Fatal(err)
	}
	return e.login(username, adminTestPassword)
}

// registerRental mendaftarkan rental baru (IP berbeda per rental supaya
// tidak kena batas pendaftaran).
func (e *httpEnv) registerRental(business, email, ip string) loginOut {
	e.t.Helper()
	code, res := e.do(http.MethodPost, "/auth/register", "", map[string]string{
		"business_name": business, "name": "Pemilik " + business, "email": email, "phone": "0812-3456-7890", "password": "rahasia-kuat-1",
	}, ip)
	if code != http.StatusCreated {
		e.t.Fatalf("register %s: %d %s", email, code, res.Message)
	}
	var out loginOut
	_ = json.Unmarshal(res.Data, &out)
	return out
}

func (e *httpEnv) exec(query string, args ...any) {
	e.t.Helper()
	if _, err := e.db.Exec(context.Background(), query, args...); err != nil {
		e.t.Fatalf("%s: %v", query, err)
	}
}

// auditCount: jumlah entri log aktivitas untuk aksi (dan rental) itu.
func (e *httpEnv) auditCount(action string, tenant *uuid.UUID) int {
	e.t.Helper()
	if tenant == nil {
		return e.count(`SELECT COUNT(*) FROM admin_audit_log WHERE action=$1 AND tenant_id IS NULL`, action)
	}
	return e.count(`SELECT COUNT(*) FROM admin_audit_log WHERE action=$1 AND tenant_id=$2`, action, *tenant)
}

type adminTenantOut struct {
	Id           uuid.UUID  `json:"id"`
	Name         string     `json:"name"`
	Status       string     `json:"status"`
	Access       string     `json:"access"`
	Plan         string     `json:"plan"`
	PaidUntil    *time.Time `json:"paid_until"`
	TrialEndsAt  *time.Time `json:"trial_ends_at"`
	EndsAt       *time.Time `json:"ends_at"`
	TrialExpired bool       `json:"trial_expired"`
}

type paymentOut struct {
	Id          uuid.UUID `json:"id"`
	Amount      int64     `json:"amount"`
	Months      int       `json:"months"`
	Plan        string    `json:"plan"`
	Method      string    `json:"method"`
	PeriodStart time.Time `json:"period_start"`
	PeriodEnd   time.Time `json:"period_end"`
	RecordedBy  string    `json:"recorded_by"`
}

type paymentResult struct {
	Payment *paymentOut    `json:"payment"`
	Tenant  adminTenantOut `json:"tenant"`
}

func near(a, b time.Time, tol time.Duration) bool {
	d := a.Sub(b)
	return d < tol && d > -tol
}

func TestAdminSubscriptions(t *testing.T) {
	e := newHTTPEnv(t)
	adm := e.newAdmin("sissi-admin")
	budi := e.registerRental("Rental Budi", "budi@example.com", "10.2.0.1")
	tid := budi.Tenant.Id
	base := "/admin/tenants/" + tid.String()

	if budi.Tenant.IsPlatform || budi.Tenant.Status != entity.TenantTrial {
		t.Fatalf("rental baru: %+v", budi.Tenant)
	}
	var me struct {
		Tenant struct {
			Access    string     `json:"access"`
			PaidUntil *time.Time `json:"paid_until"`
			Plan      string     `json:"plan"`
		} `json:"tenant"`
	}
	e.ok(http.MethodGet, "/auth/me", budi.Token, nil, &me)
	if me.Tenant.Access != entity.AccessTrial || me.Tenant.PaidUntil != nil || me.Tenant.Plan != "" {
		t.Fatalf("tenant rental baru: %+v", me.Tenant)
	}

	// ── Validasi ───────────────────────────────────────────────────────
	for _, bad := range []map[string]any{
		{"amount": 100000, "months": 0, "method": "cash"},
		{"amount": 100000, "months": 37, "method": "cash"},
		{"amount": -1, "months": 1, "method": "cash"},
		{"amount": 100000, "months": 1, "method": "bitcoin"},
		{"amount": 100000, "months": 1, "method": "cash", "paid_at": time.Now().Add(72 * time.Hour).Format(time.RFC3339)},
		{"amount": 100000, "months": 1, "method": "cash", "plan": strings.Repeat("x", 51)},
	} {
		e.want(http.MethodPost, base+"/payments", adm.Token, bad, http.StatusBadRequest, "BAD_REQUEST")
	}
	e.want(http.MethodPost, "/admin/tenants/"+entity.PlatformTenantID.String()+"/payments", adm.Token,
		map[string]any{"amount": 1, "months": 1, "method": "cash"}, http.StatusNotFound, "NOT_FOUND")
	e.want(http.MethodPost, "/admin/tenants/"+uuid.NewString()+"/payments", adm.Token,
		map[string]any{"amount": 1, "months": 1, "method": "cash"}, http.StatusNotFound, "NOT_FOUND")
	if n := e.count(`SELECT COUNT(*) FROM subscription_payments`); n != 0 {
		t.Fatalf("pembayaran tidak valid tidak boleh tersimpan: %d", n)
	}

	// ── Bayar 1 bulan: paid_until = sekarang + 1 bulan, status aktif ───
	before := time.Now()
	var first paymentResult
	e.ok(http.MethodPost, base+"/payments", adm.Token, map[string]any{"amount": 150000, "months": 1, "method": "transfer", "note": "BCA"}, &first)
	if first.Payment == nil || first.Payment.Plan != "Bulanan" || first.Payment.RecordedBy != "Admin sissi-admin" {
		t.Fatalf("pembayaran pertama: %+v", first.Payment)
	}
	if first.Tenant.Status != entity.TenantActive || first.Tenant.Access != entity.AccessActive || first.Tenant.Plan != "Bulanan" ||
		first.Tenant.PaidUntil == nil || !near(*first.Tenant.PaidUntil, helper.AddMonths(before, 1), 5*time.Second) ||
		first.Tenant.EndsAt == nil || !first.Tenant.EndsAt.Equal(*first.Tenant.PaidUntil) {
		t.Fatalf("rental setelah bayar 1 bulan: %+v", first.Tenant)
	}
	// ── Bayar 12 bulan "Tahunan": diperpanjang dari paid_until (masih berjalan) ─
	var second paymentResult
	e.ok(http.MethodPost, base+"/payments", adm.Token, map[string]any{
		"amount": 1500000, "months": 12, "plan": "Tahunan Promo", "method": "qris", "paid_at": time.Now().Add(-24 * time.Hour).Format(time.RFC3339),
	}, &second)
	if want := helper.AddMonths(*first.Tenant.PaidUntil, 12); second.Tenant.PaidUntil == nil || !second.Tenant.PaidUntil.Equal(want) ||
		!second.Payment.PeriodStart.Equal(*first.Tenant.PaidUntil) || second.Tenant.Plan != "Tahunan Promo" {
		t.Fatalf("pembayaran kedua: paid_until %v, ingin %v (%+v)", second.Tenant.PaidUntil, want, second.Payment)
	}
	var payments []paymentOut
	e.ok(http.MethodGet, base+"/payments", adm.Token, nil, &payments)
	if len(payments) != 2 || payments[0].Id != second.Payment.Id || payments[1].Id != first.Payment.Id {
		t.Fatalf("riwayat (terbaru dulu): %+v", payments)
	}
	e.ok(http.MethodGet, "/auth/me", budi.Token, nil, &me)
	if me.Tenant.Access != entity.AccessActive || me.Tenant.PaidUntil == nil || !me.Tenant.PaidUntil.Equal(*second.Tenant.PaidUntil) {
		t.Fatalf("/auth/me setelah bayar: %+v", me.Tenant)
	}
	var list tenantList
	var summary struct {
		Summary struct {
			Active, Subscribed, Trial int
			SubscriptionExpired       int `json:"subscription_expired"`
		} `json:"summary"`
	}
	e.ok(http.MethodGet, "/admin/tenants", adm.Token, nil, &summary)
	if summary.Summary.Subscribed != 1 || summary.Summary.Active != 2 || summary.Summary.Trial != 0 {
		t.Fatalf("ringkasan setelah bayar: %+v", summary.Summary)
	}

	// ── Hapus pembayaran pertama: masa dihitung ulang dari yang tersisa ─
	var del paymentResult
	e.ok(http.MethodDelete, base+"/payments/"+first.Payment.Id.String(), adm.Token, nil, &del)
	if del.Tenant.PaidUntil == nil || !near(*del.Tenant.PaidUntil, helper.AddMonths(time.Now(), 12), time.Minute) ||
		del.Tenant.Status != entity.TenantActive || del.Tenant.Plan != "Tahunan Promo" {
		t.Fatalf("setelah hapus pembayaran pertama: %+v", del.Tenant)
	}
	var startDB, endDB time.Time
	var prev string
	if err := e.db.QueryRow(context.Background(), `SELECT period_start, period_end, prev_status FROM subscription_payments WHERE id=$1`,
		second.Payment.Id).Scan(&startDB, &endDB, &prev); err != nil || !endDB.Equal(*del.Tenant.PaidUntil) || prev != entity.TenantTrial {
		t.Fatalf("masa pembayaran tersisa harus dihitung ulang: %v %v %q %v", startDB, endDB, prev, err)
	}
	e.want(http.MethodDelete, base+"/payments/"+first.Payment.Id.String(), adm.Token, nil, http.StatusNotFound, "NOT_FOUND")

	// Pembayaran rental lain tidak bisa dihapus lewat rental ini.
	other := e.registerRental("Rental Lain", "lain@example.com", "10.2.0.2")
	e.want(http.MethodDelete, "/admin/tenants/"+other.Tenant.Id.String()+"/payments/"+second.Payment.Id.String(), adm.Token, nil,
		http.StatusNotFound, "NOT_FOUND")

	// ── Langganan habis: akses subscription_expired ────────────────────
	e.exec(`UPDATE tenants SET paid_until = NOW() - INTERVAL '1 day' WHERE id=$1`, tid)
	var expired adminTenantOut
	e.ok(http.MethodGet, base, adm.Token, nil, &expired)
	if expired.Access != entity.AccessSubscriptionExpired || expired.Status != entity.TenantActive {
		t.Fatalf("langganan habis: %+v", expired)
	}
	e.ok(http.MethodGet, "/admin/tenants?status=subscription_expired", adm.Token, nil, &list)
	if len(list.Items) != 1 || list.Items[0].Id != tid {
		t.Fatalf("filter subscription_expired: %+v", list.Items)
	}
	e.ok(http.MethodGet, "/admin/tenants?status=active", adm.Token, nil, &list)
	if _, ok := find(list, tid); ok {
		t.Fatal("langganan habis tidak termasuk filter active")
	}
	// Bayar lagi setelah habis: dihitung dari sekarang.
	var renew paymentResult
	e.ok(http.MethodPost, base+"/payments", adm.Token, map[string]any{"amount": 150000, "months": 3, "method": "cash"}, &renew)
	if renew.Tenant.Access != entity.AccessActive || !near(*renew.Tenant.PaidUntil, helper.AddMonths(time.Now(), 3), time.Minute) ||
		renew.Payment.Plan != "3 bulan" {
		t.Fatalf("perpanjang setelah habis: %+v %+v", renew.Tenant, renew.Payment)
	}

	// ── Hapus semua pembayaran: kembali ke status sebelum bayar (trial) ─
	e.ok(http.MethodDelete, base+"/payments/"+second.Payment.Id.String(), adm.Token, nil, &del)
	e.ok(http.MethodDelete, base+"/payments/"+renew.Payment.Id.String(), adm.Token, nil, &del)
	if del.Tenant.Status != entity.TenantTrial || del.Tenant.PaidUntil != nil || del.Tenant.Plan != "" || del.Tenant.TrialEndsAt == nil {
		t.Fatalf("setelah semua pembayaran dihapus: %+v", del.Tenant)
	}
	// Rental yang sedang nonaktif tetap nonaktif walau pembayarannya dihapus.
	e.ok(http.MethodPost, base+"/payments", adm.Token, map[string]any{"amount": 1, "months": 1, "method": "cash"}, &renew)
	e.ok(http.MethodPatch, base, adm.Token, map[string]any{"status": "suspended"}, nil)
	e.ok(http.MethodDelete, base+"/payments/"+renew.Payment.Id.String(), adm.Token, nil, &del)
	if del.Tenant.Status != entity.TenantSuspended || del.Tenant.Access != entity.AccessSuspended {
		t.Fatalf("rental nonaktif harus tetap nonaktif: %+v", del.Tenant)
	}

	if e.auditCount("payment.create", &tid) != 4 || e.auditCount("payment.delete", &tid) != 4 || e.auditCount("tenant.status", &tid) != 1 {
		t.Fatalf("log pembayaran: create %d delete %d status %d", e.auditCount("payment.create", &tid),
			e.auditCount("payment.delete", &tid), e.auditCount("tenant.status", &tid))
	}
}

func TestExpiryEnforcement(t *testing.T) {
	e := newHTTPEnv(t)
	adm := e.newAdmin("sissi-admin")
	budi := e.registerRental("Rental Budi", "budi@example.com", "10.3.0.1")
	tid := budi.Tenant.Id
	plan := e.uuidOf(`SELECT id FROM rate_plans WHERE tenant_id=$1 AND console_type='PS4'`, tid)
	station := func(code string) map[string]any {
		return map[string]any{"code": code, "name": "PS " + code, "console_type": "PS4", "rate_plan_id": plan}
	}

	// Trial habis, pemblokiran mati (bawaan): rental tetap bisa bekerja.
	e.exec(`UPDATE tenants SET trial_ends_at = NOW() - INTERVAL '1 hour' WHERE id=$1`, tid)
	e.ok(http.MethodPost, "/stations", budi.Token, station("A1"), nil)

	var settings struct {
		EnforceExpiry      bool `json:"enforce_expiry"`
		EnforceEnvOverride bool `json:"enforce_env_override"`
	}
	e.ok(http.MethodPut, "/admin/settings", adm.Token, map[string]any{"enforce_expiry": true}, &settings)
	if !settings.EnforceExpiry || settings.EnforceEnvOverride {
		t.Fatalf("pengaturan: %+v", settings)
	}
	// Menyala: perubahan data → 402, membaca tetap boleh, login tetap boleh.
	e.want(http.MethodPost, "/stations", budi.Token, station("A2"), http.StatusPaymentRequired, "TRIAL_EXPIRED")
	e.ok(http.MethodGet, "/stations", budi.Token, nil, nil)
	e.ok(http.MethodGet, "/auth/me", budi.Token, nil, nil)
	e.login("budi@example.com", "rahasia-kuat-1")

	// Langganan habis → SUBSCRIPTION_EXPIRED.
	e.exec(`UPDATE tenants SET status='active', paid_until = NOW() - INTERVAL '1 hour' WHERE id=$1`, tid)
	e.want(http.MethodPost, "/stations", budi.Token, station("A2"), http.StatusPaymentRequired, "SUBSCRIPTION_EXPIRED")
	// Bayar langganan: langsung boleh lagi.
	e.ok(http.MethodPost, "/admin/tenants/"+tid.String()+"/payments", adm.Token, map[string]any{"amount": 100000, "months": 1, "method": "cash"}, nil)
	e.ok(http.MethodPost, "/stations", budi.Token, station("A2"), nil)
	// Rental lain (rental bawaan, aktif tanpa batas) tidak terpengaruh.
	owner := e.login("admin", "admin123")
	e.ok(http.MethodPut, "/settings", owner.Token, map[string]any{"business_name": "Sissi Game Center"}, nil)

	// Dimatikan lagi: rental yang habis kembali bisa bekerja.
	e.exec(`UPDATE tenants SET paid_until = NOW() - INTERVAL '1 hour' WHERE id=$1`, tid)
	e.ok(http.MethodPut, "/admin/settings", adm.Token, map[string]any{"enforce_expiry": false}, nil)
	e.ok(http.MethodPost, "/stations", budi.Token, station("A3"), nil)

	// Env TRIAL_ENFORCE=true memaksa menyala.
	t.Setenv("TRIAL_ENFORCE", "true")
	e.want(http.MethodPost, "/stations", budi.Token, station("A4"), http.StatusPaymentRequired, "SUBSCRIPTION_EXPIRED")
	e.ok(http.MethodGet, "/admin/settings", adm.Token, nil, &settings)
	if settings.EnforceExpiry || !settings.EnforceEnvOverride {
		t.Fatalf("env override: %+v", settings)
	}
	if e.auditCount("settings.update", nil) != 2 {
		t.Fatalf("log pengaturan: %d", e.auditCount("settings.update", nil))
	}
}

func TestOwnerSupport(t *testing.T) {
	e := newHTTPEnv(t)
	adm := e.newAdmin("sissi-admin")
	budi := e.registerRental("Rental Budi", "budi@example.com", "10.4.0.1")
	tid := budi.Tenant.Id
	base := "/admin/tenants/" + tid.String()
	e.ok(http.MethodPost, "/users", budi.Token, map[string]any{"name": "Kasir Budi", "username": "kasirbudi", "password": "kasir-budi-1", "role": "kasir"}, nil)
	kasirID := e.uuidOf(`SELECT id FROM users WHERE username='kasirbudi'`)
	plan := e.uuidOf(`SELECT id FROM rate_plans WHERE tenant_id=$1 AND console_type='PS4'`, tid)
	e.ok(http.MethodPost, "/stations", budi.Token, map[string]any{"code": "B01", "name": "PS Budi", "console_type": "PS4", "rate_plan_id": plan}, nil)
	e.ok(http.MethodPost, "/stations", budi.Token, map[string]any{"code": "B02", "name": "PS Rusak", "console_type": "PS4", "rate_plan_id": plan, "is_active": false}, nil)
	station := e.uuidOf(`SELECT id FROM stations WHERE tenant_id=$1 AND code='B01'`, tid)
	e.exec(`INSERT INTO devices (tenant_id, name, token_hash, station_id, model, app_version, last_seen_at, paired_at)
		VALUES ($1, 'TV Depan', 'hash-tv-budi', $2, 'Mi Box S', '1.4.0', NOW(), NOW())`, tid, station)
	e.ok(http.MethodPost, "/stations/"+station.String()+"/start", budi.Token, map[string]any{"billing_mode": "open"}, nil)

	// ── Detail: stasiun & TV (hanya baca) ─────────────────────────────
	var detail struct {
		Users []struct {
			Id                 uuid.UUID `json:"id"`
			Username           string    `json:"username"`
			MustChangePassword bool      `json:"must_change_password"`
		} `json:"users"`
		Stations []struct {
			Code, Name, Status string
			ConsoleType        string `json:"console_type"`
		} `json:"stations"`
		Devices []struct {
			Name, Model string
			AppVersion  string `json:"app_version"`
			Online      bool   `json:"online"`
			StationName string `json:"station_name"`
			LastSeenAt  *time.Time
		} `json:"devices"`
	}
	e.ok(http.MethodGet, base, adm.Token, nil, &detail)
	if len(detail.Users) != 2 || len(detail.Stations) != 2 || detail.Stations[0].Status != "running" || detail.Stations[1].Status != "maintenance" ||
		detail.Stations[0].ConsoleType != "PS4" {
		t.Fatalf("detail stasiun: %+v", detail.Stations)
	}
	if len(detail.Devices) != 1 || detail.Devices[0].Model != "Mi Box S" || detail.Devices[0].AppVersion != "1.4.0" ||
		detail.Devices[0].StationName != "PS Budi" || detail.Devices[0].Online {
		t.Fatalf("detail TV: %+v", detail.Devices)
	}

	// ── Reset password: password sementara sekali tampil + wajib ganti ─
	var reset struct {
		User struct {
			Username           string `json:"username"`
			MustChangePassword bool   `json:"must_change_password"`
		} `json:"user"`
		Password string `json:"password"`
	}
	e.ok(http.MethodPost, base+"/users/"+kasirID.String()+"/reset-password", adm.Token, nil, &reset)
	if len(reset.Password) != 10 || reset.User.Username != "kasirbudi" || !reset.User.MustChangePassword {
		t.Fatalf("reset password: user %+v, panjang password %d", reset.User, len(reset.Password))
	}
	e.want(http.MethodPost, "/auth/login", "", map[string]string{"username": "kasirbudi", "password": "kasir-budi-1"}, http.StatusUnauthorized, "UNAUTHORIZED")
	kasir := e.login("kasirbudi", reset.Password)
	if !kasir.MustChangePassword {
		t.Fatal("login dengan password sementara harus wajib ganti password")
	}
	e.want(http.MethodPost, "/auth/change-password", kasir.Token,
		map[string]string{"old_password": reset.Password, "new_password": reset.Password}, http.StatusBadRequest, "BAD_REQUEST")
	e.ok(http.MethodPost, "/auth/change-password", kasir.Token, map[string]string{"old_password": reset.Password, "new_password": "kasir-baru-123"}, nil)
	if again := e.login("kasirbudi", "kasir-baru-123"); again.MustChangePassword {
		t.Fatal("setelah ganti password, must_change_password harus hilang")
	}
	if strings.Contains(e.rawAudit(), reset.Password) {
		t.Fatal("password sementara tidak boleh tercatat di log")
	}

	// ── Nonaktifkan akun: login & token lama ditolak ──────────────────
	var u struct {
		IsActive bool `json:"is_active"`
	}
	e.ok(http.MethodPatch, base+"/users/"+kasirID.String(), adm.Token, map[string]any{"is_active": false}, &u)
	if u.IsActive {
		t.Fatal("akun harus nonaktif")
	}
	e.want(http.MethodPost, "/auth/login", "", map[string]string{"username": "kasirbudi", "password": "kasir-baru-123"}, http.StatusForbidden, "FORBIDDEN")
	e.want(http.MethodGet, "/stations", kasir.Token, nil, http.StatusUnauthorized, "UNAUTHORIZED")
	e.ok(http.MethodPatch, base+"/users/"+kasirID.String(), adm.Token, map[string]any{"is_active": true}, &u)
	e.login("kasirbudi", "kasir-baru-123")
	e.want(http.MethodPatch, base+"/users/"+kasirID.String(), adm.Token, map[string]any{}, http.StatusBadRequest, "BAD_REQUEST")

	// Akun milik rental lain / tenant platform lewat jalur rental ini → 404.
	ownerA := e.uuidOf(`SELECT id FROM users WHERE username='admin'`)
	e.want(http.MethodPost, base+"/users/"+ownerA.String()+"/reset-password", adm.Token, nil, http.StatusNotFound, "NOT_FOUND")
	e.want(http.MethodPatch, base+"/users/"+ownerA.String(), adm.Token, map[string]any{"is_active": false}, http.StatusNotFound, "NOT_FOUND")
	platform := "/admin/tenants/" + entity.PlatformTenantID.String()
	e.want(http.MethodPost, platform+"/users/"+adm.User.Id.String()+"/reset-password", adm.Token, nil, http.StatusNotFound, "NOT_FOUND")
	e.login("admin", "admin123")

	// ── Catatan internal: per rental, terbaru dulu ────────────────────
	type note struct {
		Id     uuid.UUID `json:"id"`
		Body   string    `json:"body"`
		Author string    `json:"author"`
	}
	var n1, n2, nA note
	e.ok(http.MethodPost, base+"/notes", adm.Token, map[string]any{"body": "  Minta demo TV hari Senin  "}, &n1)
	e.ok(http.MethodPost, base+"/notes", adm.Token, map[string]any{"body": "Sudah transfer, tunggu bukti"}, &n2)
	e.ok(http.MethodPost, "/admin/tenants/"+entity.DefaultTenantID.String()+"/notes", adm.Token, map[string]any{"body": "Rental bawaan"}, &nA)
	if n1.Body != "Minta demo TV hari Senin" || n1.Author != "Admin sissi-admin" {
		t.Fatalf("catatan: %+v", n1)
	}
	var notes []note
	e.ok(http.MethodGet, base+"/notes", adm.Token, nil, &notes)
	if len(notes) != 2 || notes[0].Id != n2.Id || notes[1].Id != n1.Id {
		t.Fatalf("catatan rental B (terbaru dulu, tanpa catatan rental lain): %+v", notes)
	}
	e.want(http.MethodPost, base+"/notes", adm.Token, map[string]any{"body": "   "}, http.StatusBadRequest, "BAD_REQUEST")
	e.want(http.MethodPost, base+"/notes", adm.Token, map[string]any{"body": strings.Repeat("a", 2001)}, http.StatusBadRequest, "BAD_REQUEST")
	e.want(http.MethodPost, platform+"/notes", adm.Token, map[string]any{"body": "x"}, http.StatusNotFound, "NOT_FOUND")
	// Catatan rental lain tidak bisa dihapus lewat rental ini.
	e.want(http.MethodDelete, base+"/notes/"+nA.Id.String(), adm.Token, nil, http.StatusNotFound, "NOT_FOUND")
	e.ok(http.MethodDelete, base+"/notes/"+n1.Id.String(), adm.Token, nil, nil)
	e.ok(http.MethodGet, base+"/notes", adm.Token, nil, &notes)
	if len(notes) != 1 || notes[0].Id != n2.Id {
		t.Fatalf("setelah hapus: %+v", notes)
	}
	e.ok(http.MethodGet, "/admin/tenants/"+entity.DefaultTenantID.String()+"/notes", adm.Token, nil, &notes)
	if len(notes) != 1 || notes[0].Id != nA.Id {
		t.Fatalf("catatan rental bawaan: %+v", notes)
	}

	for action, want := range map[string]int{
		"user.reset_password": 1, "user.deactivate": 1, "user.activate": 1, "note.create": 2, "note.delete": 1,
	} {
		if got := e.auditCount(action, &tid); got != want {
			t.Errorf("log %s: %d, ingin %d", action, got, want)
		}
	}
}

// rawAudit: seluruh isi log aktivitas sebagai teks (untuk memastikan tidak
// ada password yang tercatat).
func (e *httpEnv) rawAudit() string {
	e.t.Helper()
	var s string
	if err := e.db.QueryRow(context.Background(), `SELECT COALESCE(string_agg(actor_name || action || target || detail::text, '|'), '')
		FROM admin_audit_log`).Scan(&s); err != nil {
		e.t.Fatal(err)
	}
	return s
}

func TestAnnouncementsAndPublicConfig(t *testing.T) {
	e := newHTTPEnv(t)
	adm := e.newAdmin("sissi-admin")
	owner := e.login("admin", "admin123")
	kasir := e.login("kasir", "kasir123")
	now := time.Now()

	type ann struct {
		Id     uuid.UUID `json:"id"`
		Title  string    `json:"title"`
		Level  string    `json:"level"`
		State  string    `json:"state"`
		EndsAt *time.Time
	}
	create := func(body map[string]any) ann {
		var a ann
		e.ok(http.MethodPost, "/admin/announcements", adm.Token, body, &a)
		return a
	}
	live := create(map[string]any{"title": "Pemeliharaan server", "body": "Malam ini 23.00", "level": "warning"})
	future := create(map[string]any{"title": "Fitur baru", "starts_at": now.Add(48 * time.Hour).Format(time.RFC3339)})
	ended := create(map[string]any{"title": "Promo lama", "starts_at": now.Add(-72 * time.Hour).Format(time.RFC3339),
		"ends_at": now.Add(-time.Hour).Format(time.RFC3339)})
	off := create(map[string]any{"title": "Draf", "is_active": false})
	windowed := create(map[string]any{"title": "Promo akhir bulan", "level": "danger",
		"starts_at": now.Add(-time.Hour).Format(time.RFC3339), "ends_at": now.Add(time.Hour).Format(time.RFC3339)})
	if live.State != "active" || live.Level != "warning" || future.State != "scheduled" || ended.State != "ended" || off.State != "inactive" ||
		windowed.State != "active" {
		t.Fatalf("state: %s %s %s %s %s", live.State, future.State, ended.State, off.State, windowed.State)
	}
	for _, bad := range []map[string]any{
		{"title": ""},
		{"title": "x", "level": "merah"},
		{"title": strings.Repeat("x", 121)},
		{"title": "x", "starts_at": now.Format(time.RFC3339), "ends_at": now.Add(-time.Minute).Format(time.RFC3339)},
	} {
		e.want(http.MethodPost, "/admin/announcements", adm.Token, bad, http.StatusBadRequest, "BAD_REQUEST")
	}

	// Rental (pemilik & kasir) hanya melihat yang aktif & sedang tayang.
	ids := func(token string) []uuid.UUID {
		var items []ann
		e.ok(http.MethodGet, "/announcements", token, nil, &items)
		out := []uuid.UUID{}
		for _, a := range items {
			out = append(out, a.Id)
		}
		return out
	}
	for _, tok := range []string{owner.Token, kasir.Token} {
		if got := ids(tok); len(got) != 2 || got[0] != live.Id || got[1] != windowed.Id {
			t.Fatalf("pengumuman tayang: %v (ingin %s, %s)", got, live.Id, windowed.Id)
		}
	}
	// Akun platform bukan rental: tidak menerima pengumuman rental.
	e.want(http.MethodGet, "/announcements", adm.Token, nil, http.StatusForbidden, "PLATFORM_ACCOUNT")
	e.want(http.MethodGet, "/announcements", "", nil, http.StatusUnauthorized, "UNAUTHORIZED")

	// Dimatikan → hilang; dijadwalkan dimajukan → tampil.
	var upd ann
	e.ok(http.MethodPut, "/admin/announcements/"+live.Id.String(), adm.Token, map[string]any{"title": "Pemeliharaan server", "level": "warning", "is_active": false}, &upd)
	if upd.State != "inactive" {
		t.Fatalf("ubah: %+v", upd)
	}
	e.ok(http.MethodPut, "/admin/announcements/"+future.Id.String(), adm.Token, map[string]any{"title": "Fitur baru", "starts_at": now.Add(-time.Minute).Format(time.RFC3339)}, &upd)
	if got := ids(owner.Token); len(got) != 2 || got[0] != future.Id {
		t.Fatalf("setelah diubah: %v", got)
	}
	e.ok(http.MethodDelete, "/admin/announcements/"+ended.Id.String(), adm.Token, nil, nil)
	e.want(http.MethodDelete, "/admin/announcements/"+ended.Id.String(), adm.Token, nil, http.StatusNotFound, "NOT_FOUND")
	e.want(http.MethodPut, "/admin/announcements/"+uuid.NewString(), adm.Token, map[string]any{"title": "x"}, http.StatusNotFound, "NOT_FOUND")
	var all []ann
	e.ok(http.MethodGet, "/admin/announcements", adm.Token, nil, &all)
	if len(all) != 4 {
		t.Fatalf("daftar admin: %d", len(all))
	}
	if e.auditCount("announcement.create", nil) != 5 || e.auditCount("announcement.update", nil) != 2 || e.auditCount("announcement.delete", nil) != 1 {
		t.Fatal("log pengumuman tidak lengkap")
	}

	// ── Konfigurasi publik ────────────────────────────────────────────
	type publicCfg struct {
		ContactWhatsapp string `json:"contact_whatsapp"`
		WhatsappUrl     string `json:"whatsapp_url"`
		ContactEmail    string `json:"contact_email"`
		PricingNote     string `json:"pricing_note"`
		ShowPricing     bool   `json:"show_pricing"`
		TrialDays       int    `json:"trial_days"`
	}
	publicGet := func() (publicCfg, string) {
		req := httptest.NewRequest(http.MethodGet, "/api/v1/public/config", nil)
		w := httptest.NewRecorder()
		e.r.ServeHTTP(w, req)
		var body struct {
			Data publicCfg `json:"data"`
		}
		if w.Code != http.StatusOK || json.Unmarshal(w.Body.Bytes(), &body) != nil {
			t.Fatalf("public config: %d %s", w.Code, w.Body.String())
		}
		return body.Data, w.Header().Get("Cache-Control")
	}
	cfg, cache := publicGet()
	if cfg.TrialDays != 14 || cfg.WhatsappUrl != "" || cfg.ShowPricing || !strings.Contains(cache, "max-age=300") {
		t.Fatalf("public config bawaan: %+v (%s)", cfg, cache)
	}
	for _, bad := range []map[string]any{
		{"trial_days": 0}, {"trial_days": 400}, {"contact_whatsapp": "12345"}, {"contact_whatsapp": "0812abc"},
		{"contact_email": "bukan-email"}, {"pricing_note": strings.Repeat("x", 1001)},
	} {
		e.want(http.MethodPut, "/admin/settings", adm.Token, bad, http.StatusBadRequest, "BAD_REQUEST")
	}
	e.ok(http.MethodPut, "/admin/settings", adm.Token, map[string]any{
		"trial_days": 30, "contact_whatsapp": "0812-1111-2222", "contact_email": "halo@sissi.id",
		"pricing_note": "Mulai Rp99.000/bulan", "show_pricing": false,
	}, nil)
	// Perubahan langsung terlihat (cache dibuang saat disimpan).
	cfg, _ = publicGet()
	if cfg.TrialDays != 30 || cfg.ContactWhatsapp != "0812-1111-2222" || cfg.WhatsappUrl != "https://wa.me/6281211112222" ||
		cfg.ContactEmail != "halo@sissi.id" || cfg.PricingNote != "" || cfg.ShowPricing {
		t.Fatalf("public config: %+v", cfg)
	}
	e.ok(http.MethodPut, "/admin/settings", adm.Token, map[string]any{"show_pricing": true}, nil)
	if cfg, _ = publicGet(); cfg.PricingNote != "Mulai Rp99.000/bulan" || !cfg.ShowPricing || cfg.TrialDays != 30 {
		t.Fatalf("public config dengan harga: %+v", cfg)
	}
	// Pendaftaran memakai lama trial dari pengaturan.
	reg := e.registerRental("Rental Tiga Puluh", "tiga@example.com", "10.5.0.1")
	if reg.Tenant.DaysLeft == nil || *reg.Tenant.DaysLeft != 30 {
		t.Fatalf("trial rental baru harus 30 hari: %+v", reg.Tenant)
	}
	// Tanpa diatur admin: env TRIAL_DAYS.
	e.exec(`UPDATE platform_settings SET trial_days = NULL`)
	e.ok(http.MethodPut, "/admin/settings", adm.Token, map[string]any{}, nil) // membuang cache
	t.Setenv("TRIAL_DAYS", "21")
	if cfg, _ = publicGet(); cfg.TrialDays != 21 {
		t.Fatalf("trial_days dari env: %d", cfg.TrialDays)
	}
	if e.auditCount("settings.update", nil) != 2 {
		t.Fatalf("log pengaturan: %d (simpan tanpa perubahan tidak dicatat)", e.auditCount("settings.update", nil))
	}
}

func TestAdminTeam(t *testing.T) {
	e := newHTTPEnv(t)
	t.Setenv("PLATFORM_ADMINS", "sissi-admin")
	adm := e.newAdmin("sissi-admin")

	type member struct {
		Id                 uuid.UUID `json:"id"`
		Username           string    `json:"username"`
		IsActive           bool      `json:"is_active"`
		IsSelf             bool      `json:"is_self"`
		MustChangePassword bool      `json:"must_change_password"`
	}
	var created struct {
		User     member `json:"user"`
		Password string `json:"password"`
	}
	e.ok(http.MethodPost, "/admin/team", adm.Token, map[string]any{"name": "Rina Ops", "username": "rina.ops"}, &created)
	if created.User.Username != "rina.ops" || !created.User.MustChangePassword || !created.User.IsActive || len(created.Password) != 12 {
		t.Fatalf("admin baru: %+v (password %d karakter)", created.User, len(created.Password))
	}
	if strings.Contains(e.rawAudit(), created.Password) {
		t.Fatal("password sementara tidak boleh tercatat di log")
	}
	for _, bad := range []map[string]any{{"name": "", "username": "abc"}, {"name": "X", "username": "a b"}, {"name": "X", "username": "ab"}} {
		e.want(http.MethodPost, "/admin/team", adm.Token, bad, http.StatusBadRequest, "BAD_REQUEST")
	}
	// Username yang dipakai rental mana pun ditolak.
	e.want(http.MethodPost, "/admin/team", adm.Token, map[string]any{"name": "X", "username": "KASIR"}, http.StatusConflict, "CONFLICT")

	// Admin baru (tidak tercantum di PLATFORM_ADMINS) tetap Admin Sissi
	// karena berada di tenant platform; login pertama wajib ganti password.
	rina := e.login("rina.ops", created.Password)
	if !rina.MustChangePassword || !rina.User.IsPlatformAdmin || !rina.Tenant.IsPlatform {
		t.Fatalf("login admin baru: %+v", rina)
	}
	e.ok(http.MethodGet, "/admin/tenants", rina.Token, nil, nil)
	e.want(http.MethodGet, "/stations", rina.Token, nil, http.StatusForbidden, "PLATFORM_ACCOUNT")
	e.ok(http.MethodPost, "/auth/change-password", rina.Token, map[string]string{"old_password": created.Password, "new_password": "rina-ops-kuat-1"}, nil)
	rina = e.login("rina.ops", "rina-ops-kuat-1")
	if rina.MustChangePassword {
		t.Fatal("setelah ganti password tidak wajib ganti lagi")
	}

	var team []member
	e.ok(http.MethodGet, "/admin/team", rina.Token, nil, &team)
	if len(team) != 2 {
		t.Fatalf("tim: %+v", team)
	}
	for _, m := range team {
		if m.IsSelf != (m.Username == "rina.ops") {
			t.Fatalf("is_self salah: %+v", m)
		}
	}

	// Tidak boleh menonaktifkan / menghapus / mereset akun sendiri.
	self := "/admin/team/" + adm.User.Id.String()
	e.want(http.MethodPatch, self, adm.Token, map[string]any{"is_active": false}, http.StatusBadRequest, "BAD_REQUEST")
	e.want(http.MethodDelete, self, adm.Token, nil, http.StatusBadRequest, "BAD_REQUEST")
	e.want(http.MethodPost, self+"/reset-password", adm.Token, nil, http.StatusBadRequest, "BAD_REQUEST")
	// Akun rental bukan anggota tim.
	ownerA := e.uuidOf(`SELECT id FROM users WHERE username='admin'`)
	e.want(http.MethodPatch, "/admin/team/"+ownerA.String(), adm.Token, map[string]any{"is_active": false}, http.StatusNotFound, "NOT_FOUND")
	e.want(http.MethodDelete, "/admin/team/"+ownerA.String(), adm.Token, nil, http.StatusNotFound, "NOT_FOUND")

	// Nonaktifkan rina: token & login langsung ditolak.
	var m member
	e.ok(http.MethodPatch, "/admin/team/"+rina.User.Id.String(), adm.Token, map[string]any{"is_active": false}, &m)
	if m.IsActive {
		t.Fatal("rina harus nonaktif")
	}
	e.want(http.MethodGet, "/admin/tenants", rina.Token, nil, http.StatusUnauthorized, "UNAUTHORIZED")
	e.want(http.MethodPost, "/auth/login", "", map[string]string{"username": "rina.ops", "password": "rina-ops-kuat-1"}, http.StatusForbidden, "FORBIDDEN")
	e.ok(http.MethodPatch, "/admin/team/"+rina.User.Id.String(), adm.Token, map[string]any{"is_active": true}, &m)

	// Reset password admin lain → wajib ganti lagi.
	var reset struct {
		Password string `json:"password"`
	}
	e.ok(http.MethodPost, "/admin/team/"+rina.User.Id.String()+"/reset-password", adm.Token, nil, &reset)
	if again := e.login("rina.ops", reset.Password); !again.MustChangePassword {
		t.Fatal("reset password admin harus wajib ganti")
	}
	// Hapus rina; ia tidak bisa login lagi dan tidak tampil di tim.
	e.ok(http.MethodDelete, "/admin/team/"+rina.User.Id.String(), adm.Token, nil, nil)
	e.want(http.MethodPost, "/auth/login", "", map[string]string{"username": "rina.ops", "password": reset.Password}, http.StatusUnauthorized, "UNAUTHORIZED")
	e.ok(http.MethodGet, "/admin/team", adm.Token, nil, &team)
	if len(team) != 1 || !team[0].IsSelf {
		t.Fatalf("tim setelah hapus: %+v", team)
	}
	for action, want := range map[string]int{
		"admin.create": 1, "admin.deactivate": 1, "admin.activate": 1, "admin.reset_password": 1, "admin.delete": 1,
	} {
		if got := e.auditCount(action, nil); got != want {
			t.Errorf("log %s: %d, ingin %d", action, got, want)
		}
	}
}

func TestAdminAuditLogAndDashboard(t *testing.T) {
	e := newHTTPEnv(t)
	adm := e.newAdmin("sissi-admin")
	budi := e.registerRental("Rental Budi", "budi@example.com", "10.6.0.1")
	tid := budi.Tenant.Id
	base := "/admin/tenants/" + tid.String()

	e.ok(http.MethodPatch, base, adm.Token, map[string]any{"name": "Rental Budi Jaya", "extend_trial_days": 7}, nil)
	e.ok(http.MethodPatch, base, adm.Token, map[string]any{"status": "active"}, nil)
	e.ok(http.MethodPatch, base, adm.Token, map[string]any{"status": "active"}, nil) // tanpa perubahan: tidak dicatat
	e.ok(http.MethodPost, base+"/payments", adm.Token, map[string]any{"amount": 250000, "months": 1, "method": "qris"}, nil)
	e.ok(http.MethodPost, base+"/notes", adm.Token, map[string]any{"body": "Follow up"}, nil)
	e.ok(http.MethodPost, "/admin/announcements", adm.Token, map[string]any{"title": "Halo"}, nil)

	type entry struct {
		Action     string         `json:"action"`
		ActorName  string         `json:"actor_name"`
		TenantId   *uuid.UUID     `json:"tenant_id"`
		TenantName string         `json:"tenant_name"`
		Target     string         `json:"target"`
		Detail     map[string]any `json:"detail"`
	}
	type page struct {
		Data       []entry `json:"data"`
		Pagination struct {
			Page, Limit, Total int
			TotalPages         int `json:"total_pages"`
		} `json:"pagination"`
	}
	get := func(query string) page {
		req := httptest.NewRequest(http.MethodGet, "/api/v1/admin/audit"+query, nil)
		req.Header.Set("Authorization", "Bearer "+adm.Token)
		w := httptest.NewRecorder()
		e.r.ServeHTTP(w, req)
		var p page
		if w.Code != http.StatusOK || json.Unmarshal(w.Body.Bytes(), &p) != nil {
			t.Fatalf("audit %s: %d %s", query, w.Code, w.Body.String())
		}
		return p
	}
	all := get("")
	if all.Pagination.Total != 6 || len(all.Data) != 6 || all.Data[0].Action != "announcement.create" {
		t.Fatalf("log: %+v", all)
	}
	actions := map[string]entry{}
	for _, it := range all.Data {
		actions[it.Action] = it
	}
	for _, a := range []string{"tenant.rename", "tenant.trial", "tenant.status", "payment.create", "note.create", "announcement.create"} {
		if _, ok := actions[a]; !ok {
			t.Fatalf("aksi %s tidak tercatat: %+v", a, all.Data)
		}
	}
	if r := actions["tenant.rename"]; r.ActorName != "Admin sissi-admin" || r.TenantId == nil || *r.TenantId != tid ||
		r.TenantName != "Rental Budi Jaya" || r.Detail["from"] != "Rental Budi" || r.Detail["to"] != "Rental Budi Jaya" {
		t.Fatalf("entri rename: %+v", r)
	}
	if s := actions["tenant.status"]; s.Detail["from"] != "trial" || s.Detail["to"] != "active" {
		t.Fatalf("entri status: %+v", s)
	}
	if p := get("?tenant_id=" + tid.String()); p.Pagination.Total != 5 {
		t.Fatalf("filter rental: %d", p.Pagination.Total)
	}
	if p := get("?action=payment.create"); p.Pagination.Total != 1 || p.Data[0].Detail["amount"] != float64(250000) {
		t.Fatalf("filter aksi: %+v", p)
	}
	today := time.Now().In(helper.Location).Format(time.DateOnly)
	yesterday := time.Now().In(helper.Location).AddDate(0, 0, -1).Format(time.DateOnly)
	if p := get("?from=" + today + "&to=" + today); p.Pagination.Total != 6 {
		t.Fatalf("filter tanggal hari ini: %d", p.Pagination.Total)
	}
	if p := get("?to=" + yesterday); p.Pagination.Total != 0 {
		t.Fatalf("filter sampai kemarin: %d", p.Pagination.Total)
	}
	if p := get("?limit=4&page=2"); len(p.Data) != 2 || p.Pagination.TotalPages != 2 || p.Pagination.Page != 2 {
		t.Fatalf("halaman 2: %+v", p.Pagination)
	}
	for _, bad := range []string{"?tenant_id=abc", "?action=hapus.semua", "?from=31-12-2026"} {
		e.want(http.MethodGet, "/admin/audit"+bad, adm.Token, nil, http.StatusBadRequest, "BAD_REQUEST")
	}

	// ── Beranda admin ─────────────────────────────────────────────────
	plan := e.uuidOf(`SELECT id FROM rate_plans WHERE tenant_id=$1 AND console_type='PS4'`, tid)
	pkg := e.uuidOf(`SELECT id FROM packages WHERE tenant_id=$1 AND console_type='PS4' AND duration_minutes=60`, tid)
	e.ok(http.MethodPost, "/stations", budi.Token, map[string]any{"code": "B01", "name": "PS Budi", "console_type": "PS4", "rate_plan_id": plan}, nil)
	station := e.uuidOf(`SELECT id FROM stations WHERE tenant_id=$1`, tid)
	e.ok(http.MethodPost, "/stations/"+station.String()+"/start", budi.Token, map[string]any{"billing_mode": "package", "package_id": pkg}, nil)
	session := e.uuidOf(`SELECT id FROM sessions WHERE tenant_id=$1`, tid)
	e.ok(http.MethodPost, "/sessions/"+session.String()+"/checkout", budi.Token, map[string]any{"payment_method": "cash", "paid": 10000}, nil)
	soon := e.registerRental("Rental Hampir Habis", "soon@example.com", "10.6.0.2")
	e.exec(`UPDATE tenants SET trial_ends_at = NOW() + INTERVAL '2 days' WHERE id=$1`, soon.Tenant.Id)

	var dash struct {
		Summary struct {
			Total, Trial, Active, Subscribed, Suspended int
		} `json:"summary"`
		DevicesOnline int `json:"devices_online"`
		Today         struct {
			Transactions int   `json:"transactions"`
			Revenue      int64 `json:"revenue"`
		} `json:"today"`
		Last30d struct {
			Transactions int   `json:"transactions"`
			Revenue      int64 `json:"revenue"`
		} `json:"last_30d"`
		SubscriptionMonth struct {
			Payments int   `json:"payments"`
			Amount   int64 `json:"amount"`
		} `json:"subscription_month"`
		Signups []struct {
			Date  string `json:"date"`
			Count int    `json:"count"`
		} `json:"signups"`
		Expiring []adminTenantOut `json:"expiring"`
		Recent   []adminTenantOut `json:"recent"`
	}
	e.ok(http.MethodGet, "/admin/dashboard", adm.Token, nil, &dash)
	if dash.Summary.Total != 3 || dash.Summary.Subscribed != 1 || dash.Summary.Trial != 1 || dash.Summary.Active != 2 {
		t.Fatalf("ringkasan beranda: %+v", dash.Summary)
	}
	if dash.Today.Transactions != 1 || dash.Today.Revenue != 8000 || dash.Last30d.Revenue != 8000 ||
		dash.SubscriptionMonth.Payments != 1 || dash.SubscriptionMonth.Amount != 250000 || dash.DevicesOnline != 0 {
		t.Fatalf("angka beranda: %+v %+v %+v", dash.Today, dash.Last30d, dash.SubscriptionMonth)
	}
	if len(dash.Signups) != 30 || dash.Signups[29].Date != today || dash.Signups[29].Count != 3 { // rental bawaan (dibuat ulang tes) + 2 pendaftar
		t.Fatalf("grafik pendaftaran: %d hari, terakhir %+v", len(dash.Signups), dash.Signups[len(dash.Signups)-1])
	}
	if len(dash.Expiring) != 1 || dash.Expiring[0].Id != soon.Tenant.Id || dash.Expiring[0].EndsAt == nil {
		t.Fatalf("akan habis: %+v", dash.Expiring)
	}
	if len(dash.Recent) != 3 || dash.Recent[0].Id != soon.Tenant.Id {
		t.Fatalf("rental terbaru: %+v", dash.Recent)
	}
	var expiring tenantList
	e.ok(http.MethodGet, "/admin/tenants?status=expiring", adm.Token, nil, &expiring)
	if len(expiring.Items) != 1 || expiring.Items[0].Id != soon.Tenant.Id {
		t.Fatalf("filter expiring: %+v", expiring.Items)
	}
}

// TestAdminRoutesRequirePlatformAdmin: setiap rute /admin baru menolak
// pemilik & kasir rental (403) dan request tanpa login (401), dan tidak
// mengubah apa pun.
func TestAdminRoutesRequirePlatformAdmin(t *testing.T) {
	e := newHTTPEnv(t)
	t.Setenv("PLATFORM_ADMINS", "admin, kasir")
	owner := e.login("admin", "admin123")
	kasir := e.login("kasir", "kasir123")
	tid := entity.DefaultTenantID.String()
	uid := e.uuidOf(`SELECT id FROM users WHERE username='kasir'`).String()
	other := uuid.NewString()
	routes := []struct {
		method, path string
		body         any
	}{
		{http.MethodGet, "/admin/dashboard", nil},
		{http.MethodGet, "/admin/tenants/" + tid + "/payments", nil},
		{http.MethodPost, "/admin/tenants/" + tid + "/payments", map[string]any{"amount": 1, "months": 1, "method": "cash"}},
		{http.MethodDelete, "/admin/tenants/" + tid + "/payments/" + other, nil},
		{http.MethodPost, "/admin/tenants/" + tid + "/users/" + uid + "/reset-password", nil},
		{http.MethodPatch, "/admin/tenants/" + tid + "/users/" + uid, map[string]any{"is_active": false}},
		{http.MethodGet, "/admin/tenants/" + tid + "/notes", nil},
		{http.MethodPost, "/admin/tenants/" + tid + "/notes", map[string]any{"body": "x"}},
		{http.MethodDelete, "/admin/tenants/" + tid + "/notes/" + other, nil},
		{http.MethodGet, "/admin/announcements", nil},
		{http.MethodPost, "/admin/announcements", map[string]any{"title": "x"}},
		{http.MethodPut, "/admin/announcements/" + other, map[string]any{"title": "x"}},
		{http.MethodDelete, "/admin/announcements/" + other, nil},
		{http.MethodGet, "/admin/settings", nil},
		{http.MethodPut, "/admin/settings", map[string]any{"enforce_expiry": true}},
		{http.MethodGet, "/admin/team", nil},
		{http.MethodPost, "/admin/team", map[string]any{"name": "X", "username": "penyusup"}},
		{http.MethodPatch, "/admin/team/" + uid, map[string]any{"is_active": false}},
		{http.MethodPost, "/admin/team/" + uid + "/reset-password", nil},
		{http.MethodDelete, "/admin/team/" + uid, nil},
		{http.MethodGet, "/admin/audit", nil},
	}
	for _, rt := range routes {
		for name, tok := range map[string]string{"pemilik": owner.Token, "kasir": kasir.Token} {
			code, res := e.do(rt.method, rt.path, tok, rt.body, "")
			if code != http.StatusForbidden || res.Error == nil || res.Error.Code != "FORBIDDEN" {
				t.Errorf("%s %s oleh %s: ingin 403 FORBIDDEN, dapat %d %+v", rt.method, rt.path, name, code, res.Error)
			}
		}
		if code, _ := e.do(rt.method, rt.path, "", rt.body, ""); code != http.StatusUnauthorized {
			t.Errorf("%s %s tanpa login: ingin 401, dapat %d", rt.method, rt.path, code)
		}
	}
	for table, want := range map[string]int{
		"subscription_payments": 0, "tenant_notes": 0, "platform_announcements": 0, "admin_audit_log": 0,
		"users WHERE username='penyusup'": 0, "users WHERE username='kasir' AND is_active AND NOT must_change_password": 1,
		"platform_settings WHERE enforce_expiry": 0,
	} {
		if n := e.count(fmt.Sprintf(`SELECT COUNT(*) FROM %s`, table)); n != want {
			t.Errorf("%s: %d, ingin %d", table, n, want)
		}
	}
	e.login("kasir", "kasir123")
}
