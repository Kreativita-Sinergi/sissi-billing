package controller

import (
	"net/http"

	"sissi-billing/data/response"
	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/service"

	"github.com/gin-gonic/gin"
)

type SyncController interface {
	Status(ctx *gin.Context)
	CreateKey(ctx *gin.Context)
	Unlink(ctx *gin.Context)
	Connect(ctx *gin.Context)
	Disconnect(ctx *gin.Context)
	Resync(ctx *gin.Context)
	// Antarserver (header X-Sync-Key).
	Ping(ctx *gin.Context)
	Push(ctx *gin.Context)
}

type syncController struct{ sync service.SyncService }

func NewSyncController(s service.SyncService) SyncController { return &syncController{sync: s} }

type syncConnectRequest struct {
	CloudUrl string `json:"cloud_url" binding:"required,max=200"`
	SyncKey  string `json:"sync_key" binding:"required,max=100"`
}

type syncPushRequest struct {
	Changes []entity.SyncChange `json:"changes" binding:"max=2000"`
}

func (c *syncController) Status(ctx *gin.Context) {
	handleList(ctx, func() (response.SyncStatusResponse, error) { return c.sync.Status(ctx.Request.Context()) })
}

func (c *syncController) CreateKey(ctx *gin.Context) {
	out, err := c.sync.CreateKey(ctx.Request.Context(), helper.GetActor(ctx))
	if err != nil {
		helper.RespondError(ctx, err, "")
		return
	}
	ctx.JSON(http.StatusCreated, helper.BuildResponse(true, "Kunci sinkron dibuat. Salin sekarang, kunci hanya tampil sekali.", out))
}

func (c *syncController) Unlink(ctx *gin.Context) {
	if err := c.sync.Unlink(ctx.Request.Context()); err != nil {
		helper.RespondError(ctx, err, "")
		return
	}
	ctx.JSON(http.StatusOK, helper.BuildResponse(true, "Sinkron dari server lokal diputus", gin.H{}))
}

func (c *syncController) Connect(ctx *gin.Context) {
	handleBody(ctx, http.StatusOK, "Tersambung ke cloud. Salinan data sedang dikirim.", func(in syncConnectRequest) (response.SyncStatusResponse, error) {
		return c.sync.Connect(ctx.Request.Context(), in.CloudUrl, in.SyncKey)
	})
}

func (c *syncController) Disconnect(ctx *gin.Context) {
	handleList(ctx, func() (response.SyncStatusResponse, error) { return c.sync.Disconnect(ctx.Request.Context()) })
}

func (c *syncController) Resync(ctx *gin.Context) {
	handleList(ctx, func() (response.SyncStatusResponse, error) { return c.sync.Resync(ctx.Request.Context()) })
}

func (c *syncController) Ping(ctx *gin.Context) {
	handleList(ctx, func() (response.SyncPingResponse, error) {
		return c.sync.Ping(ctx.Request.Context(), ctx.GetHeader("X-Sync-Key"))
	})
}

func (c *syncController) Push(ctx *gin.Context) {
	var in syncPushRequest
	if err := ctx.ShouldBindJSON(&in); err != nil {
		helper.RespondError(ctx, helper.NewBadRequest("Kiriman sinkron tidak valid"), "changes")
		return
	}
	handleList(ctx, func() (response.SyncPushResponse, error) {
		return c.sync.Push(ctx.Request.Context(), ctx.GetHeader("X-Sync-Key"), ctx.ClientIP(), in.Changes)
	})
}
