package routes

import (
	"bytes"
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"os"
	"testing"
	"time"

	"sissi-billing/config"
	"sissi-billing/entity"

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
	_ = admin.QueryRow(ctx, `SELECT EXISTS(SELECT 1 FROM pg_database WHERE datname='sissi_billing_test_routes')`).Scan(&exists)
	if !exists {
		if _, err := admin.Exec(ctx, `CREATE DATABASE sissi_billing_test_routes`); err != nil {
			t.Skipf("tidak bisa membuat database tes: %v", err)
		}
	}
	_ = admin.Close(ctx)

	pool, err := pgxpool.New(ctx, base+" dbname=sissi_billing_test_routes")
	if err != nil {
		t.Skipf("PostgreSQL tidak tersedia: %v", err)
	}
	t.Cleanup(pool.Close)
	if err := config.Migrate(ctx, pool); err != nil {
		t.Fatal(err)
	}
	if _, err := pool.Exec(ctx, `TRUNCATE tenants, users, settings, rate_plans, packages, stations, devices, sessions, session_events,
		products, session_orders, transactions, transaction_items, device_calls, counters, shifts,
		members, member_ledger, bookings, rate_rules, session_pauses CASCADE`); err != nil {
		t.Fatal(err)
	}
	t.Setenv("DISABLE_DISCOVERY", "true")
	t.Setenv("WEB_DIR", "")
	t.Setenv("TRIAL_ENFORCE", "")
	t.Setenv("SEED_OWNER_PASSWORD", "")
	t.Setenv("SEED_KASIR_PASSWORD", "")
	// Huruf besar & spasi: pencocokan tanpa membedakan huruf.
	t.Setenv("PLATFORM_ADMINS", " Admin , ops@sissi.example.com")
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
		Code string `json:"code"`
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
		e.t.Fatalf("%s %s: HTTP %d %s", method, path, code, res.Message)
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
	Token string `json:"token"`
	User  struct {
		Id              uuid.UUID `json:"id"`
		Username        string    `json:"username"`
		IsPlatformAdmin bool      `json:"is_platform_admin"`
	} `json:"user"`
	Tenant struct {
		Id uuid.UUID `json:"id"`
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

	// ── Admin: login & /auth/me menandai is_platform_admin ─────────────
	adm := e.login("ADMIN", "admin123")
	if !adm.User.IsPlatformAdmin || adm.Tenant.Id != entity.DefaultTenantID {
		t.Fatalf("login admin: %+v", adm.User)
	}
	var me struct {
		IsPlatformAdmin bool `json:"is_platform_admin"`
	}
	e.ok(http.MethodGet, "/auth/me", adm.Token, nil, &me)
	if !me.IsPlatformAdmin {
		t.Fatal("/auth/me admin harus is_platform_admin")
	}
	e.ok(http.MethodGet, "/auth/me", budi, nil, &me)
	if me.IsPlatformAdmin {
		t.Fatal("/auth/me pemilik biasa tidak boleh is_platform_admin")
	}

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
	a, _ := find(list, entity.DefaultTenantID)
	if !a.IsOwn || a.Status != entity.TenantActive ||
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
	e.ok(http.MethodGet, "/stations", adm.Token, nil, nil)

	// ── Aktifkan kembali (trial_ends_at dibiarkan) + ganti nama ────────
	e.ok(http.MethodPatch, path, adm.Token, map[string]any{"status": "active", "name": "  Rental Budi Jaya "}, &upd)
	if upd.Status != entity.TenantActive || upd.Name != "Rental Budi Jaya" || upd.TrialEndsAt == nil || upd.DaysLeft != nil {
		t.Fatalf("aktifkan: %+v", upd)
	}
	e.login("budi@example.com", "rahasia-kuat-1")
	e.ok(http.MethodGet, "/stations", budi, nil, nil)

	// ── Rental admin sendiri tidak bisa dinonaktifkan ──────────────────
	res = e.want(http.MethodPatch, "/admin/tenants/"+entity.DefaultTenantID.String(), adm.Token,
		map[string]any{"status": "suspended"}, http.StatusBadRequest, "BAD_REQUEST")
	if res.Message != "Tidak bisa menonaktifkan rental Anda sendiri" {
		t.Fatalf("pesan rental sendiri: %q", res.Message)
	}
	if n := e.count(`SELECT COUNT(*) FROM tenants WHERE id=$1 AND status='active'`, entity.DefaultTenantID); n != 1 {
		t.Fatal("rental admin tidak boleh berubah")
	}

	// ── Tanpa PLATFORM_ADMINS tidak ada yang admin ─────────────────────
	t.Setenv("PLATFORM_ADMINS", "")
	e.want(http.MethodGet, "/admin/tenants", adm.Token, nil, http.StatusForbidden, "FORBIDDEN")
}
