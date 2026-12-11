package middleware

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/service"

	"github.com/gin-gonic/gin"
	"github.com/golang-jwt/jwt/v5"
	"github.com/google/uuid"
)

type fakeTenants struct{ byUser map[uuid.UUID]entity.Tenant }

func (f fakeTenants) ForUser(_ context.Context, id uuid.UUID) (entity.Tenant, error) {
	t, ok := f.byUser[id]
	if !ok {
		return t, helper.NewUnauthorized("Sesi login berakhir, silakan login ulang")
	}
	return t, nil
}

func (f fakeTenants) UserScope(context.Context, uuid.UUID) (string, error) {
	return entity.ScopeAll, nil
}

func (f fakeTenants) Find(context.Context, uuid.UUID) (entity.Tenant, error) {
	return entity.Tenant{}, nil
}

// CheckAccess: pemblokiran hanya dari env TRIAL_ENFORCE (tanpa pengaturan platform).
func (f fakeTenants) CheckAccess(_ context.Context, t entity.Tenant, now time.Time) error {
	return service.CheckTenantAccess(t, now, service.TrialEnforced())
}

func TestAuthorizeJWTTenant(t *testing.T) {
	gin.SetMode(gin.TestMode)
	jwtSvc := service.NewJWTService()
	past := time.Now().Add(-time.Hour)
	active := entity.Tenant{Id: uuid.New(), Status: entity.TenantActive}
	suspended := entity.Tenant{Id: uuid.New(), Status: entity.TenantSuspended}
	expired := entity.Tenant{Id: uuid.New(), Status: entity.TenantTrial, TrialEndsAt: &past}
	lapsed := entity.Tenant{Id: uuid.New(), Status: entity.TenantActive, PaidUntil: &past}
	users := map[string]entity.User{
		"active": {Id: uuid.New(), TenantId: active.Id}, "suspended": {Id: uuid.New(), TenantId: suspended.Id},
		"expired": {Id: uuid.New(), TenantId: expired.Id}, "deleted": {Id: uuid.New(), TenantId: active.Id},
		"lapsed": {Id: uuid.New(), TenantId: lapsed.Id},
	}
	tenants := fakeTenants{byUser: map[uuid.UUID]entity.Tenant{
		users["active"].Id: active, users["suspended"].Id: suspended, users["expired"].Id: expired, users["lapsed"].Id: lapsed,
	}}

	r := gin.New()
	auth := r.Group("/api/v1", AuthorizeJWT(jwtSvc, tenants))
	handler := func(c *gin.Context) {
		tid, _ := helper.TenantID(c.Request.Context())
		c.JSON(http.StatusOK, gin.H{"tenant": tid.String()})
	}
	auth.GET("/stations", handler)
	auth.POST("/stations", handler)
	auth.GET("/auth/me", handler)
	auth.POST("/auth/change-password", handler)

	callMethod := func(method, path, token string) (int, map[string]any) {
		req := httptest.NewRequest(method, path, nil)
		req.Header.Set("Authorization", "Bearer "+token)
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)
		var body map[string]any
		_ = json.Unmarshal(w.Body.Bytes(), &body)
		return w.Code, body
	}
	call := func(path, token string) (int, map[string]any) { return callMethod(http.MethodGet, path, token) }
	token := func(name string) string {
		tok, err := jwtSvc.GenerateToken(users[name])
		if err != nil {
			t.Fatal(err)
		}
		return tok
	}

	if code, body := call("/api/v1/stations", token("active")); code != 200 || body["tenant"] != active.Id.String() {
		t.Fatalf("tenant aktif: %d %v", code, body)
	}
	code, body := call("/api/v1/stations", token("suspended"))
	if code != http.StatusForbidden || body["message"] != "Akun rental ini dinonaktifkan. Hubungi Sissi." ||
		body["error"].(map[string]any)["code"] != "TENANT_SUSPENDED" {
		t.Fatalf("tenant suspended harus 403: %d %v", code, body)
	}
	if code, _ := call("/api/v1/stations", token("deleted")); code != http.StatusUnauthorized {
		t.Fatalf("akun yang dihapus harus 401, dapat %d", code)
	}

	// Token lama (sebelum multi-tenant) tanpa tenant_id tetap berlaku.
	legacy, _ := jwt.NewWithClaims(jwt.SigningMethodHS256, jwt.MapClaims{
		"user_id": users["active"].Id.String(), "name": "x", "role": "owner", "exp": time.Now().Add(time.Hour).Unix(),
	}).SignedString([]byte("sissi-billing-dev-secret-ganti-di-produksi"))
	if code, body := call("/api/v1/stations", legacy); code != 200 || body["tenant"] != active.Id.String() {
		t.Fatalf("token lama: %d %v", code, body)
	}
	// tenant_id di token berbeda dengan tenant akun → ditolak.
	forged := users["active"]
	forged.TenantId = suspended.Id
	if code, _ := call("/api/v1/stations", func() string { tok, _ := jwtSvc.GenerateToken(forged); return tok }()); code != http.StatusUnauthorized {
		t.Fatalf("tenant_id tidak cocok harus 401, dapat %d", code)
	}

	// Trial / langganan habis: tidak diblokir kecuali pemblokiran menyala.
	for _, name := range []string{"expired", "lapsed"} {
		if code, _ := callMethod(http.MethodPost, "/api/v1/stations", token(name)); code != 200 {
			t.Fatalf("%s tanpa pemblokiran harus lolos, dapat %d", name, code)
		}
	}
	t.Setenv("TRIAL_ENFORCE", "true")
	for name, wantCode := range map[string]string{"expired": "TRIAL_EXPIRED", "lapsed": "SUBSCRIPTION_EXPIRED"} {
		// Perubahan data diblokir (402)…
		if code, body := callMethod(http.MethodPost, "/api/v1/stations", token(name)); code != http.StatusPaymentRequired ||
			body["error"].(map[string]any)["code"] != wantCode {
			t.Fatalf("%s dengan pemblokiran harus 402 %s: %d %v", name, wantCode, code, body)
		}
		// …membaca data, profil, dan ganti password tetap boleh.
		for _, p := range []string{"/api/v1/stations", "/api/v1/auth/me"} {
			if code, _ := call(p, token(name)); code != 200 {
				t.Fatalf("%s: GET %s tetap boleh, dapat %d", name, p, code)
			}
		}
		if code, _ := callMethod(http.MethodPost, "/api/v1/auth/change-password", token(name)); code != 200 {
			t.Fatalf("%s: ganti password tetap boleh, dapat %d", name, code)
		}
	}
	if code, _ := callMethod(http.MethodPost, "/api/v1/stations", token("active")); code != 200 {
		t.Fatalf("rental aktif tidak terpengaruh, dapat %d", code)
	}
}
