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
	Dashboard(ctx *gin.Context)
	ListTenants(ctx *gin.Context)
	TenantDetail(ctx *gin.Context)
	UpdateTenant(ctx *gin.Context)

	ListPayments(ctx *gin.Context)
	RecordPayment(ctx *gin.Context)
	DeletePayment(ctx *gin.Context)

	ResetUserPassword(ctx *gin.Context)
	SetUserActive(ctx *gin.Context)
	ListNotes(ctx *gin.Context)
	AddNote(ctx *gin.Context)
	DeleteNote(ctx *gin.Context)

	ListAnnouncements(ctx *gin.Context)
	CreateAnnouncement(ctx *gin.Context)
	UpdateAnnouncement(ctx *gin.Context)
	DeleteAnnouncement(ctx *gin.Context)
	GetSettings(ctx *gin.Context)
	SaveSettings(ctx *gin.Context)

	ListTeam(ctx *gin.Context)
	AddTeamMember(ctx *gin.Context)
	SetTeamMemberActive(ctx *gin.Context)
	ResetTeamMemberPassword(ctx *gin.Context)
	DeleteTeamMember(ctx *gin.Context)

	ListAudit(ctx *gin.Context)
}

type adminController struct{ service service.AdminService }

func NewAdminController(s service.AdminService) AdminController { return &adminController{service: s} }

// twoIDs membaca :id (rental) dan :sub (pembayaran / akun / catatan).
func twoIDs(ctx *gin.Context, sub string) (uuid.UUID, uuid.UUID, bool) {
	id, ok := helper.MustParamUUID(ctx, "id")
	if !ok {
		return uuid.Nil, uuid.Nil, false
	}
	other, ok := helper.MustParamUUID(ctx, sub)
	return id, other, ok
}

func respond(ctx *gin.Context, status int, message string, res any, err error, field string) {
	if err != nil {
		helper.RespondError(ctx, err, field)
		return
	}
	ctx.JSON(status, helper.BuildResponse(true, message, res))
}

func (c *adminController) Dashboard(ctx *gin.Context) {
	handleList(ctx, func() (any, error) { return c.service.Dashboard(ctx.Request.Context()) })
}

func (c *adminController) ListTenants(ctx *gin.Context) {
	handleList(ctx, func() (any, error) {
		return c.service.ListTenants(ctx.Request.Context(), ctx.Query("search"), ctx.Query("status"))
	})
}

func (c *adminController) TenantDetail(ctx *gin.Context) {
	handleID(ctx, "!OK", func(id uuid.UUID) (any, error) { return c.service.GetTenant(ctx.Request.Context(), id) })
}

func (c *adminController) UpdateTenant(ctx *gin.Context) {
	handleIDBody(ctx, "Rental diperbarui", func(id uuid.UUID, in request.AdminTenantUpdateRequest) (any, error) {
		return c.service.UpdateTenant(ctx.Request.Context(), helper.GetActor(ctx), id, in)
	})
}

// ── Langganan ────────────────────────────────────────────────────────────

func (c *adminController) ListPayments(ctx *gin.Context) {
	handleID(ctx, "!OK", func(id uuid.UUID) (any, error) { return c.service.ListPayments(ctx.Request.Context(), id) })
}

func (c *adminController) RecordPayment(ctx *gin.Context) {
	id, ok := helper.MustParamUUID(ctx, "id")
	if !ok {
		return
	}
	handleBody(ctx, http.StatusCreated, "Pembayaran langganan dicatat", func(in request.AdminPaymentRequest) (any, error) {
		return c.service.RecordPayment(ctx.Request.Context(), helper.GetActor(ctx), id, in)
	})
}

func (c *adminController) DeletePayment(ctx *gin.Context) {
	id, paymentID, ok := twoIDs(ctx, "paymentId")
	if !ok {
		return
	}
	res, err := c.service.DeletePayment(ctx.Request.Context(), helper.GetActor(ctx), id, paymentID)
	respond(ctx, http.StatusOK, "Pembayaran dihapus", res, err, "id")
}

// ── Bantuan pemilik ──────────────────────────────────────────────────────

func (c *adminController) ResetUserPassword(ctx *gin.Context) {
	id, userID, ok := twoIDs(ctx, "userId")
	if !ok {
		return
	}
	res, err := c.service.ResetUserPassword(ctx.Request.Context(), helper.GetActor(ctx), id, userID)
	// Password sementara hanya ada di respons ini: jangan sampai tersimpan di cache.
	ctx.Header("Cache-Control", "no-store")
	respond(ctx, http.StatusOK, "Password sementara dibuat", res, err, "userId")
}

func (c *adminController) SetUserActive(ctx *gin.Context) {
	id, userID, ok := twoIDs(ctx, "userId")
	if !ok {
		return
	}
	handleBody(ctx, http.StatusOK, "Akun diperbarui", func(in request.AdminUserActiveRequest) (any, error) {
		return c.service.SetUserActive(ctx.Request.Context(), helper.GetActor(ctx), id, userID, *in.IsActive)
	})
}

func (c *adminController) ListNotes(ctx *gin.Context) {
	handleID(ctx, "!OK", func(id uuid.UUID) (any, error) { return c.service.ListNotes(ctx.Request.Context(), id) })
}

func (c *adminController) AddNote(ctx *gin.Context) {
	id, ok := helper.MustParamUUID(ctx, "id")
	if !ok {
		return
	}
	handleBody(ctx, http.StatusCreated, "Catatan disimpan", func(in request.AdminNoteRequest) (any, error) {
		return c.service.AddNote(ctx.Request.Context(), helper.GetActor(ctx), id, in)
	})
}

func (c *adminController) DeleteNote(ctx *gin.Context) {
	id, noteID, ok := twoIDs(ctx, "noteId")
	if !ok {
		return
	}
	err := c.service.DeleteNote(ctx.Request.Context(), helper.GetActor(ctx), id, noteID)
	respond(ctx, http.StatusOK, "Catatan dihapus", nil, err, "noteId")
}

// ── Pengumuman & pengaturan ──────────────────────────────────────────────

func (c *adminController) ListAnnouncements(ctx *gin.Context) {
	handleList(ctx, func() (any, error) { return c.service.ListAnnouncements(ctx.Request.Context()) })
}

func (c *adminController) CreateAnnouncement(ctx *gin.Context) {
	handleBody(ctx, http.StatusCreated, "Pengumuman dibuat", func(in request.AnnouncementRequest) (any, error) {
		return c.service.CreateAnnouncement(ctx.Request.Context(), helper.GetActor(ctx), in)
	})
}

func (c *adminController) UpdateAnnouncement(ctx *gin.Context) {
	handleIDBody(ctx, "Pengumuman disimpan", func(id uuid.UUID, in request.AnnouncementRequest) (any, error) {
		return c.service.UpdateAnnouncement(ctx.Request.Context(), helper.GetActor(ctx), id, in)
	})
}

func (c *adminController) DeleteAnnouncement(ctx *gin.Context) {
	handleDelete(ctx, "Pengumuman dihapus", func(id uuid.UUID) error {
		return c.service.DeleteAnnouncement(ctx.Request.Context(), helper.GetActor(ctx), id)
	})
}

func (c *adminController) GetSettings(ctx *gin.Context) {
	handleList(ctx, func() (any, error) { return c.service.GetSettings(ctx.Request.Context()) })
}

func (c *adminController) SaveSettings(ctx *gin.Context) {
	handleBody(ctx, http.StatusOK, "Pengaturan platform disimpan", func(in request.PlatformSettingsRequest) (any, error) {
		return c.service.SaveSettings(ctx.Request.Context(), helper.GetActor(ctx), in)
	})
}

// ── Tim admin ────────────────────────────────────────────────────────────

func (c *adminController) ListTeam(ctx *gin.Context) {
	handleList(ctx, func() (any, error) { return c.service.ListTeam(ctx.Request.Context(), helper.GetActor(ctx)) })
}

func (c *adminController) AddTeamMember(ctx *gin.Context) {
	ctx.Header("Cache-Control", "no-store")
	handleBody(ctx, http.StatusCreated, "Akun admin dibuat", func(in request.AdminTeamRequest) (any, error) {
		return c.service.AddTeamMember(ctx.Request.Context(), helper.GetActor(ctx), in)
	})
}

func (c *adminController) SetTeamMemberActive(ctx *gin.Context) {
	handleIDBody(ctx, "Akun admin diperbarui", func(id uuid.UUID, in request.AdminUserActiveRequest) (any, error) {
		return c.service.SetTeamMemberActive(ctx.Request.Context(), helper.GetActor(ctx), id, *in.IsActive)
	})
}

func (c *adminController) ResetTeamMemberPassword(ctx *gin.Context) {
	ctx.Header("Cache-Control", "no-store")
	handleID(ctx, "Password sementara dibuat", func(id uuid.UUID) (any, error) {
		return c.service.ResetTeamMemberPassword(ctx.Request.Context(), helper.GetActor(ctx), id)
	})
}

func (c *adminController) DeleteTeamMember(ctx *gin.Context) {
	handleDelete(ctx, "Akun admin dihapus", func(id uuid.UUID) error {
		return c.service.DeleteTeamMember(ctx.Request.Context(), helper.GetActor(ctx), id)
	})
}

// ── Log aktivitas ────────────────────────────────────────────────────────

func (c *adminController) ListAudit(ctx *gin.Context) {
	page, err := c.service.ListAudit(ctx.Request.Context(), service.AuditQuery{
		TenantId: ctx.Query("tenant_id"), Action: ctx.Query("action"), From: ctx.Query("from"), To: ctx.Query("to"),
		Page: helper.QueryInt(ctx, "page", 1), Limit: helper.QueryInt(ctx, "limit", 20),
	})
	if err != nil {
		helper.RespondError(ctx, err, "query")
		return
	}
	ctx.JSON(http.StatusOK, helper.BuildResponsePagination("!OK", page.Items, page.Page, page.Limit, page.Total))
}
