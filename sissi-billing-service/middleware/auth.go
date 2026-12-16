package middleware

import (
	"net/http"
	"strings"
	"time"

	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/service"

	"github.com/gin-gonic/gin"
	"github.com/golang-jwt/jwt/v5"
	"github.com/google/uuid"
)

// bearerToken membaca token dari header Authorization, atau dari query
// ?token= untuk koneksi WebSocket (header tidak bisa diatur di sana).
func bearerToken(c *gin.Context) string {
	if h := c.GetHeader("Authorization"); strings.HasPrefix(h, "Bearer ") {
		return strings.TrimPrefix(h, "Bearer ")
	}
	return c.Query("token")
}

// Trial / langganan habis (hanya bila pemblokiran menyala: pengaturan
// platform enforce_expiry atau env TRIAL_ENFORCE=true) hanya memblokir
// PERUBAHAN data. Membaca (GET) tetap boleh supaya rental masih bisa melihat
// data & laporannya dan aplikasi bisa menampilkan statusnya. Ganti password
// juga tetap boleh.
var pathAllowedWhenExpired = map[string]bool{
	"/api/v1/auth/change-password": true,
	// TV melaporkan daftar input HDMI-nya sendiri (bukan perubahan rental).
	"/api/v1/device/inputs":            true,
	"/api/v1/device/tv-control/result": true,
}

// expiryAllows: request tetap boleh walau trial / langganan habis.
func expiryAllows(c *gin.Context) bool {
	switch c.Request.Method {
	case http.MethodGet, http.MethodHead, http.MethodOptions:
		return true
	}
	return pathAllowedWhenExpired[c.FullPath()]
}

// Rental "mirror" di cloud adalah salinan dari server lokal di rental: hanya
// boleh dibaca. Pengecualian: akun sendiri & mengatur/memutus sinkron.
var pathAllowedForMirror = map[string]bool{
	"/api/v1/auth/change-password":     true,
	"/api/v1/sync/key":                 true,
	"/api/v1/sync/unlink":              true,
	"/api/v1/device/inputs":            true,
	"/api/v1/device/specs":             true,
	"/api/v1/device/tv-control/result": true,
}

// CodeMirrorReadOnly: perubahan data ditolak di rental mirror.
const CodeMirrorReadOnly = "MIRROR_READ_ONLY"

var errMirrorReadOnly = &helper.AppError{
	Status: http.StatusConflict, Code: CodeMirrorReadOnly,
	Message: "Data rental ini disalin dari server di rental (mode pantau). Ubah data lewat kasir di rental.",
}

// checkTenant: nil bila request boleh lanjut untuk rental ini.
func checkTenant(c *gin.Context, tenants service.TenantService, tenant entity.Tenant) error {
	if tenant.SyncMode == entity.SyncModeMirror && !expiryAllows(c) && !pathAllowedForMirror[c.FullPath()] {
		return errMirrorReadOnly
	}
	err := tenants.CheckAccess(c.Request.Context(), tenant, time.Now())
	if err != nil && service.IsExpiryError(err) && expiryAllows(c) {
		return nil
	}
	return err
}

// pathAllowedForPlatform: akun di tenant platform (tim Sissi, bukan rental)
// hanya memakai profil, ganti password, dan /admin/*. Rute rental lain
// ditolak supaya tenant platform tidak pernah berisi stasiun, TV, kasir, dll.
func pathAllowedForPlatform(path string) bool {
	return path == "/api/v1/auth/me" || path == "/api/v1/auth/change-password" ||
		strings.HasPrefix(path, "/api/v1/admin/")
}

// CodePlatformAccount: rute rental dipanggil oleh akun Admin Sissi.
const CodePlatformAccount = "PLATFORM_ACCOUNT"

// withTenant memasang tenant ke context request; semua repository membaca
// tenant dari sini.
func withTenant(c *gin.Context, tenantID uuid.UUID) {
	c.Set("tenant_id", tenantID.String())
	c.Request = c.Request.WithContext(helper.WithTenant(c.Request.Context(), tenantID))
}

func abortWith(c *gin.Context, err error, field string) {
	helper.RespondError(c, err, field)
	c.Abort()
}

// AuthorizeJWT memeriksa token login, lalu mengambil tenant dari akun di
// database (bukan hanya dari token): akun yang dihapus/dinonaktifkan langsung
// kehilangan akses, dan token lama tanpa tenant_id tetap bekerja.
func AuthorizeJWT(jwtService service.JWTService, tenants service.TenantService) gin.HandlerFunc {
	return func(c *gin.Context) {
		tokenString := bearerToken(c)
		if tokenString == "" {
			c.AbortWithStatusJSON(http.StatusUnauthorized, helper.BuildErrorResponse(
				"Silakan login dulu", "UNAUTHORIZED", "Authorization", "No valid Bearer token found", nil))
			return
		}
		token, err := jwtService.ValidateToken(tokenString)
		if err != nil || !token.Valid {
			c.AbortWithStatusJSON(http.StatusUnauthorized, helper.BuildErrorResponse(
				"Sesi login berakhir, silakan login ulang", "INVALID_TOKEN", "Authorization", "token tidak valid", nil))
			return
		}
		claims := token.Claims.(jwt.MapClaims)
		userID, _ := claims["user_id"].(string)
		name, _ := claims["name"].(string)
		role, _ := claims["role"].(string)
		uid, err := uuid.Parse(userID)
		if err != nil {
			abortWith(c, helper.NewUnauthorized("Sesi login berakhir, silakan login ulang"), "Authorization")
			return
		}
		tenant, err := tenants.ForUser(c.Request.Context(), uid)
		if err != nil {
			abortWith(c, err, "Authorization")
			return
		}
		if claimed, _ := claims["tenant_id"].(string); claimed != "" && claimed != tenant.Id.String() {
			abortWith(c, helper.NewUnauthorized("Sesi login berakhir, silakan login ulang"), "Authorization")
			return
		}
		if err := checkTenant(c, tenants, tenant); err != nil {
			abortWith(c, err, "tenant")
			return
		}
		if tenant.IsPlatform() && !pathAllowedForPlatform(c.FullPath()) {
			c.AbortWithStatusJSON(http.StatusForbidden, helper.BuildErrorResponse(
				"Akun Admin Sissi hanya untuk halaman Admin Sissi", CodePlatformAccount, "tenant", "platform account", nil))
			return
		}
		c.Set("user_id", userID)
		c.Set("user_name", name)
		c.Set("role", role)
		// Akses kasir per jenis stasiun dibaca dari database supaya perubahan
		// oleh pemilik langsung berlaku tanpa login ulang.
		scope := entity.ScopeAll
		if role != entity.RoleOwner {
			if scope, err = tenants.UserScope(c.Request.Context(), uid); err != nil {
				scope = entity.ScopeAll
			}
		}
		c.Set("station_scope", scope)
		withTenant(c, tenant.Id)
		c.Next()
	}
}

// OwnerOnly membatasi rute untuk pemilik (laporan sensitif, pengguna,
// pengaturan, pembatalan transaksi).
func OwnerOnly() gin.HandlerFunc {
	return func(c *gin.Context) {
		if c.GetString("role") != entity.RoleOwner {
			c.AbortWithStatusJSON(http.StatusForbidden, helper.BuildErrorResponse(
				"Hanya pemilik yang boleh melakukan ini", "FORBIDDEN", "role", "owner only", nil))
			return
		}
		c.Next()
	}
}

// RequirePlatformAdmin membatasi rute /admin untuk tim Sissi: akun aktif di
// tenant platform. Dipasang setelah AuthorizeJWT; akun dicek ulang ke
// database setiap request, bukan dari token.
func RequirePlatformAdmin(admin service.AdminService) gin.HandlerFunc {
	return func(c *gin.Context) {
		ok, err := admin.IsPlatformAdmin(c.Request.Context(), helper.GetActor(c).Id)
		if err != nil {
			abortWith(c, err, "Authorization")
			return
		}
		if !ok {
			c.AbortWithStatusJSON(http.StatusForbidden, helper.BuildErrorResponse(
				"Halaman ini khusus Admin Sissi", "FORBIDDEN", "user", "platform admin only", nil))
			return
		}
		c.Next()
	}
}

// AuthorizeDevice untuk aplikasi TV: header X-Device-Token atau ?token=.
// Tenant request = tenant TV itu; TV yang belum dipasangkan tidak punya
// tenant (hanya bisa melihat status netral & kode pairing-nya).
func AuthorizeDevice(devices service.DeviceService, tenants service.TenantService) gin.HandlerFunc {
	return func(c *gin.Context) {
		token := c.GetHeader("X-Device-Token")
		if token == "" {
			token = c.Query("token")
		}
		device, err := devices.Authenticate(c.Request.Context(), token)
		if err != nil {
			abortWith(c, err, "X-Device-Token")
			return
		}
		if device.TenantId != nil {
			tenant, err := tenants.Find(c.Request.Context(), *device.TenantId)
			if err != nil {
				abortWith(c, err, "X-Device-Token")
				return
			}
			if err := checkTenant(c, tenants, tenant); err != nil {
				abortWith(c, err, "tenant")
				return
			}
			withTenant(c, tenant.Id)
		}
		c.Set("device", device)
		c.Next()
	}
}

func CORS() gin.HandlerFunc {
	return func(c *gin.Context) {
		c.Header("Access-Control-Allow-Origin", "*")
		c.Header("Access-Control-Allow-Headers", "Authorization, Content-Type, X-Device-Token")
		c.Header("Access-Control-Allow-Methods", "GET, POST, PUT, PATCH, DELETE, OPTIONS")
		if c.Request.Method == http.MethodOptions {
			c.AbortWithStatus(http.StatusNoContent)
			return
		}
		c.Next()
	}
}
