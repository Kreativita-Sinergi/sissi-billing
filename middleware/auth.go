package middleware

import (
	"errors"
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

// pathAllowedWhenTrialExpired: rute yang tetap boleh dipanggil saat masa uji
// coba habis (hanya berlaku bila TRIAL_ENFORCE=true), supaya aplikasi bisa
// menampilkan status rental.
var pathAllowedWhenTrialExpired = map[string]bool{"/api/v1/auth/me": true}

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
		if err := service.CheckTenantAccess(tenant, time.Now()); err != nil &&
			!(errors.Is(err, service.ErrTrialExpired) && pathAllowedWhenTrialExpired[c.FullPath()]) {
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

// RequirePlatformAdmin membatasi rute /admin untuk tim Sissi: akun di
// tenant platform yang username-nya ada di env PLATFORM_ADMINS. Dipasang setelah AuthorizeJWT; akun
// dicek ulang ke database (username bisa berubah), bukan dari token.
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
			if err := service.CheckTenantAccess(tenant, time.Now()); err != nil {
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
