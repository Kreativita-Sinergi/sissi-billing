package controller

import (
	"net/http"

	"sissi-billing/data/request"
	"sissi-billing/helper"
	"sissi-billing/service"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
)

// AdminController: rute /admin untuk tim Sissi (lihat AdminService).
type AdminController interface {
	ListTenants(ctx *gin.Context)
	TenantDetail(ctx *gin.Context)
	UpdateTenant(ctx *gin.Context)
}

type adminController struct{ service service.AdminService }

func NewAdminController(s service.AdminService) AdminController { return &adminController{service: s} }

func (c *adminController) ListTenants(ctx *gin.Context) {
	handleList(ctx, func() (any, error) {
		return c.service.ListTenants(ctx.Request.Context(), ctx.Query("search"), ctx.Query("status"))
	})
}

func (c *adminController) TenantDetail(ctx *gin.Context) {
	handleID(ctx, "!OK", func(id uuid.UUID) (any, error) { return c.service.GetTenant(ctx.Request.Context(), id) })
}

func (c *adminController) UpdateTenant(ctx *gin.Context) {
	id, ok := helper.MustParamUUID(ctx, "id")
	if !ok {
		return
	}
	var input request.AdminTenantUpdateRequest
	if err := ctx.ShouldBindJSON(&input); err != nil {
		helper.RespondBindError(ctx, err)
		return
	}
	res, err := c.service.UpdateTenant(ctx.Request.Context(), helper.GetActor(ctx), id, input)
	if err != nil {
		helper.RespondError(ctx, err, "body")
		return
	}
	ctx.JSON(http.StatusOK, helper.BuildResponse(true, "Rental diperbarui", res))
}
