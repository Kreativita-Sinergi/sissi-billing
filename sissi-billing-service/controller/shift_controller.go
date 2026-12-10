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

type ShiftController interface {
	Current(ctx *gin.Context)
	Open(ctx *gin.Context)
	Close(ctx *gin.Context)
	History(ctx *gin.Context)
	ApproveCall(ctx *gin.Context)
}

type shiftController struct {
	shifts   service.ShiftService
	sessions service.SessionService
}

func NewShiftController(shifts service.ShiftService, sessions service.SessionService) ShiftController {
	return &shiftController{shifts: shifts, sessions: sessions}
}

// Current: data = null bila tidak ada shift terbuka.
func (c *shiftController) Current(ctx *gin.Context) {
	res, err := c.shifts.Current(ctx.Request.Context())
	if err != nil {
		helper.RespondError(ctx, err, "shift")
		return
	}
	ctx.JSON(http.StatusOK, helper.Response{Status: true, Message: "!OK", Data: res})
}

func (c *shiftController) Open(ctx *gin.Context) {
	handleBody(ctx, http.StatusCreated, "Shift dibuka", func(in request.OpenShiftRequest) (response.ShiftResponse, error) {
		return c.shifts.Open(ctx.Request.Context(), helper.GetActor(ctx), in)
	})
}

func (c *shiftController) Close(ctx *gin.Context) {
	handleBody(ctx, http.StatusOK, "Shift ditutup", func(in request.CloseShiftRequest) (response.ShiftResponse, error) {
		return c.shifts.Close(ctx.Request.Context(), helper.GetActor(ctx), in)
	})
}

func (c *shiftController) History(ctx *gin.Context) {
	from, to, err := service.ParseRange(ctx.Query("from"), ctx.Query("to"))
	if err != nil {
		helper.RespondError(ctx, err, "from")
		return
	}
	handleList(ctx, func() ([]response.ShiftResponse, error) { return c.shifts.History(ctx.Request.Context(), from, to) })
}

func (c *shiftController) ApproveCall(ctx *gin.Context) {
	handleID(ctx, "Permintaan disetujui", func(id uuid.UUID) (response.DeviceCallResponse, error) {
		return c.sessions.ApproveCall(ctx.Request.Context(), helper.GetActor(ctx), id)
	})
}
