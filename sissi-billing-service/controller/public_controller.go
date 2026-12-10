package controller

import (
	"net/http"

	"sissi-billing/data/request"
	"sissi-billing/helper"
	"sissi-billing/service"

	"github.com/gin-gonic/gin"
)

type PublicController interface {
	Overview(ctx *gin.Context)
	CreateBooking(ctx *gin.Context)
	TableStatus(ctx *gin.Context)
	TableOrder(ctx *gin.Context)
}

type publicController struct{ service service.PublicService }

func NewPublicController(s service.PublicService) PublicController {
	return &publicController{service: s}
}

func (c *publicController) Overview(ctx *gin.Context) {
	res, err := c.service.Overview(ctx.Request.Context(), ctx.Param("slug"), ctx.ClientIP())
	if err != nil {
		helper.RespondError(ctx, err, "rental")
		return
	}
	ctx.JSON(http.StatusOK, helper.BuildResponse(true, "!OK", res))
}

func (c *publicController) CreateBooking(ctx *gin.Context) {
	var in request.PublicBookingRequest
	if err := ctx.ShouldBindJSON(&in); err != nil {
		helper.RespondBindError(ctx, err)
		return
	}
	res, err := c.service.CreateBooking(ctx.Request.Context(), ctx.Param("slug"), in, ctx.ClientIP())
	if err != nil {
		helper.RespondError(ctx, err, "booking")
		return
	}
	ctx.JSON(http.StatusCreated, helper.BuildResponse(true, "Booking berhasil dikirim", res))
}

func (c *publicController) TableStatus(ctx *gin.Context) {
	res, err := c.service.TableStatus(ctx.Request.Context(), ctx.Param("slug"), ctx.Param("code"), ctx.ClientIP())
	if err != nil {
		helper.RespondError(ctx, err, "stasiun")
		return
	}
	ctx.JSON(http.StatusOK, helper.BuildResponse(true, "!OK", res))
}

func (c *publicController) TableOrder(ctx *gin.Context) {
	var in request.PublicTableOrderRequest
	if err := ctx.ShouldBindJSON(&in); err != nil {
		helper.RespondBindError(ctx, err)
		return
	}
	res, err := c.service.TableOrder(ctx.Request.Context(), ctx.Param("slug"), ctx.Param("code"), in, ctx.ClientIP())
	if err != nil {
		helper.RespondError(ctx, err, "pesanan")
		return
	}
	ctx.JSON(http.StatusCreated, helper.BuildResponse(true, "Permintaan dikirim ke kasir", res))
}
