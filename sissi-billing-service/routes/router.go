package routes

import (
	"context"
	"log"
	"net/http"
	"os"
	"strings"
	"time"

	"sissi-billing/config"
	"sissi-billing/controller"
	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/middleware"
	"sissi-billing/realtime"
	"sissi-billing/repository"
	"sissi-billing/seeder"
	"sissi-billing/service"

	"github.com/gin-gonic/gin"
	"github.com/jackc/pgx/v5/pgxpool"
)

var db *pgxpool.Pool

// SetupRouter merakit semua lapisan (repository → service → controller) dan
// mendaftarkan rute. Worker latar (scheduler, discovery) ikut berhenti saat
// workerCtx selesai.
func SetupRouter(workerCtx context.Context, version, httpPort string) *gin.Engine {
	db = config.SetupDatabase()
	return NewRouter(workerCtx, db, version, httpPort)
}

// NewRouter merakit router di atas pool yang sudah dimigrasi (dipakai juga
// oleh tes HTTP dengan database tes).
func NewRouter(workerCtx context.Context, db *pgxpool.Pool, version, httpPort string) *gin.Engine {
	seeder.Run(workerCtx, db)

	hub := realtime.NewHub()

	// Repository
	txManager := repository.NewTxManager(db)
	numbers := repository.NewNumberRepository(db)
	tenantRepo := repository.NewTenantRepository(db)
	userRepo := repository.NewUserRepository(db)
	settingRepo := repository.NewSettingRepository(db)
	pricingRepo := repository.NewPricingRepository(db)
	stationRepo := repository.NewStationRepository(db)
	deviceRepo := repository.NewDeviceRepository(db)
	sessionRepo := repository.NewSessionRepository(db)
	productRepo := repository.NewProductRepository(db)
	transactionRepo := repository.NewTransactionRepository(db)
	reportRepo := repository.NewReportRepository(db)
	shiftRepo := repository.NewShiftRepository(db)
	memberRepo := repository.NewMemberRepository(db)
	bookingRepo := repository.NewBookingRepository(db)
	branchRepo := repository.NewBranchRepository(db)
	// Satu-satunya repository lintas tenant: hanya untuk AdminService.
	platformAdminRepo := repository.NewPlatformAdminRepository(db)
	// Data platform (pengaturan & pengumuman), bukan milik rental mana pun.
	platformRepo := repository.NewPlatformRepository(db)

	// Service
	jwtService := service.NewJWTService()
	platformService := service.NewPlatformService(platformRepo)
	tenantService := service.NewTenantService(tenantRepo, platformService)
	authService := service.NewAuthService(txManager, userRepo, tenantRepo, settingRepo, pricingRepo, jwtService, platformService)
	stationService := service.NewStationService(stationRepo, sessionRepo, deviceRepo, pricingRepo, bookingRepo, hub)
	realtimeService := service.NewRealtimeService(hub, stationService, deviceRepo, settingRepo, pricingRepo, productRepo)
	iotService := service.NewIoTService(workerCtx, stationRepo, sessionRepo, deviceRepo, realtimeService)
	catalogService := service.NewCatalogService(settingRepo, pricingRepo, productRepo, realtimeService)
	sessionService := service.NewSessionService(txManager, sessionRepo, stationRepo, pricingRepo, productRepo, transactionRepo,
		settingRepo, deviceRepo, memberRepo, numbers, stationService, realtimeService, iotService)
	transactionService := service.NewTransactionService(txManager, transactionRepo, productRepo, settingRepo, memberRepo, numbers, realtimeService)
	deviceService := service.NewDeviceService(deviceRepo, stationRepo, productRepo, pricingRepo, hub, realtimeService)
	shiftService := service.NewShiftService(txManager, shiftRepo, memberRepo, realtimeService)
	memberService := service.NewMemberService(txManager, memberRepo, settingRepo, realtimeService)
	memberTimeService := service.NewMemberTimeService(txManager, memberRepo, pricingRepo, transactionRepo, settingRepo, numbers, realtimeService)
	bookingService := service.NewBookingService(txManager, bookingRepo, stationRepo, memberRepo, pricingRepo, settingRepo,
		sessionService, realtimeService)
	publicService := service.NewPublicService(tenantRepo, settingRepo, stationRepo, pricingRepo, productRepo, deviceRepo,
		stationService, bookingService, catalogService, realtimeService)
	branchService := service.NewBranchService(txManager, branchRepo, tenantRepo, userRepo)
	reportService := service.NewReportService(reportRepo, sessionRepo, deviceRepo, stationService, hub)
	syncService := service.NewSyncService(txManager, repository.NewSyncRepository(db), tenantRepo, realtimeService)
	outageService := service.NewOutageService(txManager, repository.NewOutageRepository(db), sessionRepo, realtimeService)
	adminService := service.NewAdminService(txManager, platformAdminRepo, platformRepo, platformService, tenantRepo, userRepo, deviceRepo, hub)

	hub.OnDeviceStatus = deviceService.OnStatus

	// Server sempat mati (mati lampu)? Jeda sesi yang berjalan SEBELUM timer
	// jalan, lalu kasir memilih apakah waktunya diganti.
	outageService.DetectOnStartup(workerCtx)
	go outageService.RunHeartbeat(workerCtx)
	service.StartScheduler(workerCtx, sessionService, bookingService)
	// Pengirim sinkron cloud: diam saja kecuali server lokal ini disambungkan.
	if os.Getenv("DISABLE_SYNC_WORKER") != "true" {
		go syncService.Run(workerCtx)
	}
	// Discovery UDP hanya berguna di jaringan lokal (instalasi satu rental =
	// tenant bawaan); matikan di server internet.
	if os.Getenv("DISABLE_DISCOVERY") != "true" {
		realtime.StartDiscovery(workerCtx, httpPort, func() string {
			s, err := settingRepo.Get(helper.WithTenant(context.Background(), entity.DefaultTenantID))
			if err != nil {
				return "Sissi Billing"
			}
			return s.BusinessName
		})
	}

	// Controller
	authController := controller.NewAuthController(authService)
	catalogController := controller.NewCatalogController(catalogService)
	stationController := controller.NewStationController(stationService, sessionService, iotService)
	sessionController := controller.NewSessionController(sessionService)
	transactionController := controller.NewTransactionController(transactionService, reportService)
	deviceController := controller.NewDeviceController(deviceService, stationService, hub)
	shiftController := controller.NewShiftController(shiftService, sessionService)
	memberBookingController := controller.NewMemberBookingController(memberService, bookingService, catalogService)
	adminController := controller.NewAdminController(adminService)
	memberTimeController := controller.NewMemberTimeController(memberTimeService)
	platformController := controller.NewPlatformController(platformService)
	syncController := controller.NewSyncController(syncService)
	outageController := controller.NewOutageController(outageService)
	publicController := controller.NewPublicController(publicService)
	branchController := controller.NewBranchController(branchService)

	r := gin.New()
	// Di belakang nginx: percayai X-Forwarded-For hanya dari proxy yang
	// disebut di TRUSTED_PROXIES (mis. 127.0.0.1). Tanpa itu header tersebut
	// diabaikan, supaya pembatas login tidak bisa dikelabui.
	if proxies := strings.TrimSpace(os.Getenv("TRUSTED_PROXIES")); proxies != "" {
		if err := r.SetTrustedProxies(strings.Split(proxies, ",")); err != nil {
			log.Printf("⚠️ TRUSTED_PROXIES tidak valid: %v", err)
		}
	} else {
		_ = r.SetTrustedProxies(nil)
	}
	r.Use(gin.Recovery(), middleware.CORS())
	if gin.Mode() == gin.DebugMode {
		r.Use(gin.Logger())
	}

	r.GET("/health", func(c *gin.Context) {
		c.JSON(http.StatusOK, helper.BuildResponse(true, "!OK", gin.H{
			"service": "sissi-billing", "version": version, "server_time": time.Now(),
		}))
	})

	api := r.Group("/api/v1")
	api.POST("/auth/login", authController.Login)
	api.POST("/auth/register", authController.Register)
	// Halaman depan (Vercel): kontak, catatan harga, lama trial.
	api.GET("/public/config", platformController.PublicConfig)

	// ── Halaman publik rental (/p/:slug) & QR meja (/q/:slug/:code) ──────
	api.GET("/public/:slug/overview", publicController.Overview)
	api.POST("/public/:slug/bookings", publicController.CreateBooking)
	api.GET("/public/:slug/stations/:code", publicController.TableStatus)
	api.POST("/public/:slug/stations/:code/order", publicController.TableOrder)

	// ── Sinkron antarserver (server lokal → cloud, header X-Sync-Key) ────
	api.POST("/sync/ping", syncController.Ping)
	api.POST("/sync/push", syncController.Push)

	// ── Aplikasi Android TV ──────────────────────────────────────────────
	api.POST("/device/register", deviceController.Register)
	device := api.Group("/device", middleware.AuthorizeDevice(deviceService, tenantService))
	device.GET("/state", deviceController.State)
	device.POST("/call", deviceController.Call)
	device.PUT("/inputs", deviceController.ReportInputs)
	device.PUT("/specs", deviceController.ReportSpecs)
	device.PUT("/tv-control/result", deviceController.TvControlResult)
	device.GET("/ws", deviceController.DeviceSocket)
	device.GET("/tv-background", catalogController.DeviceTvBackground)

	// ── Monitor kasir (Windows) ──────────────────────────────────────────
	auth := api.Group("", middleware.AuthorizeJWT(jwtService, tenantService))
	auth.GET("/ws", deviceController.AdminSocket)
	auth.GET("/auth/me", authController.Me)
	auth.POST("/auth/change-password", authController.ChangePassword)
	auth.GET("/announcements", platformController.Announcements)

	auth.GET("/dashboard", transactionController.Dashboard)

	auth.GET("/stations", stationController.List)
	auth.POST("/stations/:id/start", stationController.Start)
	auth.POST("/stations/:id/power", stationController.Power)

	auth.GET("/sessions", sessionController.History)
	auth.GET("/sessions/:id", sessionController.Detail)
	auth.POST("/sessions/:id/extend", sessionController.Extend)
	auth.POST("/sessions/:id/pause", sessionController.Pause)
	auth.POST("/sessions/:id/resume", sessionController.Resume)
	auth.POST("/sessions/:id/stop", sessionController.Stop)
	auth.POST("/sessions/:id/move", sessionController.Move)
	auth.POST("/sessions/:id/cancel", sessionController.Cancel)
	auth.POST("/sessions/:id/orders", sessionController.AddOrder)
	auth.DELETE("/sessions/:id/orders/:orderId", sessionController.RemoveOrder)
	auth.POST("/sessions/:id/checkout", sessionController.Checkout)
	auth.POST("/sessions/:id/pay", sessionController.Pay)

	// Server sempat mati: kasir memutuskan apakah waktu yang hilang diganti.
	auth.GET("/outages", outageController.Pending)
	auth.POST("/outages/:id/resolve", outageController.Resolve)

	auth.GET("/transactions", transactionController.List)
	auth.GET("/transactions/:id", transactionController.Detail)
	auth.POST("/transactions/sale", transactionController.Sale)

	auth.GET("/products", catalogController.ListProducts)
	auth.GET("/packages", catalogController.ListPackages)
	auth.GET("/rate-plans", catalogController.ListRatePlans)
	auth.GET("/settings", catalogController.GetSetting)
	auth.GET("/settings/qris", catalogController.GetQris)
	auth.GET("/settings/tv-background", catalogController.GetTvBackground)

	auth.GET("/devices", deviceController.List)
	auth.POST("/devices/pair", deviceController.Pair)
	auth.PUT("/devices/:id", deviceController.Update)
	auth.POST("/devices/:id/unpair", deviceController.Unpair)
	auth.POST("/devices/:id/identify", deviceController.Identify)
	auth.POST("/devices/:id/test-input", deviceController.TestHdmiInput)
	auth.POST("/devices/:id/tv-control", deviceController.TvControl)
	auth.POST("/devices/:id/message", deviceController.Message)
	auth.POST("/devices/:id/command", deviceController.Command)
	auth.GET("/calls", deviceController.Calls)
	auth.POST("/calls/:id/done", deviceController.CloseCall)
	auth.POST("/calls/:id/approve", shiftController.ApproveCall)

	auth.GET("/shifts/current", shiftController.Current)
	auth.POST("/shifts/open", shiftController.Open)
	auth.POST("/shifts/close", shiftController.Close)
	auth.GET("/shifts", shiftController.History)

	auth.GET("/members", memberBookingController.ListMembers)
	auth.GET("/members/:id", memberBookingController.MemberDetail)
	auth.POST("/members", memberBookingController.CreateMember)
	auth.PUT("/members/:id", memberBookingController.UpdateMember)
	auth.POST("/members/:id/topup", memberBookingController.Topup)
	auth.POST("/members/:id/time", memberTimeController.Buy)
	auth.GET("/members/:id/points", memberBookingController.MemberPoints)
	auth.POST("/members/:id/redeem-points", memberBookingController.RedeemPoints)

	auth.GET("/bookings", memberBookingController.ListBookings)
	auth.POST("/bookings", memberBookingController.CreateBooking)
	auth.PUT("/bookings/:id", memberBookingController.UpdateBooking)
	auth.POST("/bookings/:id/cancel", memberBookingController.CancelBooking)
	auth.POST("/bookings/:id/no-show", memberBookingController.NoShowBooking)
	auth.POST("/bookings/:id/checkin", memberBookingController.CheckIn)

	// ── Khusus pemilik ───────────────────────────────────────────────────
	owner := auth.Group("", middleware.OwnerOnly())
	owner.GET("/reports", transactionController.Report)
	owner.GET("/reports/monthly", transactionController.Monthly)
	owner.GET("/branches/summary", branchController.Summary)
	owner.POST("/branches/link", branchController.Link)
	owner.POST("/transactions/:id/void", transactionController.Void)

	owner.POST("/stations", stationController.Create)
	owner.PUT("/stations/:id", stationController.Update)
	owner.DELETE("/stations/:id", stationController.Delete)

	owner.POST("/products", catalogController.CreateProduct)
	owner.PUT("/products/:id", catalogController.UpdateProduct)
	owner.DELETE("/products/:id", catalogController.DeleteProduct)

	owner.POST("/packages", catalogController.CreatePackage)
	owner.PUT("/packages/:id", catalogController.UpdatePackage)
	owner.DELETE("/packages/:id", catalogController.DeletePackage)

	owner.POST("/rate-plans", catalogController.CreateRatePlan)
	owner.PUT("/rate-plans/:id", catalogController.UpdateRatePlan)
	owner.DELETE("/rate-plans/:id", catalogController.DeleteRatePlan)
	owner.POST("/rate-plans/:id/rules", memberBookingController.CreateRateRule)
	owner.PUT("/rate-rules/:id", memberBookingController.UpdateRateRule)
	owner.DELETE("/rate-rules/:id", memberBookingController.DeleteRateRule)

	owner.DELETE("/members/:id", memberBookingController.DeleteMember)
	owner.POST("/members/:id/adjust", memberBookingController.Adjust)
	owner.POST("/members/:id/time/adjust", memberTimeController.Adjust)

	owner.GET("/sync/status", syncController.Status)
	owner.POST("/sync/key", syncController.CreateKey)
	owner.POST("/sync/unlink", syncController.Unlink)
	owner.POST("/sync/connect", syncController.Connect)
	owner.POST("/sync/disconnect", syncController.Disconnect)
	owner.POST("/sync/resync", syncController.Resync)

	owner.PUT("/settings", catalogController.SaveSetting)
	owner.PUT("/settings/qris", catalogController.SaveQris)
	owner.DELETE("/settings/qris", catalogController.DeleteQris)
	owner.PUT("/settings/tv-background", catalogController.SaveTvBackground)
	owner.DELETE("/settings/tv-background/image", catalogController.DeleteTvImage)
	owner.DELETE("/devices/:id", deviceController.Delete)

	owner.GET("/users", authController.ListUsers)
	owner.POST("/users", authController.CreateUser)
	owner.PUT("/users/:id", authController.UpdateUser)
	owner.DELETE("/users/:id", authController.DeleteUser)

	// ── Admin Sissi (lintas rental, akun aktif di tenant platform) ───────
	admin := auth.Group("/admin", middleware.RequirePlatformAdmin(adminService))
	admin.GET("/dashboard", adminController.Dashboard)
	admin.GET("/tenants", adminController.ListTenants)
	admin.GET("/tenants/:id", adminController.TenantDetail)
	admin.PATCH("/tenants/:id", adminController.UpdateTenant)
	admin.GET("/tenants/:id/payments", adminController.ListPayments)
	admin.POST("/tenants/:id/payments", adminController.RecordPayment)
	admin.DELETE("/tenants/:id/payments/:paymentId", adminController.DeletePayment)
	admin.POST("/tenants/:id/users/:userId/reset-password", adminController.ResetUserPassword)
	admin.PATCH("/tenants/:id/users/:userId", adminController.SetUserActive)
	admin.GET("/tenants/:id/notes", adminController.ListNotes)
	admin.POST("/tenants/:id/notes", adminController.AddNote)
	admin.DELETE("/tenants/:id/notes/:noteId", adminController.DeleteNote)
	admin.GET("/announcements", adminController.ListAnnouncements)
	admin.POST("/announcements", adminController.CreateAnnouncement)
	admin.PUT("/announcements/:id", adminController.UpdateAnnouncement)
	admin.DELETE("/announcements/:id", adminController.DeleteAnnouncement)
	admin.GET("/settings", adminController.GetSettings)
	admin.PUT("/settings", adminController.SaveSettings)
	admin.GET("/team", adminController.ListTeam)
	admin.POST("/team", adminController.AddTeamMember)
	admin.PATCH("/team/:id", adminController.SetTeamMemberActive)
	admin.POST("/team/:id/reset-password", adminController.ResetTeamMemberPassword)
	admin.DELETE("/team/:id", adminController.DeleteTeamMember)
	admin.GET("/audit", adminController.ListAudit)

	serveWeb(r)
	return r
}

func CloseResources() {
	if db != nil {
		db.Close()
	}
}
