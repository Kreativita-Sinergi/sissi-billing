package controller

import (
	"net/http"

	"sissi-billing/service"

	"github.com/gin-gonic/gin"
)

// PlatformController: data platform Sissi untuk publik (halaman depan) dan
// untuk aplikasi rental (pengumuman).
type PlatformController interface {
	// PublicConfig: GET /public/config tanpa login (di-cache 5 menit).
	PublicConfig(ctx *gin.Context)
	// Announcements: GET /announcements untuk akun rental.
	Announcements(ctx *gin.Context)
}

type platformController struct{ service service.PlatformService }

func NewPlatformController(s service.PlatformService) PlatformController {
	return &platformController{service: s}
}

func (c *platformController) PublicConfig(ctx *gin.Context) {
	res, err := c.service.PublicConfig(ctx.Request.Context())
	if err == nil {
		ctx.Header("Cache-Control", "public, max-age=300")
	}
	respond(ctx, http.StatusOK, "!OK", res, err, "")
}

func (c *platformController) Announcements(ctx *gin.Context) {
	handleList(ctx, func() (any, error) { return c.service.LiveAnnouncements(ctx.Request.Context()) })
}
