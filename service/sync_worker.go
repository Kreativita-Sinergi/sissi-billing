package service

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"log"
	"net/http"
	"time"

	"sissi-billing/data/response"
	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/repository"

	"github.com/google/uuid"
)

// syncErrBackoff: jeda maksimum saat cloud tidak terjangkau.
const syncErrBackoff = time.Minute

// call mengirim POST ke cloud dengan header X-Sync-Key dan membaca amplop
// {status, message, data}.
func (s *syncService) call(ctx context.Context, base, key, path string, body any, out any) error {
	var buf bytes.Buffer
	if body != nil {
		if err := json.NewEncoder(&buf).Encode(body); err != nil {
			return err
		}
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, base+"/api/v1"+path, &buf)
	if err != nil {
		return err
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("X-Sync-Key", key)
	res, err := s.client.Do(req)
	if err != nil {
		return errors.New("server cloud tidak terjangkau")
	}
	defer res.Body.Close()
	raw, _ := io.ReadAll(io.LimitReader(res.Body, 4<<20))
	var env struct {
		Status  bool            `json:"status"`
		Message string          `json:"message"`
		Data    json.RawMessage `json:"data"`
	}
	if err := json.Unmarshal(raw, &env); err != nil {
		return fmt.Errorf("jawaban cloud tidak dikenal (HTTP %d)", res.StatusCode)
	}
	if !env.Status || res.StatusCode >= 300 {
		if env.Message == "" {
			env.Message = fmt.Sprintf("HTTP %d", res.StatusCode)
		}
		return errors.New(env.Message)
	}
	if out != nil && len(env.Data) > 0 {
		return json.Unmarshal(env.Data, out)
	}
	return nil
}

func (s *syncService) PushOnce(ctx context.Context) (int, error) {
	cfg, err := s.repo.GetConfig(ctx)
	if err != nil || !cfg.Enabled || cfg.TenantId == nil {
		return 0, err
	}
	batch, err := s.repo.NextBatch(ctx, SyncBatchSize)
	if err != nil || len(batch) == 0 {
		return 0, err
	}
	var res response.SyncPushResponse
	if err := s.call(ctx, cfg.CloudUrl, cfg.SyncKey, "/sync/push", map[string]any{"changes": batch}, &res); err != nil {
		_ = s.repo.MarkError(ctx, err.Error())
		return 0, err
	}
	if len(res.Accepted) == 0 {
		return 0, nil
	}
	if err := s.repo.Ack(ctx, res.Accepted); err != nil {
		return 0, err
	}
	return len(res.Accepted), nil
}

// Run mengirim antrean tiap beberapa detik; saat cloud tidak terjangkau
// jedanya memanjang sampai 1 menit. Data tetap aman di antrean lokal.
func (s *syncService) Run(ctx context.Context) {
	backoff := 3 * time.Second
	for {
		sent, err := s.PushOnce(ctx)
		wait := 3 * time.Second
		switch {
		case err != nil:
			wait = backoff
			if backoff < syncErrBackoff {
				backoff *= 2
			}
		case sent >= SyncBatchSize/2:
			wait, backoff = 0, 3*time.Second
		default:
			backoff = 3 * time.Second
		}
		select {
		case <-ctx.Done():
			return
		case <-s.wake:
		case <-time.After(wait):
		}
	}
}

// ── Cloud menerima ───────────────────────────────────────────────────────

func (s *syncService) linkTenant(ctx context.Context, key string) (entity.Tenant, error) {
	if key == "" {
		return entity.Tenant{}, helper.NewUnauthorized("Kunci sinkron kosong")
	}
	tid, err := s.repo.FindLinkTenant(ctx, helper.HashToken(key))
	if err != nil {
		return entity.Tenant{}, helper.NewUnauthorized("Kunci sinkron tidak dikenal. Buat kunci baru di Pengaturan → Sinkron cloud.")
	}
	t, err := s.tenants.FindById(ctx, tid)
	if err != nil {
		return entity.Tenant{}, helper.NewUnauthorized("Rental tidak ditemukan")
	}
	if t.Status == entity.TenantSuspended {
		return entity.Tenant{}, ErrTenantSuspended
	}
	return t, nil
}

func (s *syncService) Ping(ctx context.Context, key string) (response.SyncPingResponse, error) {
	t, err := s.linkTenant(ctx, key)
	return response.SyncPingResponse{TenantName: t.Name}, err
}

// Push menerapkan perubahan berurutan dalam satu transaksi. Baris yang gagal
// karena relasi belum ada (urutan antartransaksi lokal) ditunda: tidak masuk
// Accepted, dikirim ulang di kiriman berikutnya. Setelah snapshot penuh,
// semua induk pasti tiba lebih dulu.
func (s *syncService) Push(ctx context.Context, key, ip string, changes []entity.SyncChange) (response.SyncPushResponse, error) {
	t, err := s.linkTenant(ctx, key)
	if err != nil {
		return response.SyncPushResponse{}, err
	}
	out := response.SyncPushResponse{Accepted: []int64{}, TenantName: t.Name}
	tctx := helper.WithTenant(ctx, t.Id)
	err = s.tx.Do(tctx, func(ctx context.Context) error {
		if err := s.repo.SetMirror(ctx, t.Id); err != nil {
			return err
		}
		for _, ch := range changes {
			ok, err := s.apply(ctx, t.Id, ch)
			if err != nil {
				return err
			}
			if ok {
				out.Accepted = append(out.Accepted, ch.Seq)
			} else {
				out.Skipped++
			}
		}
		return s.repo.TouchLink(ctx, t.Id, ip, len(out.Accepted))
	})
	if err != nil {
		return response.SyncPushResponse{}, err
	}
	if len(out.Accepted) > 0 {
		// Monitor pemilik di cloud ikut berubah.
		s.realtime.BroadcastAllStations(tctx)
	}
	return out, nil
}

// apply menerapkan satu perubahan di dalam savepoint. ok=false: ditunda.
func (s *syncService) apply(ctx context.Context, tenantID uuid.UUID, ch entity.SyncChange) (bool, error) {
	err := repository.Savepoint(ctx, func(ctx context.Context) error {
		switch ch.Op {
		case entity.SyncOpReset:
			return s.repo.ResetTenant(ctx, tenantID)
		case entity.SyncOpDelete:
			return s.repo.Delete(ctx, tenantID, ch.Table, ch.RowId)
		case entity.SyncOpUpsert:
			if !entity.IsSyncTable(ch.Table) || len(ch.Row) == 0 {
				return nil // dari versi server lain: lewati, jangan macet.
			}
			return s.repo.Upsert(ctx, tenantID, ch.Table, ch.Row)
		}
		return nil
	})
	if err == nil {
		return true, nil
	}
	if repository.IsForeignKeyViolation(err) || repository.IsUniqueViolation(err) {
		log.Printf("☁️ sinkron %s %s %s ditunda: %v", ch.Table, ch.Op, ch.RowId, err)
		return false, nil
	}
	return false, fmt.Errorf("sinkron %s %s: %w", ch.Table, ch.RowId, err)
}
