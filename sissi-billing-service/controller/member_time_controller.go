package controller

import (
	"sissi-billing/data/request"
	"sissi-billing/data/response"
	"sissi-billing/helper"
	"sissi-billing/service"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
)

// MemberTimeController: beli & koreksi saldo waktu main member.
type MemberTimeController interface {
	Buy(ctx *gin.Context)
	Adjust(ctx *gin.Context)
}

type memberTimeController struct{ svc service.MemberTimeService }

func NewMemberTimeController(svc service.MemberTimeService) MemberTimeController {
	return &memberTimeController{svc: svc}
}

func (c *memberTimeController) Buy(ctx *gin.Context) {
	handleIDBody(ctx, "Saldo waktu bertambah", func(id uuid.UUID, in request.BuyMemberTimeRequest) (response.TransactionResponse, error) {
		return c.svc.Buy(ctx.Request.Context(), helper.GetActor(ctx), id, in)
	})
}

func (c *memberTimeController) Adjust(ctx *gin.Context) {
	handleIDBody(ctx, "Saldo waktu dikoreksi", func(id uuid.UUID, in request.AdjustMemberTimeRequest) (response.MemberResponse, error) {
		return c.svc.Adjust(ctx.Request.Context(), helper.GetActor(ctx), id, in)
	})
}
