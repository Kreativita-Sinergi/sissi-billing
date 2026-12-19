package controller

import (
	"net/http"

	"sissi-billing/data/request"
	"sissi-billing/data/response"
	"sissi-billing/helper"
	"sissi-billing/service"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
)

type CatalogController interface {
	GetSetting(ctx *gin.Context)
	SaveSetting(ctx *gin.Context)
	GetQris(ctx *gin.Context)
	SaveQris(ctx *gin.Context)
	DeleteQris(ctx *gin.Context)
	GetTvBackground(ctx *gin.Context)
	SaveTvBackground(ctx *gin.Context)
	DeleteTvImage(ctx *gin.Context)
	DeviceTvBackground(ctx *gin.Context)
	ListRatePlans(ctx *gin.Context)
	CreateRatePlan(ctx *gin.Context)
	UpdateRatePlan(ctx *gin.Context)
	DeleteRatePlan(ctx *gin.Context)
	ListPackages(ctx *gin.Context)
	CreatePackage(ctx *gin.Context)
	UpdatePackage(ctx *gin.Context)
	DeletePackage(ctx *gin.Context)
	ListProducts(ctx *gin.Context)
	CreateProduct(ctx *gin.Context)
	UpdateProduct(ctx *gin.Context)
	DeleteProduct(ctx *gin.Context)
}

type catalogController struct{ service service.CatalogService }

func NewCatalogController(s service.CatalogService) CatalogController {
	return &catalogController{service: s}
}

func (c *catalogController) GetSetting(ctx *gin.Context) {
	handleList(ctx, func() (response.SettingResponse, error) { return c.service.GetSetting(ctx.Request.Context()) })
}

func (c *catalogController) SaveSetting(ctx *gin.Context) {
	handleBody(ctx, http.StatusOK, "Pengaturan disimpan", func(in request.SettingRequest) (response.SettingResponse, error) {
		return c.service.SaveSetting(ctx.Request.Context(), in)
	})
}

func (c *catalogController) GetQris(ctx *gin.Context) {
	handleList(ctx, func() (response.QrisResponse, error) { return c.service.GetQris(ctx.Request.Context()) })
}

func (c *catalogController) SaveQris(ctx *gin.Context) {
	handleBody(ctx, http.StatusOK, "QRIS disimpan", func(in request.QrisRequest) (response.QrisResponse, error) {
		return c.service.SaveQris(ctx.Request.Context(), in.Image)
	})
}

func (c *catalogController) DeleteQris(ctx *gin.Context) {
	if _, err := c.service.SaveQris(ctx.Request.Context(), ""); err != nil {
		helper.RespondError(ctx, err, "")
		return
	}
	ctx.JSON(http.StatusOK, helper.BuildResponse(true, "QRIS dihapus", gin.H{}))
}

func (c *catalogController) GetTvBackground(ctx *gin.Context) {
	handleList(ctx, func() (response.TvBackgroundResponse, error) { return c.service.GetTvBackground(ctx.Request.Context()) })
}

func (c *catalogController) SaveTvBackground(ctx *gin.Context) {
	handleBody(ctx, http.StatusOK, "Background TV disimpan", func(in request.TvBackgroundRequest) (response.TvBackgroundResponse, error) {
		return c.service.SaveTvBackground(ctx.Request.Context(), in)
	})
}

func (c *catalogController) DeleteTvImage(ctx *gin.Context) {
	res, err := c.service.DeleteTvImage(ctx.Request.Context())
	if err != nil {
		helper.RespondError(ctx, err, "")
		return
	}
	ctx.JSON(http.StatusOK, helper.BuildResponse(true, "Gambar background dihapus", res))
}

// DeviceTvBackground mengirim gambar background upload apa adanya ke TV.
// TV memanggilnya dengan ?v=<image_version>, jadi boleh di-cache lama.
func (c *catalogController) DeviceTvBackground(ctx *gin.Context) {
	if currentDevice(ctx).TenantId == nil {
		helper.RespondError(ctx, helper.NewNotFound("TV belum dipasangkan"), "")
		return
	}
	img, mime, err := c.service.TvImage(ctx.Request.Context())
	if err != nil {
		helper.RespondError(ctx, err, "")
		return
	}
	ctx.Header("Cache-Control", "private, max-age=31536000, immutable")
	ctx.Data(http.StatusOK, mime, img)
}

func (c *catalogController) ListRatePlans(ctx *gin.Context) {
	handleList(ctx, func() ([]response.RatePlanResponse, error) { return c.service.ListRatePlans(ctx.Request.Context()) })
}

func (c *catalogController) CreateRatePlan(ctx *gin.Context) {
	handleBody(ctx, http.StatusCreated, "Tarif ditambahkan", func(in request.RatePlanRequest) (response.RatePlanResponse, error) {
		return c.service.CreateRatePlan(ctx.Request.Context(), in)
	})
}

func (c *catalogController) UpdateRatePlan(ctx *gin.Context) {
	handleIDBody(ctx, "Tarif diperbarui", func(id uuid.UUID, in request.RatePlanRequest) (response.RatePlanResponse, error) {
		return c.service.UpdateRatePlan(ctx.Request.Context(), id, in)
	})
}

func (c *catalogController) DeleteRatePlan(ctx *gin.Context) {
	handleDelete(ctx, "Tarif dihapus", func(id uuid.UUID) error { return c.service.DeleteRatePlan(ctx.Request.Context(), id) })
}

func (c *catalogController) ListPackages(ctx *gin.Context) {
	handleList(ctx, func() ([]response.PackageResponse, error) { return c.service.ListPackages(ctx.Request.Context()) })
}

func (c *catalogController) CreatePackage(ctx *gin.Context) {
	handleBody(ctx, http.StatusCreated, "Paket ditambahkan", func(in request.PackageRequest) (response.PackageResponse, error) {
		return c.service.CreatePackage(ctx.Request.Context(), in)
	})
}

func (c *catalogController) UpdatePackage(ctx *gin.Context) {
	handleIDBody(ctx, "Paket diperbarui", func(id uuid.UUID, in request.PackageRequest) (response.PackageResponse, error) {
		return c.service.UpdatePackage(ctx.Request.Context(), id, in)
	})
}

func (c *catalogController) DeletePackage(ctx *gin.Context) {
	handleDelete(ctx, "Paket dihapus", func(id uuid.UUID) error { return c.service.DeletePackage(ctx.Request.Context(), id) })
}

func (c *catalogController) ListProducts(ctx *gin.Context) {
	handleList(ctx, func() ([]response.ProductResponse, error) { return c.service.ListProducts(ctx.Request.Context()) })
}

func (c *catalogController) CreateProduct(ctx *gin.Context) {
	handleBody(ctx, http.StatusCreated, "Produk ditambahkan", func(in request.ProductRequest) (response.ProductResponse, error) {
		return c.service.CreateProduct(ctx.Request.Context(), in)
	})
}

func (c *catalogController) UpdateProduct(ctx *gin.Context) {
	handleIDBody(ctx, "Produk diperbarui", func(id uuid.UUID, in request.ProductRequest) (response.ProductResponse, error) {
		return c.service.UpdateProduct(ctx.Request.Context(), id, in)
	})
}

func (c *catalogController) DeleteProduct(ctx *gin.Context) {
	handleDelete(ctx, "Produk dihapus", func(id uuid.UUID) error { return c.service.DeleteProduct(ctx.Request.Context(), id) })
}
