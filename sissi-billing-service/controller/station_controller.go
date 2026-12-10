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

type StationController interface {
	List(ctx *gin.Context)
	Create(ctx *gin.Context)
	Update(ctx *gin.Context)
	Delete(ctx *gin.Context)
	Start(ctx *gin.Context)
	Power(ctx *gin.Context)
}

type stationController struct {
	stations service.StationService
	sessions service.SessionService
	iot      service.IoTService
}

func NewStationController(stations service.StationService, sessions service.SessionService, iot service.IoTService) StationController {
	return &stationController{stations: stations, sessions: sessions, iot: iot}
}

func (c *stationController) List(ctx *gin.Context) {
	handleList(ctx, func() ([]response.StationResponse, error) { return c.stations.ListViews(ctx.Request.Context()) })
}

func (c *stationController) Create(ctx *gin.Context) {
	handleBody(ctx, http.StatusCreated, "Stasiun ditambahkan", func(in request.StationRequest) (response.StationResponse, error) {
		return c.stations.Create(ctx.Request.Context(), in)
	})
}

func (c *stationController) Update(ctx *gin.Context) {
	handleIDBody(ctx, "Stasiun diperbarui", func(id uuid.UUID, in request.StationRequest) (response.StationResponse, error) {
		return c.stations.Update(ctx.Request.Context(), id, in)
	})
}

func (c *stationController) Delete(ctx *gin.Context) {
	handleDelete(ctx, "Stasiun dihapus", func(id uuid.UUID) error { return c.stations.Delete(ctx.Request.Context(), id) })
}

func (c *stationController) Start(ctx *gin.Context) {
	handleIDBody(ctx, "Sesi dimulai", func(id uuid.UUID, in request.StartSessionRequest) (response.StationResponse, error) {
		return c.sessions.Start(ctx.Request.Context(), helper.GetActor(ctx), id, in)
	})
}

func (c *stationController) Power(ctx *gin.Context) {
	handleIDBody(ctx, "Perintah daya dikirim", func(id uuid.UUID, in request.StationPowerRequest) (response.StationPowerResponse, error) {
		return c.iot.SetPower(ctx.Request.Context(), id, in.Action)
	})
}
