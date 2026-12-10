package service

import (
	"context"
	"log"
	"math"
	"time"

	"sissi-billing/data/response"
	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/repository"

	"github.com/google/uuid"
)

const (
	// HeartbeatInterval: seberapa sering server menulis detak.
	HeartbeatInterval = 20 * time.Second
	// OutageMinGap: jeda detak minimal yang dianggap "server sempat mati".
	// Restart biasa (update, deploy) lebih singkat dan tidak menjeda sesi.
	OutageMinGap = 2 * time.Minute

	EventOutageDetected = "outage.detected"
	EventOutageResolved = "outage.resolved"

	EventOutage = "outage"
)

// OutageService mendeteksi server yang sempat mati (mati lampu, PC server
// dimatikan) dan membiarkan kasir memilih apakah waktu yang hilang diganti.
type OutageService interface {
	// DetectOnStartup dipanggil sekali saat server menyala, SEBELUM scheduler
	// timer jalan, supaya sesi paket tidak langsung "habis" karena waktu mati.
	DetectOnStartup(ctx context.Context)
	// RunHeartbeat menulis detak sampai ctx selesai.
	RunHeartbeat(ctx context.Context)
	Pending(ctx context.Context) ([]response.OutageResponse, error)
	Resolve(ctx context.Context, actor helper.Actor, id uuid.UUID, compensate bool) (response.OutageResponse, error)
}

type outageService struct {
	tx       repository.TxManager
	outages  repository.OutageRepository
	sessions repository.SessionRepository
	realtime RealtimeService
	now      func() time.Time
}

func NewOutageService(tx repository.TxManager, outages repository.OutageRepository, sessions repository.SessionRepository,
	rt RealtimeService) OutageService {
	return &outageService{tx: tx, outages: outages, sessions: sessions, realtime: rt, now: time.Now}
}

func (s *outageService) DetectOnStartup(ctx context.Context) {
	now := s.now()
	last, err := s.outages.LastBeat(ctx)
	if err != nil {
		log.Printf("⚠️ outage: %v", err)
		return
	}
	// Detak ditulis setelah deteksi: bila server mati lagi di tengah jalan,
	// deteksi diulang saat menyala berikutnya.
	defer func() {
		if err := s.outages.Beat(ctx, now); err != nil {
			log.Printf("⚠️ outage: detak: %v", err)
		}
	}()
	// Belum pernah berdetak, restart singkat, atau jam PC mundur (baterai
	// BIOS habis): tidak ada yang dijeda.
	if last == nil || now.Sub(*last) < OutageMinGap {
		return
	}
	log.Printf("⚡ Server sempat mati %s – %s", last.Format("02/01 15:04:05"), now.Format("15:04:05"))
	tenants, err := s.outages.TenantsWithRunningSessions(ctx)
	if err != nil {
		log.Printf("⚠️ outage: %v", err)
		return
	}
	for _, tid := range tenants {
		if err := s.hold(helper.WithTenant(ctx, tid), *last, now); err != nil {
			log.Printf("⚠️ outage: rental %s: %v", tid, err)
		}
	}
}

// hold menjeda setiap sesi berjalan sebuah rental terhitung sejak [from]
// (detak terakhir) dan mencatatnya sebagai satu outage.
func (s *outageService) hold(ctx context.Context, from, to time.Time) error {
	var stationIDs []uuid.UUID
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		active, err := s.sessions.FindActive(ctx)
		if err != nil {
			return err
		}
		var outage *entity.Outage
		msg := "Server mati " + from.Format("15:04") + "–" + to.Format("15:04") + " · sesi dijeda otomatis"
		for _, a := range active {
			if a.Status != entity.SessionRunning {
				continue
			}
			sess, err := s.sessions.FindForUpdate(ctx, a.Id)
			if err != nil {
				return err
			}
			if sess.Status != entity.SessionRunning || sess.StartedAt.After(from) {
				continue
			}
			// Paket yang jatahnya sudah habis sebelum server mati: biarkan
			// scheduler mengakhirinya tepat pada waktunya.
			if r := sess.RemainingSeconds(from); r != nil && *r <= 0 {
				continue
			}
			if outage == nil {
				o, err := s.outages.Create(ctx, from, to)
				if err != nil {
					return err
				}
				outage = &o
			}
			pausedAt := outage.StartedAt
			sess.PausedAt = &pausedAt
			sess.Status = entity.SessionPaused
			if err := s.sessions.AddPause(ctx, sess.Id, pausedAt); err != nil {
				return err
			}
			if sess, err = s.sessions.Save(ctx, sess); err != nil {
				return err
			}
			if err := s.outages.AddSession(ctx, outage.Id, sess.Id); err != nil {
				return err
			}
			if err := s.sessions.AddEvent(ctx, entity.SessionEvent{SessionId: sess.Id, StationId: sess.StationId,
				Type: EventOutage, Message: msg, UserName: "Sistem"}); err != nil {
				return err
			}
			stationIDs = append(stationIDs, sess.StationId)
		}
		return nil
	})
	if err != nil {
		return err
	}
	for _, id := range stationIDs {
		s.realtime.StationChanged(ctx, id)
	}
	if len(stationIDs) > 0 {
		s.realtime.Admins(ctx, EventOutageDetected, map[string]any{"sessions": len(stationIDs)})
	}
	return nil
}

func (s *outageService) RunHeartbeat(ctx context.Context) {
	ticker := time.NewTicker(HeartbeatInterval)
	defer ticker.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-ticker.C:
			if err := s.outages.Beat(ctx, s.now()); err != nil && ctx.Err() == nil {
				log.Printf("⚠️ outage: detak: %v", err)
			}
		}
	}
}

func (s *outageService) Pending(ctx context.Context) ([]response.OutageResponse, error) {
	list, err := s.outages.FindPending(ctx)
	if err != nil {
		return nil, err
	}
	ids := make([]uuid.UUID, len(list))
	for i, o := range list {
		ids[i] = o.Id
	}
	sessions, err := s.outages.FindSessions(ctx, ids)
	if err != nil {
		return nil, err
	}
	out := []response.OutageResponse{}
	for _, o := range list {
		res := outageResponse(o, sessions[o.Id])
		// Semua sesinya sudah ditangani kasir satu per satu: tidak perlu ditanya.
		if res.HeldCount == 0 {
			continue
		}
		out = append(out, res)
	}
	return out, nil
}

func (s *outageService) Resolve(ctx context.Context, actor helper.Actor, id uuid.UUID, compensate bool) (response.OutageResponse, error) {
	var (
		res        response.OutageResponse
		stationIDs []uuid.UUID
	)
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		outage, err := s.outages.FindForUpdate(ctx, id)
		if repository.IsNoRows(err) {
			return helper.NewNotFound("Kejadian server mati tidak ditemukan")
		}
		if err != nil {
			return err
		}
		if outage.Status != entity.OutagePending {
			return helper.NewConflict("Kejadian ini sudah diputuskan")
		}
		linked, err := s.outages.FindSessions(ctx, []uuid.UUID{outage.Id})
		if err != nil {
			return err
		}
		now := s.now()
		for _, l := range linked[outage.Id] {
			if !l.Held(outage.StartedAt) {
				continue
			}
			sess, err := s.sessions.FindForUpdate(ctx, l.SessionId)
			if err != nil {
				return err
			}
			if sess.Status != entity.SessionPaused || sess.PausedAt == nil || !sess.PausedAt.Equal(outage.StartedAt) {
				continue
			}
			var msg string
			if compensate {
				pausedFor := now.Sub(*sess.PausedAt)
				sess.PausedSeconds += int64(pausedFor.Seconds())
				if err := s.sessions.ResumePause(ctx, sess.Id, now); err != nil {
					return err
				}
				msg = "Waktu server mati diganti (" + formatMinutes(int(math.Ceil(pausedFor.Minutes()))) + ") · lanjut main"
			} else {
				if err := s.sessions.DeleteOpenPause(ctx, sess.Id); err != nil {
					return err
				}
				msg = "Waktu server mati tetap dihitung"
			}
			sess.PausedAt = nil
			sess.Status = entity.SessionRunning
			// Paket yang jatahnya habis selama server mati langsung diakhiri
			// scheduler tepat pada saat jatahnya habis.
			sess.EndsAt = endsAtFrom(sess, now)
			if sess, err = s.sessions.Save(ctx, sess); err != nil {
				return err
			}
			if err := s.sessions.AddEvent(ctx, entity.SessionEvent{SessionId: sess.Id, StationId: sess.StationId,
				Type: EventOutage, Message: msg, UserName: actor.Name}); err != nil {
				return err
			}
			stationIDs = append(stationIDs, sess.StationId)
		}
		status := entity.OutageCharged
		if compensate {
			status = entity.OutageCompensated
		}
		if outage, err = s.outages.Resolve(ctx, outage.Id, status, actor.Name, now); err != nil {
			return err
		}
		after, err := s.outages.FindSessions(ctx, []uuid.UUID{outage.Id})
		if err != nil {
			return err
		}
		res = outageResponse(outage, after[outage.Id])
		return nil
	})
	if err != nil {
		return response.OutageResponse{}, err
	}
	for _, sid := range stationIDs {
		s.realtime.StationChanged(ctx, sid)
	}
	s.realtime.Admins(ctx, EventOutageResolved, map[string]any{"id": res.Id, "status": res.Status})
	return res, nil
}

func outageResponse(o entity.Outage, sessions []entity.OutageSession) response.OutageResponse {
	res := response.OutageResponse{
		Id: o.Id, StartedAt: o.StartedAt, EndedAt: o.EndedAt,
		Minutes: int(math.Ceil(o.EndedAt.Sub(o.StartedAt).Minutes())),
		Status:  o.Status, ResolvedBy: o.ResolvedBy, ResolvedAt: o.ResolvedAt,
		Sessions: []response.OutageSessionResponse{},
	}
	for _, s := range sessions {
		held := s.Held(o.StartedAt)
		if held {
			res.HeldCount++
		}
		res.Sessions = append(res.Sessions, response.OutageSessionResponse{
			SessionId: s.SessionId, StationId: s.StationId, StationName: s.StationName,
			BillingMode: s.BillingMode, CustomerName: s.CustomerName, Held: held,
		})
	}
	return res
}
