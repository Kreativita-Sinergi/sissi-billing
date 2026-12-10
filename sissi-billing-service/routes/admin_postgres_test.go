package routes

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"os"
	"testing"
	"time"

	"sissi-billing/config"
	"sissi-billing/entity"
	"sissi-billing/seeder"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

// Tes HTTP Admin Sissi lewat router sungguhan (middleware JWT, tenant,
// RequirePlatformAdmin). Memakai database sendiri (sissi_billing_test_routes)
// supaya tidak bentrok dengan tes paket service yang berjalan paralel.

type httpEnv struct {
	t  *testing.T
	r  *gin.Engine
	db *pgxpool.Pool
}

func newHTTPEnv(t *testing.T) *httpEnv {
	t.Helper()
	return newHTTPEnvDB(t, "sissi_billing_test_routes")
}

// newHTTPEnvDB: router sungguhan di atas database tes dbName (dikosongkan dulu).
func newHTTPEnvDB(t *testing.T, dbName string) *httpEnv {
	t.Helper()
	ctx := context.Background()
	base := os.Getenv("TEST_PG_DSN")
	if base == "" {
		base = "host=127.0.0.1 sslmode=disable"
	}
	admin, err := pgx.Connect(ctx, base+" dbname=postgres")
	if err != nil {
		t.Skipf("PostgreSQL tidak tersedia: %v", err)
	}
	var exists bool
	_ = admin.QueryRow(ctx, `SELECT EXISTS(SELECT 1 FROM pg_database WHERE datname=$1)`, dbName).Scan(&exists)
	if !exists {
		if _, err := admin.Exec(ctx, `CREATE DATABASE `+pgx.Identifier{dbName}.Sanitize()); err != nil {
			t.Skipf("tidak bisa membuat database tes: %v", err)
		}
	}
	_ = admin.Close(ctx)

	pool, err := pgxpool.New(ctx, base+" dbname="+dbName)
	if err != nil {
		t.Skipf("PostgreSQL tidak tersedia: %v", err)
	}
	t.Cleanup(pool.Close)
	if err := config.Migrate(ctx, pool); err != nil {
		t.Fatal(err)
	}
	if _, err := pool.Exec(ctx, `TRUNCATE tenants, users, settings, rate_plans, packages, stations, devices, sessions, session_events,
		products, session_orders, transactions, transaction_items, device_calls, counters, shifts,
		members, member_ledger, bookings, rate_rules, session_pauses, platform_announcements, sync_outbox, sync_links CASCADE;
		UPDATE sync_config SET enabled=FALSE, tenant_id=NULL, cloud_url='', sync_key='', last_push_at=NULL, last_error='',
			last_error_at=NULL, pushed_total=0`); err != nil {
		t.Fatal(err)
	}
	// Pengaturan platform kembali ke bawaan migrasi.
	if _, err := pool.Exec(ctx, `DELETE FROM platform_settings; INSERT INTO platform_settings (id) VALUES (TRUE)`); err != nil {
		t.Fatal(err)
	}
	t.Setenv("DISABLE_DISCOVERY", "true")
	t.Setenv("DISABLE_SYNC_WORKER", "true")
	t.Setenv("WEB_DIR", "")
	t.Setenv("TRIAL_ENFORCE", "")
	t.Setenv("TRIAL_DAYS", "")
	t.Setenv("SEED_OWNER_PASSWORD", "")
	t.Setenv("SEED_KASIR_PASSWORD", "")
	// Huruf besar & spasi: pencocokan tanpa membedakan huruf. "admin" (pemilik
	// rental bawaan) sengaja tercantum: tetap bukan Admin Sissi karena bukan
	// akun tenant platform.
	t.Setenv("PLATFORM_ADMINS", " Sissi-Admin , admin, ops@sissi.example.com")
	gin.SetMode(gin.TestMode)
	workerCtx, stop := context.WithCancel(ctx)
	t.Cleanup(stop)
	return &httpEnv{t: t, r: NewRouter(workerCtx, pool, "test", "0"), db: pool}
}

type apiResp struct {
	Status  bool            `json:"status"`
	Message string          `json:"message"`
	Data    json.RawMessage `json:"data"`
	Error   *struct {
		Code    string `json:"code"`
		Details any    `json:"details"`
	} `json:"error"`
}

func (e *httpEnv) do(method, path, token string, body any, ip string) (int, apiResp) {
	e.t.Helper()
	var buf bytes.Buffer
	if body != nil {
		_ = json.NewEncoder(&buf).Encode(body)
	}
	req := httptest.NewRequest(method, "/api/v1"+path, &buf)
	req.Header.Set("Content-Type", "application/json")
	if token != "" {
		req.Header.Set("Authorization", "Bearer "+token)
	}
	if ip != "" {
		req.RemoteAddr = ip + ":40000"
	}
	w := httptest.NewRecorder()
	e.r.ServeHTTP(w, req)
	var out apiResp
	if err := json.Unmarshal(w.Body.Bytes(), &out); err != nil {
		e.t.Fatalf("%s %s: respons bukan JSON (%d): %s", method, path, w.Code, w.Body.String())
	}
	return w.Code, out
}

func (e *httpEnv) ok(method, path, token string, body any, into any) {
	e.t.Helper()
	code, res := e.do(method, path, token, body, "")
	if code/100 != 2 || !res.Status {
		var detail any
		if res.Error != nil {
			detail = res.Error.Details
		}
		e.t.Fatalf("%s %s: HTTP %d %s (%v)", method, path, code, res.Message, detail)
	}
	if into != nil {
		if err := json.Unmarshal(res.Data, into); err != nil {
			e.t.Fatalf("%s %s: %v", method, path, err)
		}
	}
}

func (e *httpEnv) want(method, path, token string, body any, status int, code string) apiResp {
	e.t.Helper()
	got, res := e.do(method, path, token, body, "")
	if got != status || (code != "" && (res.Error == nil || res.Error.Code != code)) {
		e.t.Fatalf("%s %s: ingin HTTP %d %s, dapat %d %+v", method, path, status, code, got, res)
	}
	return res
}

type loginOut struct {
	Token              string `json:"token"`
	MustChangePassword bool   `json:"must_change_password"`
	User               struct {
		Id              uuid.UUID `json:"id"`
		Username        string    `json:"username"`
		IsPlatformAdmin bool      `json:"is_platform_admin"`
	} `json:"user"`
	Tenant struct {
		Id          uuid.UUID  `json:"id"`
		Status      string     `json:"status"`
		IsPlatform  bool       `json:"is_platform"`
		TrialEndsAt *time.Time `json:"trial_ends_at"`
		DaysLeft    *int       `json:"days_left"`
	} `json:"tenant"`
}

func (e *httpEnv) login(username, password string) loginOut {
	e.t.Helper()
	var out loginOut
	e.ok(http.MethodPost, "/auth/login", "", map[string]string{"username": username, "password": password}, &out)
	return out
}

type tenantItem struct {
	Id           uuid.UUID  `json:"id"`
	Name         string     `json:"name"`
	Status       string     `json:"status"`
	TrialEndsAt  *time.Time `json:"trial_ends_at"`
	DaysLeft     *int       `json:"days_left"`
	TrialExpired bool       `json:"trial_expired"`
	IsOwn        bool       `json:"is_own"`
	Owner        struct {
		Name, Username, Phone string
	} `json:"owner"`
	Counts struct {
		Stations, Devices, Users int
	} `json:"counts"`
	Activity struct {
		LastSessionAt *time.Time `json:"last_session_at"`
		Sessions30d   int        `json:"sessions_30d"`
		Revenue30d    int64      `json:"revenue_30d"`
	} `json:"activity"`
}

type tenantList struct {
	Items   []tenantItem `json:"items"`
	Summary struct {
		Total        int `json:"total"`
		Trial        int `json:"trial"`
		TrialExpired int `json:"trial_expired"`
		Active       int `json:"active"`
		Suspended    int `json:"suspended"`
	} `json:"summary"`
}

func (e *httpEnv) count(query string, args ...any) int {
	e.t.Helper()
	var n int
	if err := e.db.QueryRow(context.Background(), query, args...).Scan(&n); err != nil {
		e.t.Fatalf("%s: %v", query, err)
	}
	return n
}

func (e *httpEnv) uuidOf(query string, args ...any) uuid.UUID {
	e.t.Helper()
	var id uuid.UUID
	if err := e.db.QueryRow(context.Background(), query, args...).Scan(&id); err != nil {
		e.t.Fatalf("%s: %v", query, err)
	}
	return id
}

func find(list tenantList, id uuid.UUID) (tenantItem, bool) {
	for _, it := range list.Items {
		if it.Id == id {
			return it, true
		}
	}
	return tenantItem{}, false
}

func TestPlatformAdminTenants(t *testing.T) {
	e := newHTTPEnv(t)

	// Rental B mendaftar sendiri, menambah satu stasiun, satu kasir, dan
	// satu transaksi lunas.
	code, res := e.do(http.MethodPost, "/auth/register", "", map[string]string{
		"business_name": "Rental Budi", "name": "Budi", "email": "budi@example.com",
		"phone": "0812-3456-7890", "password": "rahasia-kuat-1",
	}, "10.1.0.1")
	if code != http.StatusCreated {
		t.Fatalf("register: %d %s", code, res.Message)
	}
	var reg loginOut
	_ = json.Unmarshal(res.Data, &reg)
	budi, tenantB := reg.Token, reg.Tenant.Id
	if reg.User.IsPlatformAdmin {
		t.Fatal("pemilik rental biasa bukan Admin Sissi")
	}
	plan := e.uuidOf(`SELECT id FROM rate_plans WHERE tenant_id=$1 AND console_type='PS4'`, tenantB)
	pkg := e.uuidOf(`SELECT id FROM packages WHERE tenant_id=$1 AND console_type='PS4' AND duration_minutes=60`, tenantB)
	e.ok(http.MethodPost, "/stations", budi, map[string]any{"code": "B01", "name": "PS Budi", "console_type": "PS4", "rate_plan_id": plan}, nil)
	e.ok(http.MethodPost, "/users", budi, map[string]any{"name": "Kasir Budi", "username": "kasirbudi", "password": "kasir-budi-1", "role": "kasir"}, nil)
	station := e.uuidOf(`SELECT id FROM stations WHERE tenant_id=$1`, tenantB)
	e.ok(http.MethodPost, "/stations/"+station.String()+"/start", budi, map[string]any{"billing_mode": "package", "package_id": pkg}, nil)
	session := e.uuidOf(`SELECT id FROM sessions WHERE tenant_id=$1`, tenantB)
	e.ok(http.MethodPost, "/sessions/"+session.String()+"/checkout", budi, map[string]any{"payment_method": "cash", "paid": 10000}, nil)

	// ── Bukan admin: 403 di middleware ─────────────────────────────────
	kasir := e.login("kasir", "kasir123")
	if kasir.User.IsPlatformAdmin {
		t.Fatal("kasir bukan Admin Sissi")
	}
	for _, tok := range []string{budi, kasir.Token} {
		e.want(http.MethodGet, "/admin/tenants", tok, nil, http.StatusForbidden, "FORBIDDEN")
		e.want(http.MethodGet, "/admin/tenants/"+tenantB.String(), tok, nil, http.StatusForbidden, "FORBIDDEN")
		e.want(http.MethodPatch, "/admin/tenants/"+tenantB.String(), tok, map[string]any{"status": "active"}, http.StatusForbidden, "FORBIDDEN")
	}
	e.want(http.MethodGet, "/admin/tenants", "", nil, http.StatusUnauthorized, "UNAUTHORIZED")

	if reg.Tenant.IsPlatform {
		t.Fatal("rental yang mendaftar bukan tenant platform")
	}

	// ── Pemilik rental bawaan di PLATFORM_ADMINS: tetap bukan admin ────
	owner := e.login("admin", "admin123")
	if owner.User.IsPlatformAdmin || owner.Tenant.Id != entity.DefaultTenantID || owner.Tenant.IsPlatform {
		t.Fatalf("login pemilik rental bawaan: %+v %+v", owner.User, owner.Tenant)
	}
	e.want(http.MethodGet, "/admin/tenants", owner.Token, nil, http.StatusForbidden, "FORBIDDEN")
	e.ok(http.MethodGet, "/stations", owner.Token, nil, nil)

	// ── Akun Admin Sissi di tenant platform (perintah CLI) ─────────────
	created, err := seeder.CreatePlatformAdmin(context.Background(), e.db, "sissi-admin", "", false, "")
	if err != nil || !created.Created || len(created.Password) < 16 || created.Name != "Admin Sissi" {
		t.Fatalf("create-platform-admin: %+v %v", created, err)
	}
	adm := e.login("SISSI-ADMIN", created.Password)
	if !adm.User.IsPlatformAdmin || adm.Tenant.Id != entity.PlatformTenantID || !adm.Tenant.IsPlatform ||
		adm.Tenant.Status != entity.TenantActive || adm.Tenant.TrialEndsAt != nil || adm.Tenant.DaysLeft != nil {
		t.Fatalf("login admin: %+v %+v", adm.User, adm.Tenant)
	}
	var me struct {
		IsPlatformAdmin bool `json:"is_platform_admin"`
		Tenant          struct {
			IsPlatform bool `json:"is_platform"`
		} `json:"tenant"`
	}
	e.ok(http.MethodGet, "/auth/me", adm.Token, nil, &me)
	if !me.IsPlatformAdmin || !me.Tenant.IsPlatform {
		t.Fatalf("/auth/me admin harus is_platform_admin & tenant.is_platform: %+v", me)
	}
	for _, tok := range []string{budi, owner.Token} {
		e.ok(http.MethodGet, "/auth/me", tok, nil, &me)
		if me.IsPlatformAdmin || me.Tenant.IsPlatform {
			t.Fatalf("/auth/me pemilik rental tidak boleh admin/platform: %+v", me)
		}
	}
	// Akun platform bukan rental: rute rental ditolak.
	for _, p := range []string{"/stations", "/dashboard", "/users", "/settings", "/shifts/current"} {
		e.want(http.MethodGet, p, adm.Token, nil, http.StatusForbidden, "PLATFORM_ACCOUNT")
	}
	e.want(http.MethodPost, "/users", adm.Token, map[string]any{"name": "X", "username": "kasirsissi", "password": "kasir-sissi-1", "role": "kasir"},
		http.StatusForbidden, "PLATFORM_ACCOUNT")

	// ── Daftar rental + hitungan ───────────────────────────────────────
	var list tenantList
	e.ok(http.MethodGet, "/admin/tenants", adm.Token, nil, &list)
	if list.Summary.Total != 2 || list.Summary.Trial != 1 || list.Summary.Active != 1 || list.Summary.Suspended != 0 || len(list.Items) != 2 {
		t.Fatalf("ringkasan: %+v (%d item)", list.Summary, len(list.Items))
	}
	b, ok := find(list, tenantB)
	if !ok || b.Name != "Rental Budi" || b.Status != entity.TenantTrial || b.IsOwn || b.DaysLeft == nil || *b.DaysLeft != 14 {
		t.Fatalf("item rental B: %+v", b)
	}
	if b.Owner.Name != "Budi" || b.Owner.Username != "budi@example.com" || b.Owner.Phone != "0812-3456-7890" {
		t.Fatalf("pemilik rental B: %+v", b.Owner)
	}
	if b.Counts.Stations != 1 || b.Counts.Users != 2 || b.Counts.Devices != 0 {
		t.Fatalf("hitungan rental B: %+v", b.Counts)
	}
	if b.Activity.Sessions30d != 1 || b.Activity.Revenue30d != 8000 || b.Activity.LastSessionAt == nil {
		t.Fatalf("aktivitas rental B: %+v", b.Activity)
	}
	if _, ok := find(list, entity.PlatformTenantID); ok {
		t.Fatal("tenant platform tidak boleh tampil di daftar rental")
	}
	a, _ := find(list, entity.DefaultTenantID)
	if a.IsOwn || a.Status != entity.TenantActive ||
		a.Counts.Stations != e.count(`SELECT COUNT(*) FROM stations WHERE tenant_id=$1 AND deleted_at IS NULL`, entity.DefaultTenantID) ||
		a.Counts.Devices != e.count(`SELECT COUNT(*) FROM devices WHERE tenant_id=$1`, entity.DefaultTenantID) ||
		a.Counts.Users != e.count(`SELECT COUNT(*) FROM users WHERE tenant_id=$1 AND deleted_at IS NULL`, entity.DefaultTenantID) {
		t.Fatalf("item rental bawaan: %+v", a)
	}
	e.ok(http.MethodGet, "/admin/tenants?search=BUDI%40example", adm.Token, nil, &list)
	if len(list.Items) != 1 || list.Items[0].Id != tenantB || list.Summary.Total != 2 {
		t.Fatalf("cari email pemilik: %+v", list.Items)
	}
	e.ok(http.MethodGet, "/admin/tenants?status=active", adm.Token, nil, &list)
	if len(list.Items) != 1 || list.Items[0].Id != entity.DefaultTenantID {
		t.Fatalf("filter active: %+v", list.Items)
	}
	e.want(http.MethodGet, "/admin/tenants?status=aneh", adm.Token, nil, http.StatusBadRequest, "BAD_REQUEST")

	// ── Detail ─────────────────────────────────────────────────────────
	var detail struct {
		tenantItem
		Today struct {
			Transactions int   `json:"transactions"`
			Revenue      int64 `json:"revenue"`
		} `json:"today"`
		Users []struct {
			Username string `json:"username"`
			Role     string `json:"role"`
		} `json:"users"`
	}
	path := "/admin/tenants/" + tenantB.String()
	e.ok(http.MethodGet, path, adm.Token, nil, &detail)
	if detail.Name != "Rental Budi" || detail.Today.Transactions != 1 || detail.Today.Revenue != 8000 || len(detail.Users) != 2 {
		t.Fatalf("detail rental B: %+v", detail)
	}
	e.want(http.MethodGet, "/admin/tenants/"+uuid.NewString(), adm.Token, nil, http.StatusNotFound, "NOT_FOUND")

	// ── Perpanjang trial: dari tanggal akhir yang masih berjalan ───────
	before := *b.TrialEndsAt
	var upd tenantItem
	e.ok(http.MethodPatch, path, adm.Token, map[string]any{"extend_trial_days": 7}, &upd)
	if upd.Status != entity.TenantTrial || upd.TrialEndsAt == nil || !upd.TrialEndsAt.Equal(before.AddDate(0, 0, 7)) || *upd.DaysLeft != 21 {
		t.Fatalf("perpanjang trial: %+v (sebelum %s)", upd, before)
	}
	// Trial yang sudah habis diperpanjang dari sekarang.
	past := time.Now().Add(-48 * time.Hour).Truncate(time.Second)
	e.ok(http.MethodPatch, path, adm.Token, map[string]any{"trial_ends_at": past.Format(time.RFC3339)}, &upd)
	if !upd.TrialExpired || *upd.DaysLeft != 0 {
		t.Fatalf("trial habis: %+v", upd)
	}
	e.ok(http.MethodGet, "/admin/tenants?status=trial_expired", adm.Token, nil, &list)
	if len(list.Items) != 1 || list.Items[0].Id != tenantB || list.Summary.TrialExpired != 1 || list.Summary.Trial != 0 {
		t.Fatalf("filter trial_expired: %+v %+v", list.Summary, list.Items)
	}
	e.ok(http.MethodPatch, path, adm.Token, map[string]any{"extend_trial_days": 14}, &upd)
	if upd.TrialExpired || *upd.DaysLeft != 14 {
		t.Fatalf("perpanjang trial yang habis: %+v", upd)
	}

	// ── Validasi ───────────────────────────────────────────────────────
	for _, bad := range []map[string]any{
		{},
		{"status": "gratis"},
		{"extend_trial_days": 0},
		{"extend_trial_days": 400},
		{"name": "   "},
		{"extend_trial_days": 7, "trial_ends_at": time.Now().Format(time.RFC3339)},
	} {
		e.want(http.MethodPatch, path, adm.Token, bad, http.StatusBadRequest, "BAD_REQUEST")
	}
	e.want(http.MethodPatch, path, adm.Token, map[string]any{"trial_ends_at": "besok"}, http.StatusBadRequest, "BAD_REQUEST")
	e.want(http.MethodPatch, "/admin/tenants/"+uuid.NewString(), adm.Token, map[string]any{"status": "active"}, http.StatusNotFound, "NOT_FOUND")

	// ── Nonaktifkan: login & token lama rental B langsung ditolak ──────
	e.ok(http.MethodPatch, path, adm.Token, map[string]any{"status": "suspended"}, &upd)
	if upd.Status != entity.TenantSuspended {
		t.Fatalf("suspend: %+v", upd)
	}
	res = e.want(http.MethodPost, "/auth/login", "", map[string]string{"username": "budi@example.com", "password": "rahasia-kuat-1"},
		http.StatusForbidden, "TENANT_SUSPENDED")
	if res.Message != "Akun rental ini dinonaktifkan. Hubungi Sissi." {
		t.Fatalf("pesan suspended: %q", res.Message)
	}
	e.want(http.MethodGet, "/stations", budi, nil, http.StatusForbidden, "TENANT_SUSPENDED")
	e.want(http.MethodGet, "/auth/me", budi, nil, http.StatusForbidden, "TENANT_SUSPENDED")
	// Rental lain tidak terpengaruh.
	e.ok(http.MethodGet, "/stations", owner.Token, nil, nil)

	// ── Aktifkan kembali (trial_ends_at dibiarkan) + ganti nama ────────
	e.ok(http.MethodPatch, path, adm.Token, map[string]any{"status": "active", "name": "  Rental Budi Jaya "}, &upd)
	if upd.Status != entity.TenantActive || upd.Name != "Rental Budi Jaya" || upd.TrialEndsAt == nil || upd.DaysLeft != nil {
		t.Fatalf("aktifkan: %+v", upd)
	}
	e.login("budi@example.com", "rahasia-kuat-1")
	e.ok(http.MethodGet, "/stations", budi, nil, nil)

	// ── Tenant platform tidak terlihat & tidak bisa diubah/dinonaktifkan ─
	platform := "/admin/tenants/" + entity.PlatformTenantID.String()
	e.want(http.MethodGet, platform, adm.Token, nil, http.StatusNotFound, "NOT_FOUND")
	for _, body := range []map[string]any{{"status": "suspended"}, {"name": "Rental Palsu"}, {"extend_trial_days": 7}} {
		e.want(http.MethodPatch, platform, adm.Token, body, http.StatusNotFound, "NOT_FOUND")
	}
	if n := e.count(`SELECT COUNT(*) FROM tenants WHERE id=$1 AND status='active' AND kind='platform' AND name='Sissi (Admin)'`,
		entity.PlatformTenantID); n != 1 {
		t.Fatal("tenant platform tidak boleh berubah")
	}
	// Database ikut menolak tenant platform lain atau platform yang dinonaktifkan.
	if _, err := e.db.Exec(context.Background(), `UPDATE tenants SET kind='platform' WHERE id=$1`, tenantB); err == nil {
		t.Fatal("hanya satu tenant yang boleh berjenis platform")
	}
	if _, err := e.db.Exec(context.Background(), `UPDATE tenants SET status='suspended' WHERE id=$1`, entity.PlatformTenantID); err == nil {
		t.Fatal("tenant platform tidak boleh dinonaktifkan")
	}
	// Rental bawaan kini rental biasa: boleh dinonaktifkan Admin Sissi.
	e.ok(http.MethodPatch, "/admin/tenants/"+entity.DefaultTenantID.String(), adm.Token, map[string]any{"status": "suspended"}, &upd)
	e.want(http.MethodGet, "/stations", owner.Token, nil, http.StatusForbidden, "TENANT_SUSPENDED")
	e.ok(http.MethodPatch, "/admin/tenants/"+entity.DefaultTenantID.String(), adm.Token, map[string]any{"status": "active"}, &upd)
	e.ok(http.MethodGet, "/admin/tenants", adm.Token, nil, nil)

	// ── PLATFORM_ADMINS tidak lagi diperlukan: akun tenant platform tetap admin ─
	t.Setenv("PLATFORM_ADMINS", "")
	e.ok(http.MethodGet, "/admin/tenants", adm.Token, nil, nil)
	e.want(http.MethodGet, "/admin/tenants", owner.Token, nil, http.StatusForbidden, "FORBIDDEN")
}

// TestCreatePlatformAdmin: inti perintah `sissi-billing create-platform-admin`.
func TestCreatePlatformAdmin(t *testing.T) {
	e := newHTTPEnv(t)
	ctx := context.Background()

	first, err := seeder.CreatePlatformAdmin(ctx, e.db, " sissi-admin ", "Tim Sissi", false, "")
	if err != nil || !first.Created || first.Username != "sissi-admin" || first.Name != "Tim Sissi" ||
		len(first.Password) != seeder.PlatformAdminPasswordLength {
		t.Fatalf("buat akun: %+v %v", first, err)
	}
	if n := e.count(`SELECT COUNT(*) FROM users WHERE tenant_id=$1 AND username='sissi-admin' AND role='owner' AND is_active`,
		entity.PlatformTenantID); n != 1 {
		t.Fatal("akun harus pemilik aktif di tenant platform")
	}
	// Tanpa --reset-password: ditolak, password lama tetap.
	if _, err := seeder.CreatePlatformAdmin(ctx, e.db, "SISSI-ADMIN", "", false, ""); !errors.Is(err, seeder.ErrPlatformAdminExists) {
		t.Fatalf("akun sudah ada: %v", err)
	}
	e.login("sissi-admin", first.Password)

	// --reset-password: password baru, yang lama tidak berlaku lagi, akun
	// yang dinonaktifkan aktif kembali.
	if _, err := e.db.Exec(ctx, `UPDATE users SET is_active=FALSE WHERE username='sissi-admin'`); err != nil {
		t.Fatal(err)
	}
	second, err := seeder.CreatePlatformAdmin(ctx, e.db, "Sissi-Admin", "Nama Lain", true, "")
	if err != nil || second.Created || second.Password == first.Password || second.Username != "sissi-admin" || second.Name != "Tim Sissi" {
		t.Fatalf("reset password: %+v %v", second, err)
	}
	e.want(http.MethodPost, "/auth/login", "", map[string]string{"username": "sissi-admin", "password": first.Password},
		http.StatusUnauthorized, "UNAUTHORIZED")
	got := e.login("sissi-admin", second.Password)
	if !got.User.IsPlatformAdmin || !got.Tenant.IsPlatform {
		t.Fatalf("login setelah reset: %+v", got)
	}
	// Ganti password tetap bisa untuk akun platform.
	e.ok(http.MethodPost, "/auth/change-password", got.Token,
		map[string]string{"old_password": second.Password, "new_password": "password-baru-sissi-1"}, nil)
	e.login("sissi-admin", "password-baru-sissi-1")

	// Username milik rental (termasuk pemilik rental bawaan) ditolak, juga
	// dengan --reset-password, dan akunnya tidak berubah.
	for _, reset := range []bool{false, true} {
		if _, err := seeder.CreatePlatformAdmin(ctx, e.db, "Admin", "", reset, ""); err == nil {
			t.Fatalf("username rental (reset=%v) harus ditolak", reset)
		}
	}
	e.login("admin", "admin123")
	if n := e.count(`SELECT COUNT(*) FROM users WHERE tenant_id=$1`, entity.PlatformTenantID); n != 1 {
		t.Fatalf("tenant platform berisi %d akun", n)
	}
	for _, bad := range []string{"", "ab", "sissi admin", "a,b"} {
		if _, err := seeder.CreatePlatformAdmin(ctx, e.db, bad, "", false, ""); err == nil {
			t.Fatalf("username %q harus ditolak", bad)
		}
	}

	// Database baru yang baru berisi akun Admin Sissi tetap mendapat data
	// awal rental bawaan.
	if _, err := e.db.Exec(ctx, `TRUNCATE tenants, users, settings, rate_plans, packages, stations CASCADE`); err != nil {
		t.Fatal(err)
	}
	if _, err := seeder.CreatePlatformAdmin(ctx, e.db, "sissi-admin", "", false, ""); err != nil {
		t.Fatal(err)
	}
	seeder.Run(ctx, e.db)
	if n := e.count(`SELECT COUNT(*) FROM users WHERE tenant_id=$1`, entity.DefaultTenantID); n != 2 {
		t.Fatalf("seeder rental bawaan: %d akun", n)
	}
	if n := e.count(`SELECT COUNT(*) FROM settings WHERE tenant_id=$1`, entity.PlatformTenantID); n != 1 {
		t.Fatal("tenant platform harus punya baris pengaturan")
	}
}

func TestCreatePlatformAdminTemporaryPassword(t *testing.T) {
	e := newHTTPEnv(t)
	t.Setenv("PLATFORM_ADMINS", "sissi-admin")
	if _, err := seeder.CreatePlatformAdmin(context.Background(), e.db, "sissi-admin", "", false, "admin123"); err != nil {
		t.Fatal(err)
	}
	// Password sementara yang lemah: login berhasil tapi wajib ganti password.
	out := e.login("sissi-admin", "admin123")
	if !out.User.IsPlatformAdmin || !out.MustChangePassword {
		t.Fatalf("admin123 harus bisa dipakai login sekali dan wajib diganti: %+v", out)
	}
}
