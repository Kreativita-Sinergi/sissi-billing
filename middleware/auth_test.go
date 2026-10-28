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

func (f fakeTenants) Find(context.Context, uuid.UUID) (entity.Tenant, error) {
	return entity.Tenant{}, nil
}

func TestAuthorizeJWTTenant(t *testing.T) {
	gin.SetMode(gin.TestMode)
	jwtSvc := service.NewJWTService()
	past := time.Now().Add(-time.Hour)
	active := entity.Tenant{Id: uuid.New(), Status: entity.TenantActive}
	suspended := entity.Tenant{Id: uuid.New(), Status: entity.TenantSuspended}
	expired := entity.Tenant{Id: uuid.New(), Status: entity.TenantTrial, TrialEndsAt: &past}
	users := map[string]entity.User{
		"active": {Id: uuid.New(), TenantId: active.Id}, "suspended": {Id: uuid.New(), TenantId: suspended.Id},
		"expired": {Id: uuid.New(), TenantId: expired.Id}, "deleted": {Id: uuid.New(), TenantId: active.Id},
	}
	tenants := fakeTenants{byUser: map[uuid.UUID]entity.Tenant{
		users["active"].Id: active, users["suspended"].Id: suspended, users["expired"].Id: expired,
	}}

	r := gin.New()
	auth := r.Group("/api/v1", AuthorizeJWT(jwtSvc, tenants))
	handler := func(c *gin.Context) {
		tid, _ := helper.TenantID(c.Request.Context())
		c.JSON(http.StatusOK, gin.H{"tenant": tid.String()})
	}
	auth.GET("/stations", handler)
	auth.GET("/auth/me", handler)

	call := func(path, token string) (int, map[string]any) {
		req := httptest.NewRequest(http.MethodGet, path, nil)
		req.Header.Set("Authorization", "Bearer "+token)
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)
		var body map[string]any
		_ = json.Unmarshal(w.Body.Bytes(), &body)
		return w.Code, body
	}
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

	// Masa uji coba habis: tidak diblokir kecuali TRIAL_ENFORCE=true.
	if code, _ := call("/api/v1/stations", token("expired")); code != 200 {
		t.Fatalf("trial habis tanpa TRIAL_ENFORCE harus lolos, dapat %d", code)
	}
	t.Setenv("TRIAL_ENFORCE", "true")
	if code, body := call("/api/v1/stations", token("expired")); code != http.StatusPaymentRequired || body["error"].(map[string]any)["code"] != "TRIAL_EXPIRED" {
		t.Fatalf("trial habis dengan TRIAL_ENFORCE harus 402: %d %v", code, body)
	}
	if code, _ := call("/api/v1/auth/me", token("expired")); code != 200 {
		t.Fatalf("/auth/me tetap boleh saat trial habis, dapat %d", code)
	}
}
