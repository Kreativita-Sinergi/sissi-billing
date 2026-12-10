package main

import (
	"context"
	"log"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	"sissi-billing/helper"
	"sissi-billing/routes"

	"github.com/gin-gonic/gin"
	"github.com/joho/godotenv"
)

var AppVersion = "1.0.0"

func main() {
	_ = godotenv.Load(".env")
	// Semua batas "hari ini" (laporan, dashboard, jadwal) memakai zona bisnis,
	// bukan zona komputer server (server cloud sering di UTC/+08).
	time.Local = helper.Location

	// Subperintah: buat akun Admin Sissi (tanpa menyalakan server).
	if len(os.Args) > 1 && os.Args[1] == "create-platform-admin" {
		os.Exit(runCreatePlatformAdmin(os.Args[2:]))
	}

	mode := os.Getenv("GIN_MODE")
	if mode == "" {
		mode = "release"
	}
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}
	if mode == "debug" {
		gin.SetMode(gin.DebugMode)
	} else {
		gin.SetMode(gin.ReleaseMode)
	}
	log.Printf("🎮 Sissi Billing Service v%s (%s)\n", AppVersion, mode)

	workerCtx, stopWorkers := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stopWorkers()

	r := routes.SetupRouter(workerCtx, AppVersion, port)

	// Default 0.0.0.0: TV dan PC kasir ada di jaringan lokal yang sama.
	bindAddress := os.Getenv("SERVER_BIND_ADDR")
	if bindAddress == "" {
		bindAddress = "0.0.0.0"
	}
	server := &http.Server{
		Addr:              bindAddress + ":" + port,
		Handler:           r,
		ReadHeaderTimeout: 5 * time.Second,
		IdleTimeout:       120 * time.Second,
		MaxHeaderBytes:    32 << 10,
	}

	go func() {
		log.Printf("✅ Server running on %s...\n", server.Addr)
		if err := server.ListenAndServe(); err != nil && err != http.ErrServerClosed {
			log.Fatalf("❌ Failed to start server: %v", err)
		}
	}()

	<-workerCtx.Done()
	log.Println("🛑 Shutting down server...")
	defer routes.CloseResources()
	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()
	if err := server.Shutdown(ctx); err != nil {
		log.Printf("❌ Server forced to shutdown: %v", err)
	}
	log.Println("✅ Server shutdown complete.")
}
