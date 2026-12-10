package service

import (
	"context"
	"log"

	"sissi-billing/data/response"
	"sissi-billing/helper"
	"strings"
)

func (s *syncService) Connect(ctx context.Context, cloudURL, syncKey string) (response.SyncStatusResponse, error) {
	tid, _ := helper.TenantID(ctx)
	base, err := normalizeCloudURL(cloudURL)
	if err != nil {
		return response.SyncStatusResponse{}, err
	}
	syncKey = strings.TrimSpace(syncKey)
	if _, err := s.repo.FindLink(ctx, tid); err == nil {
		return response.SyncStatusResponse{}, helper.NewBadRequest("Rental ini menerima data dari server lokal. Sambungkan dari server lokal di rental, bukan dari sini.")
	}
	if cfg, err := s.repo.GetConfig(ctx); err == nil && cfg.Enabled && cfg.TenantId != nil && *cfg.TenantId != tid {
		return response.SyncStatusResponse{}, helper.NewConflict("Server ini sudah mengirim data rental lain ke cloud")
	}
	// Cek kunci dulu supaya salah ketik langsung ketahuan.
	var ping response.SyncPingResponse
	if err := s.call(ctx, base, syncKey, "/sync/ping", nil, &ping); err != nil {
		return response.SyncStatusResponse{}, helper.NewBadRequest("Tidak bisa tersambung ke cloud: " + err.Error())
	}
	err = s.tx.Do(ctx, func(ctx context.Context) error {
		if err := s.repo.SaveConfig(ctx, true, &tid, base, syncKey); err != nil {
			return err
		}
		_, err := s.repo.EnqueueSnapshot(ctx, tid)
		return err
	})
	if err != nil {
		return response.SyncStatusResponse{}, err
	}
	log.Printf("☁️ Sinkron cloud tersambung ke %s (rental \"%s\")", base, ping.TenantName)
	s.poke()
	return s.Status(ctx)
}

func (s *syncService) Disconnect(ctx context.Context) (response.SyncStatusResponse, error) {
	if _, local := s.localFor(ctx); !local {
		return s.Status(ctx)
	}
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		if err := s.repo.SaveConfig(ctx, false, nil, "", ""); err != nil {
			return err
		}
		return s.repo.ClearOutbox(ctx)
	})
	if err != nil {
		return response.SyncStatusResponse{}, err
	}
	return s.Status(ctx)
}

func (s *syncService) Resync(ctx context.Context) (response.SyncStatusResponse, error) {
	tid, _ := helper.TenantID(ctx)
	if _, local := s.localFor(ctx); !local {
		return response.SyncStatusResponse{}, helper.NewBadRequest("Sinkron cloud belum disambungkan")
	}
	if err := s.tx.Do(ctx, func(ctx context.Context) error {
		_, err := s.repo.EnqueueSnapshot(ctx, tid)
		return err
	}); err != nil {
		return response.SyncStatusResponse{}, err
	}
	s.poke()
	return s.Status(ctx)
}
