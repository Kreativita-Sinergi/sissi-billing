package middleware

import (
	"net/http"
	"strings"

	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/service"

	"github.com/gin-gonic/gin"
	"github.com/golang-jwt/jwt/v5"
)

// bearerToken membaca token dari header Authorization, atau dari query
// ?token= untuk koneksi WebSocket (header tidak bisa diatur di sana).
func bearerToken(c *gin.Context) string {
	if h := c.GetHeader("Authorization"); strings.HasPrefix(h, "Bearer ") {
		return strings.TrimPrefix(h, "Bearer ")
	}
	return c.Query("token")
}

func AuthorizeJWT(jwtService service.JWTService) gin.HandlerFunc {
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
		c.Set("user_id", userID)
		c.Set("user_name", name)
		c.Set("role", role)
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

// AuthorizeDevice untuk aplikasi TV: header X-Device-Token atau ?token=.
func AuthorizeDevice(devices service.DeviceService) gin.HandlerFunc {
	return func(c *gin.Context) {
		token := c.GetHeader("X-Device-Token")
		if token == "" {
			token = c.Query("token")
		}
		device, err := devices.Authenticate(c.Request.Context(), token)
		if err != nil {
			helper.RespondError(c, err, "X-Device-Token")
			c.Abort()
			return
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
