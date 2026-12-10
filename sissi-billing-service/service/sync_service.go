package service

import (
	"context"
	"net/http"
	"net/url"
	"strings"
	"time"

	"sissi-billing/data/response"
	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/repository"
)

// SyncService: sinkron hybrid server lokal → cloud. Lihat API.md "Sinkron cloud".
type SyncService interface {
	// ── Pemilik rental (dua sisi) ──
	Status(ctx context.Context) (response.SyncStatusResponse, error)
	// CreateKey (di CLOUD): kunci baru untuk rental pemanggil. Kunci lama tidak berlaku.
	CreateKey(ctx context.Context, actor helper.Actor) (response.SyncKeyResponse, error)
	// Unlink (di CLOUD): hapus kunci; rental kembali bisa diubah di cloud.
	Unlink(ctx context.Context) error
	// Connect (di LOKAL): sambungkan server ini ke cloud lalu kirim salinan penuh.
	Connect(ctx context.Context, cloudURL, syncKey string) (response.SyncStatusResponse, error)
	Disconnect(ctx context.Context) (response.SyncStatusResponse, error)
	// Resync (di LOKAL): kirim ulang salinan penuh.
	Resync(ctx context.Context) (response.SyncStatusResponse, error)

	// ── Antarserver (CLOUD menerima) ──
	Ping(ctx context.Context, key string) (response.SyncPingResponse, error)
	Push(ctx context.Context, key, ip string, changes []entity.SyncChange) (response.SyncPushResponse, error)

	// Run: worker pengirim di server lokal (berhenti saat ctx selesai).
	Run(ctx context.Context)
	// PushOnce: satu putaran kirim (dipakai worker & tes). sent = jumlah yang diterima cloud.
	PushOnce(ctx context.Context) (sent int, err error)
}

// SyncBatchSize: perubahan per kiriman.
const SyncBatchSize = 500

type syncService struct {
	tx       repository.TxManager
	repo     repository.SyncRepository
	tenants  repository.TenantRepository
	realtime RealtimeService
	client   *http.Client
	wake     chan struct{}
}

func NewSyncService(tx repository.TxManager, repo repository.SyncRepository, tenants repository.TenantRepository,
	realtime RealtimeService) SyncService {
	return &syncService{tx: tx, repo: repo, tenants: tenants, realtime: realtime,
		client: &http.Client{Timeout: 30 * time.Second}, wake: make(chan struct{}, 1)}
}

// SetSyncHTTPClient dipakai tes untuk mengarahkan kiriman ke server tes.
func SetSyncHTTPClient(s SyncService, c *http.Client) {
	if ss, ok := s.(*syncService); ok {
		ss.client = c
	}
}

func (s *syncService) poke() {
	select {
	case s.wake <- struct{}{}:
	default:
	}
}

func (s *syncService) Status(ctx context.Context) (response.SyncStatusResponse, error) {
	var out response.SyncStatusResponse
	tid, _ := helper.TenantID(ctx)
	cfg, err := s.repo.GetConfig(ctx)
	if err != nil {
		return out, err
	}
	if cfg.TenantId != nil && *cfg.TenantId == tid {
		pending, err := s.repo.PendingCount(ctx)
		if err != nil {
			return out, err
		}
		out.Local = response.SyncLocalStatus{
			Enabled: cfg.Enabled, CloudUrl: cfg.CloudUrl, Pending: pending, PushedTotal: cfg.PushedTotal,
			LastPushAt: cfg.LastPushAt, LastError: cfg.LastError, LastErrorAt: cfg.LastErrorAt,
			Online: cfg.Enabled && cfg.LastPushAt != nil && (cfg.LastErrorAt == nil || cfg.LastPushAt.After(*cfg.LastErrorAt)),
		}
	}
	if link, err := s.repo.FindLink(ctx, tid); err == nil {
		out.Cloud = response.SyncCloudStatus{Linked: true, CreatedAt: &link.CreatedAt, CreatedBy: link.CreatedBy,
			LastPushAt: link.LastPushAt, LastIp: link.LastIp, PushedTotal: link.PushedTotal}
	} else if !repository.IsNoRows(err) {
		return out, err
	}
	if t, err := s.tenants.FindById(ctx, tid); err == nil {
		out.Cloud.Mirror = t.SyncMode == entity.SyncModeMirror
	}
	return out, nil
}

func (s *syncService) localFor(ctx context.Context) (entity.SyncConfig, bool) {
	tid, _ := helper.TenantID(ctx)
	cfg, err := s.repo.GetConfig(ctx)
	return cfg, err == nil && cfg.Enabled && cfg.TenantId != nil && *cfg.TenantId == tid
}

func (s *syncService) CreateKey(ctx context.Context, actor helper.Actor) (response.SyncKeyResponse, error) {
	tid, ok := helper.TenantID(ctx)
	if !ok {
		return response.SyncKeyResponse{}, helper.NewUnauthorized("Silakan login dulu")
	}
	if _, local := s.localFor(ctx); local {
		return response.SyncKeyResponse{}, helper.NewBadRequest("Server ini sedang mengirim data ke cloud. Buat kunci di server cloud, bukan di server lokal.")
	}
	key := "sbs_" + helper.RandomToken(24)
	if err := s.repo.SaveLink(ctx, tid, helper.HashToken(key), actor.Name); err != nil {
		return response.SyncKeyResponse{}, err
	}
	return response.SyncKeyResponse{SyncKey: key}, nil
}

func (s *syncService) Unlink(ctx context.Context) error {
	tid, _ := helper.TenantID(ctx)
	return s.repo.DeleteLink(ctx, tid)
}

// normalizeCloudURL: "apibilling.sissi.id" → "https://apibilling.sissi.id".
func normalizeCloudURL(raw string) (string, error) {
	raw = strings.TrimRight(strings.TrimSpace(raw), "/")
	if raw == "" {
		return "", helper.NewBadRequest("Alamat server cloud wajib diisi")
	}
	if !strings.Contains(raw, "://") {
		raw = "https://" + raw
	}
	u, err := url.Parse(raw)
	if err != nil || u.Host == "" || (u.Scheme != "http" && u.Scheme != "https") {
		return "", helper.NewBadRequest("Alamat server cloud tidak valid")
	}
	return strings.TrimSuffix(strings.TrimRight(u.Scheme+"://"+u.Host+u.Path, "/"), "/api/v1"), nil
}
