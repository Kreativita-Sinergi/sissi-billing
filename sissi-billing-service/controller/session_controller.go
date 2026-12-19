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

type SessionController interface {
	Detail(ctx *gin.Context)
	History(ctx *gin.Context)
	Extend(ctx *gin.Context)
	Pause(ctx *gin.Context)
	Resume(ctx *gin.Context)
	Stop(ctx *gin.Context)
	Move(ctx *gin.Context)
	Cancel(ctx *gin.Context)
	AddOrder(ctx *gin.Context)
	RemoveOrder(ctx *gin.Context)
	Checkout(ctx *gin.Context)
	Pay(ctx *gin.Context)
}

type sessionController struct{ service service.SessionService }

func NewSessionController(s service.SessionService) SessionController {
	return &sessionController{service: s}
}

func (c *sessionController) Detail(ctx *gin.Context) {
	handleID(ctx, "!OK", func(id uuid.UUID) (response.SessionResponse, error) {
		return c.service.Detail(ctx.Request.Context(), id)
	})
}

func (c *sessionController) History(ctx *gin.Context) {
	from, to, err := service.ParseRange(ctx.Query("from"), ctx.Query("to"))
	if err != nil {
		helper.RespondError(ctx, err, "from")
		return
	}
	handleList(ctx, func() ([]response.SessionResponse, error) { return c.service.History(ctx.Request.Context(), from, to) })
}

func (c *sessionController) Extend(ctx *gin.Context) {
	handleIDBody(ctx, "Waktu ditambah", func(id uuid.UUID, in request.ExtendSessionRequest) (response.StationResponse, error) {
		return c.service.Extend(ctx.Request.Context(), helper.GetActor(ctx), id, in)
	})
}

func (c *sessionController) Pause(ctx *gin.Context) {
	handleID(ctx, "Sesi dijeda", func(id uuid.UUID) (response.StationResponse, error) {
		return c.service.Pause(ctx.Request.Context(), helper.GetActor(ctx), id)
	})
}

func (c *sessionController) Resume(ctx *gin.Context) {
	handleID(ctx, "Sesi dilanjutkan", func(id uuid.UUID) (response.StationResponse, error) {
		return c.service.Resume(ctx.Request.Context(), helper.GetActor(ctx), id)
	})
}

func (c *sessionController) Stop(ctx *gin.Context) {
	handleID(ctx, "Sesi dihentikan", func(id uuid.UUID) (response.StationResponse, error) {
		return c.service.Stop(ctx.Request.Context(), helper.GetActor(ctx), id)
	})
}

func (c *sessionController) Move(ctx *gin.Context) {
	handleIDBody(ctx, "Sesi dipindah", func(id uuid.UUID, in request.MoveSessionRequest) (response.StationResponse, error) {
		return c.service.Move(ctx.Request.Context(), helper.GetActor(ctx), id, in)
	})
}

func (c *sessionController) Cancel(ctx *gin.Context) {
	handleID(ctx, "Sesi dibatalkan", func(id uuid.UUID) (response.StationResponse, error) {
		return c.service.Cancel(ctx.Request.Context(), helper.GetActor(ctx), id)
	})
}

func (c *sessionController) AddOrder(ctx *gin.Context) {
	handleIDBody(ctx, "Pesanan ditambahkan", func(id uuid.UUID, in request.SessionOrderRequest) (response.SessionResponse, error) {
		return c.service.AddOrder(ctx.Request.Context(), helper.GetActor(ctx), id, in)
	})
}

func (c *sessionController) RemoveOrder(ctx *gin.Context) {
	orderID, ok := helper.MustParamUUID(ctx, "orderId")
	if !ok {
		return
	}
	handleID(ctx, "Pesanan dihapus", func(id uuid.UUID) (response.SessionResponse, error) {
		return c.service.RemoveOrder(ctx.Request.Context(), helper.GetActor(ctx), id, orderID)
	})
}

func (c *sessionController) Checkout(ctx *gin.Context) {
	id, ok := helper.MustParamUUID(ctx, "id")
	if !ok {
		return
	}
	handleBody(ctx, http.StatusCreated, "Pembayaran berhasil", func(in request.CheckoutRequest) (response.TransactionResponse, error) {
		return c.service.Checkout(ctx.Request.Context(), helper.GetActor(ctx), id, in)
	})
}

// Pay: lunasi tagihan sesi tanpa menghentikannya (bayar di muka).
func (c *sessionController) Pay(ctx *gin.Context) {
	handleIDBody(ctx, "Pembayaran diterima", func(id uuid.UUID, in request.CheckoutRequest) (response.StationResponse, error) {
		return c.service.Pay(ctx.Request.Context(), helper.GetActor(ctx), id, in)
	})
}
