package controller

import (
	"net/http"

	"sissi-billing/data/request"
	"sissi-billing/data/response"
	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/realtime"
	"sissi-billing/service"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
)

type DeviceController interface {
	// Monitor kasir
	List(ctx *gin.Context)
	Pair(ctx *gin.Context)
	Update(ctx *gin.Context)
	Unpair(ctx *gin.Context)
	Delete(ctx *gin.Context)
	Identify(ctx *gin.Context)
	TestHdmiInput(ctx *gin.Context)
	TvControl(ctx *gin.Context)
	Message(ctx *gin.Context)
	Calls(ctx *gin.Context)
	CloseCall(ctx *gin.Context)
	Command(ctx *gin.Context)
	AdminSocket(ctx *gin.Context)

	// Aplikasi TV
	Register(ctx *gin.Context)
	State(ctx *gin.Context)
	ReportInputs(ctx *gin.Context)
	ReportSpecs(ctx *gin.Context)
	TvControlResult(ctx *gin.Context)
	Call(ctx *gin.Context)
	DeviceSocket(ctx *gin.Context)
}

type deviceController struct {
	devices  service.DeviceService
	stations service.StationService
	hub      *realtime.Hub
}

func NewDeviceController(devices service.DeviceService, stations service.StationService, hub *realtime.Hub) DeviceController {
	return &deviceController{devices: devices, stations: stations, hub: hub}
}

func (c *deviceController) List(ctx *gin.Context) {
	handleList(ctx, func() ([]response.DeviceResponse, error) { return c.devices.List(ctx.Request.Context()) })
}

func (c *deviceController) Pair(ctx *gin.Context) {
	handleBody(ctx, http.StatusOK, "Perangkat berhasil dipasangkan", func(in request.PairDeviceRequest) (response.DeviceResponse, error) {
		return c.devices.Pair(ctx.Request.Context(), in)
	})
}

func (c *deviceController) Update(ctx *gin.Context) {
	handleIDBody(ctx, "Perangkat diperbarui", func(id uuid.UUID, in request.UpdateDeviceRequest) (response.DeviceResponse, error) {
		return c.devices.Update(ctx.Request.Context(), id, in)
	})
}

func (c *deviceController) Unpair(ctx *gin.Context) {
	handleID(ctx, "TV dilepas dari stasiun", func(id uuid.UUID) (response.DeviceResponse, error) {
		return c.devices.Unpair(ctx.Request.Context(), id)
	})
}

func (c *deviceController) Delete(ctx *gin.Context) {
	handleDelete(ctx, "Perangkat dihapus", func(id uuid.UUID) error { return c.devices.Delete(ctx.Request.Context(), id) })
}

func (c *deviceController) Identify(ctx *gin.Context) {
	handleDelete(ctx, "Layar perangkat sedang berkedip", func(id uuid.UUID) error { return c.devices.Identify(ctx.Request.Context(), id) })
}

func (c *deviceController) TestHdmiInput(ctx *gin.Context) {
	handleIDBody(ctx, "TV sedang pindah ke input HDMI", func(id uuid.UUID, in request.TestHdmiInputRequest) (any, error) {
		return nil, c.devices.TestHdmiInput(ctx.Request.Context(), id, in.InputId)
	})
}

func (c *deviceController) TvControl(ctx *gin.Context) {
	handleIDBody(ctx, "Perintah TV dijalankan", func(id uuid.UUID, in request.TvControlActionRequest) (response.TvControlResult, error) {
		return c.devices.TvControl(ctx.Request.Context(), id, in)
	})
}

func (c *deviceController) TvControlResult(ctx *gin.Context) {
	handleBody(ctx, http.StatusOK, "Hasil tersimpan", func(in request.TvControlResultRequest) (any, error) {
		return nil, c.devices.TvControlResult(ctx.Request.Context(), currentDevice(ctx), in)
	})
}

func (c *deviceController) ReportInputs(ctx *gin.Context) {
	handleBody(ctx, http.StatusOK, "Input HDMI tersimpan", func(in request.DeviceInputsRequest) (any, error) {
		return nil, c.devices.ReportInputs(ctx.Request.Context(), currentDevice(ctx), in)
	})
}

func (c *deviceController) ReportSpecs(ctx *gin.Context) {
	handleBody(ctx, http.StatusOK, "Spesifikasi tersimpan", func(in request.DeviceSpecsRequest) (any, error) {
		return nil, c.devices.ReportSpecs(ctx.Request.Context(), currentDevice(ctx), in)
	})
}

var pcCommandMessages = map[string]string{
	entity.PcCommandLock:     "PC dikunci",
	entity.PcCommandUnlock:   "PC dibuka untuk perawatan",
	entity.PcCommandRestart:  "PC sedang dinyalakan ulang",
	entity.PcCommandShutdown: "PC sedang dimatikan",
	entity.PcCommandLogoff:   "Akun Windows PC sedang keluar",
}

func (c *deviceController) Command(ctx *gin.Context) {
	id, err := uuid.Parse(ctx.Param("id"))
	if err != nil {
		helper.RespondError(ctx, helper.NewBadRequest("ID tidak valid"), "id")
		return
	}
	var in request.PcCommandRequest
	if err := ctx.ShouldBindJSON(&in); err != nil {
		helper.RespondError(ctx, helper.NewBadRequest("Perintah tidak dikenal"), "command")
		return
	}
	if err := c.devices.Command(ctx.Request.Context(), helper.GetActor(ctx), id, in.Command); err != nil {
		helper.RespondError(ctx, err, "")
		return
	}
	ctx.JSON(http.StatusOK, helper.BuildResponse(true, pcCommandMessages[in.Command], nil))
}

func (c *deviceController) Message(ctx *gin.Context) {
	handleIDBody(ctx, "Pesan terkirim", func(id uuid.UUID, in request.DeviceMessageRequest) (any, error) {
		return nil, c.devices.Message(ctx.Request.Context(), helper.GetActor(ctx), id, in.Text)
	})
}

func (c *deviceController) Calls(ctx *gin.Context) {
	handleList(ctx, func() ([]response.DeviceCallResponse, error) {
		return c.devices.Calls(ctx.Request.Context(), ctx.Query("status"))
	})
}

func (c *deviceController) CloseCall(ctx *gin.Context) {
	handleID(ctx, "Panggilan ditandai selesai", func(id uuid.UUID) (response.DeviceCallResponse, error) {
		return c.devices.CloseCall(ctx.Request.Context(), helper.GetActor(ctx), id)
	})
}

// AdminSocket mengirim snapshot semua stasiun begitu tersambung, lalu
// perubahan berikutnya lewat hub.
func (c *deviceController) AdminSocket(ctx *gin.Context) {
	views, err := c.stations.ListViews(ctx.Request.Context())
	if err != nil {
		helper.RespondError(ctx, err, "")
		return
	}
	tenantID, _ := helper.TenantID(ctx.Request.Context())
	c.hub.ServeAdmin(ctx.Writer, ctx.Request, tenantID, map[string]any{"stations": views})
}

func (c *deviceController) Register(ctx *gin.Context) {
	handleBody(ctx, http.StatusCreated, "Perangkat terdaftar", func(in request.DeviceRegisterRequest) (response.DeviceRegisterResponse, error) {
		return c.devices.Register(ctx.Request.Context(), in, ctx.ClientIP())
	})
}

func currentDevice(ctx *gin.Context) entity.Device {
	d, _ := ctx.MustGet("device").(entity.Device)
	return d
}

func (c *deviceController) State(ctx *gin.Context) {
	device := currentDevice(ctx)
	c.devices.Touch(ctx.Request.Context(), device, ctx.ClientIP(), ctx.Query("model"), ctx.Query("app_version"))
	handleList(ctx, func() (response.DeviceStateResponse, error) { return c.devices.State(ctx.Request.Context(), device) })
}

func (c *deviceController) Call(ctx *gin.Context) {
	handleBody(ctx, http.StatusCreated, "Kasir sudah dipanggil", func(in request.DeviceCallRequest) (response.DeviceCallResponse, error) {
		return c.devices.Call(ctx.Request.Context(), currentDevice(ctx), in)
	})
}

func (c *deviceController) DeviceSocket(ctx *gin.Context) {
	device := currentDevice(ctx)
	c.devices.Touch(ctx.Request.Context(), device, ctx.ClientIP(), ctx.Query("model"), ctx.Query("app_version"))
	state, err := c.devices.State(ctx.Request.Context(), device)
	if err != nil {
		helper.RespondError(ctx, err, "")
		return
	}
	c.hub.ServeDevice(ctx.Writer, ctx.Request, device.Id, state)
}
