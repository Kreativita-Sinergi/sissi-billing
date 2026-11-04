package controller

import (
	"sissi-billing/data/response"
	"sissi-billing/helper"
	"sissi-billing/service"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
)

type OutageController interface {
	Pending(ctx *gin.Context)
	Resolve(ctx *gin.Context)
}

type outageController struct{ outages service.OutageService }

func NewOutageController(s service.OutageService) OutageController {
	return &outageController{outages: s}
}

type resolveOutageRequest struct {
	// true = waktu server mati diganti (tidak dihitung) · false = tetap dihitung.
	Compensate *bool `json:"compensate" binding:"required"`
}

func (c *outageController) Pending(ctx *gin.Context) {
	handleList(ctx, func() ([]response.OutageResponse, error) { return c.outages.Pending(ctx.Request.Context()) })
}

func (c *outageController) Resolve(ctx *gin.Context) {
	handleIDBody(ctx, "Keputusan disimpan", func(id uuid.UUID, in resolveOutageRequest) (response.OutageResponse, error) {
		return c.outages.Resolve(ctx.Request.Context(), helper.GetActor(ctx), id, *in.Compensate)
	})
}
