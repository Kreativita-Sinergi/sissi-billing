package controller

import (
	"net/http"
	"time"

	"sissi-billing/data/request"
	"sissi-billing/data/response"
	"sissi-billing/helper"
	"sissi-billing/service"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
)

type MemberBookingController interface {
	ListMembers(ctx *gin.Context)
	MemberDetail(ctx *gin.Context)
	CreateMember(ctx *gin.Context)
	UpdateMember(ctx *gin.Context)
	DeleteMember(ctx *gin.Context)
	Topup(ctx *gin.Context)
	Adjust(ctx *gin.Context)
	MemberPoints(ctx *gin.Context)
	RedeemPoints(ctx *gin.Context)

	ListBookings(ctx *gin.Context)
	CreateBooking(ctx *gin.Context)
	UpdateBooking(ctx *gin.Context)
	CancelBooking(ctx *gin.Context)
	NoShowBooking(ctx *gin.Context)
	CheckIn(ctx *gin.Context)

	CreateRateRule(ctx *gin.Context)
	UpdateRateRule(ctx *gin.Context)
	DeleteRateRule(ctx *gin.Context)
}

type memberBookingController struct {
	members  service.MemberService
	bookings service.BookingService
	catalog  service.CatalogService
}

func NewMemberBookingController(members service.MemberService, bookings service.BookingService, catalog service.CatalogService) MemberBookingController {
	return &memberBookingController{members: members, bookings: bookings, catalog: catalog}
}

func (c *memberBookingController) ListMembers(ctx *gin.Context) {
	handleList(ctx, func() ([]response.MemberResponse, error) {
		return c.members.List(ctx.Request.Context(), ctx.Query("search"))
	})
}

func (c *memberBookingController) MemberDetail(ctx *gin.Context) {
	handleID(ctx, "!OK", func(id uuid.UUID) (response.MemberDetailResponse, error) {
		return c.members.Detail(ctx.Request.Context(), id)
	})
}

func (c *memberBookingController) CreateMember(ctx *gin.Context) {
	handleBody(ctx, http.StatusCreated, "Member ditambahkan", func(in request.MemberRequest) (response.MemberResponse, error) {
		return c.members.Create(ctx.Request.Context(), in)
	})
}

func (c *memberBookingController) UpdateMember(ctx *gin.Context) {
	handleIDBody(ctx, "Member diperbarui", func(id uuid.UUID, in request.MemberRequest) (response.MemberResponse, error) {
		return c.members.Update(ctx.Request.Context(), id, in)
	})
}

func (c *memberBookingController) DeleteMember(ctx *gin.Context) {
	handleDelete(ctx, "Member dihapus", func(id uuid.UUID) error { return c.members.Delete(ctx.Request.Context(), id) })
}

func (c *memberBookingController) Topup(ctx *gin.Context) {
	handleIDBody(ctx, "Saldo berhasil diisi", func(id uuid.UUID, in request.TopupRequest) (response.MemberDetailResponse, error) {
		return c.members.Topup(ctx.Request.Context(), helper.GetActor(ctx), id, in)
	})
}

func (c *memberBookingController) Adjust(ctx *gin.Context) {
	handleIDBody(ctx, "Saldo dikoreksi", func(id uuid.UUID, in request.AdjustBalanceRequest) (response.MemberDetailResponse, error) {
		return c.members.Adjust(ctx.Request.Context(), helper.GetActor(ctx), id, in)
	})
}

func (c *memberBookingController) MemberPoints(ctx *gin.Context) {
	handleID(ctx, "!OK", func(id uuid.UUID) ([]response.MemberPointLedgerResponse, error) {
		return c.members.Points(ctx.Request.Context(), id)
	})
}

func (c *memberBookingController) RedeemPoints(ctx *gin.Context) {
	handleIDBody(ctx, "Poin berhasil ditukar", func(id uuid.UUID, in request.RedeemPointsRequest) (response.RedeemPointsResponse, error) {
		return c.members.RedeemPoints(ctx.Request.Context(), helper.GetActor(ctx), id, in)
	})
}

// ListBookings: ?from&to (YYYY-MM-DD, inklusif). Default hari ini.
func (c *memberBookingController) ListBookings(ctx *gin.Context) {
	from, to, err := service.ParseRange(ctx.Query("from"), ctx.Query("to"))
	if err != nil {
		helper.RespondError(ctx, err, "from")
		return
	}
	from = time.Date(from.Year(), from.Month(), from.Day(), 0, 0, 0, 0, helper.Location)
	to = time.Date(to.Year(), to.Month(), to.Day(), 0, 0, 0, 0, helper.Location)
	handleList(ctx, func() ([]response.BookingResponse, error) { return c.bookings.List(ctx.Request.Context(), from, to) })
}

func (c *memberBookingController) CreateBooking(ctx *gin.Context) {
	handleBody(ctx, http.StatusCreated, "Booking dibuat", func(in request.BookingRequest) (response.BookingResponse, error) {
		return c.bookings.Create(ctx.Request.Context(), helper.GetActor(ctx), in)
	})
}

func (c *memberBookingController) UpdateBooking(ctx *gin.Context) {
	handleIDBody(ctx, "Booking diperbarui", func(id uuid.UUID, in request.BookingRequest) (response.BookingResponse, error) {
		return c.bookings.Update(ctx.Request.Context(), id, in)
	})
}

func (c *memberBookingController) CancelBooking(ctx *gin.Context) {
	handleID(ctx, "Booking dibatalkan", func(id uuid.UUID) (response.BookingResponse, error) {
		return c.bookings.Cancel(ctx.Request.Context(), id)
	})
}

func (c *memberBookingController) NoShowBooking(ctx *gin.Context) {
	handleID(ctx, "Booking ditandai tidak datang", func(id uuid.UUID) (response.BookingResponse, error) {
		return c.bookings.MarkNoShow(ctx.Request.Context(), id)
	})
}

// CheckIn: body opsional (StartSessionRequest) untuk mengganti mode billing.
func (c *memberBookingController) CheckIn(ctx *gin.Context) {
	id, ok := helper.MustParamUUID(ctx, "id")
	if !ok {
		return
	}
	var in *request.StartSessionRequest
	if ctx.Request.ContentLength > 2 {
		var body request.StartSessionRequest
		if err := ctx.ShouldBindJSON(&body); err != nil {
			helper.RespondBindError(ctx, err)
			return
		}
		in = &body
	}
	res, err := c.bookings.CheckIn(ctx.Request.Context(), helper.GetActor(ctx), id, in)
	if err != nil {
		helper.RespondError(ctx, err, "booking")
		return
	}
	ctx.JSON(http.StatusOK, helper.BuildResponse(true, "Pelanggan check-in, sesi dimulai", res))
}

func (c *memberBookingController) CreateRateRule(ctx *gin.Context) {
	handleIDBody(ctx, "Aturan tarif ditambahkan", func(id uuid.UUID, in request.RateRuleRequest) (response.RateRuleResponse, error) {
		return c.catalog.CreateRateRule(ctx.Request.Context(), id, in)
	})
}

func (c *memberBookingController) UpdateRateRule(ctx *gin.Context) {
	handleIDBody(ctx, "Aturan tarif diperbarui", func(id uuid.UUID, in request.RateRuleRequest) (response.RateRuleResponse, error) {
		return c.catalog.UpdateRateRule(ctx.Request.Context(), id, in)
	})
}

func (c *memberBookingController) DeleteRateRule(ctx *gin.Context) {
	handleDelete(ctx, "Aturan tarif dihapus", func(id uuid.UUID) error { return c.catalog.DeleteRateRule(ctx.Request.Context(), id) })
}
