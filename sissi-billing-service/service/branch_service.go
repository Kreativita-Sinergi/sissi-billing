package service

import (
	"context"
	"strings"
	"time"

	"sissi-billing/data/request"
	"sissi-billing/data/response"
	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/repository"

	"github.com/google/uuid"
)

// BranchService menyediakan ringkasan multi-cabang untuk pemilik yang memiliki
// lebih dari satu rental, serta penautan cabang milik owner yang sama.
type BranchService interface {
	Summary(ctx context.Context) (response.BranchesSummaryResponse, error)
	LinkBranch(ctx context.Context, in request.LinkBranchRequest) (response.BranchesSummaryResponse, error)
}

type branchService struct {
	tx       repository.TxManager
	branches repository.BranchRepository
	tenants  repository.TenantRepository
	users    repository.UserRepository
}

func NewBranchService(tx repository.TxManager, branches repository.BranchRepository,
	tenants repository.TenantRepository, users repository.UserRepository) BranchService {
	return &branchService{tx: tx, branches: branches, tenants: tenants, users: users}
}

// BuildBranchesSummary menggabungkan metrik beberapa cabang menjadi ringkasan
// multi-cabang (fungsi murni yang mudah diuji).
func BuildBranchesSummary(groupName string, selfTenantID uuid.UUID, metrics []repository.BranchMetrics, now time.Time) response.BranchesSummaryResponse {
	out := response.BranchesSummaryResponse{
		GroupName:     groupName,
		TotalBranches: len(metrics),
		Branches:      make([]response.BranchSummaryItem, 0, len(metrics)),
		ServerTime:    now,
	}
	for _, m := range metrics {
		used := m.StationsBusy + m.StationsEnded
		occ := 0
		if m.StationsTotal > 0 {
			occ = (used * 100) / m.StationsTotal
			if occ > 100 {
				occ = 100
			}
		}
		out.StationsTotal += m.StationsTotal
		out.StationsBusy += used
		out.SessionsToday += m.SessionsToday
		out.RevenueToday += m.RevenueToday
		out.Revenue30d += m.Revenue30d
		out.Branches = append(out.Branches, response.BranchSummaryItem{
			TenantId:          m.TenantId,
			Name:              m.Name,
			Slug:              m.Slug,
			Status:            m.Status,
			IsCurrent:         m.TenantId == selfTenantID,
			StationsTotal:     m.StationsTotal,
			StationsBusy:      m.StationsBusy,
			StationsEnded:     m.StationsEnded,
			OccupancyPercent:  occ,
			SessionsToday:     m.SessionsToday,
			RevenueToday:      m.RevenueToday,
			TransactionsToday: m.TransactionsToday,
			Revenue30d:        m.Revenue30d,
			Sessions30d:       m.Sessions30d,
		})
	}
	return out
}

func (s *branchService) Summary(ctx context.Context) (response.BranchesSummaryResponse, error) {
	selfID, ok := helper.TenantID(ctx)
	if !ok {
		return response.BranchesSummaryResponse{}, helper.NewUnauthorized("Tenant tidak dikenali")
	}
	self, err := s.tenants.FindById(ctx, selfID)
	if err != nil {
		return response.BranchesSummaryResponse{}, err
	}
	groupName := ""
	if self.BranchGroupId != nil {
		groupName, _ = s.branches.GroupName(ctx, *self.BranchGroupId)
	}
	now := time.Now()
	today := startOfDay(now)
	tomorrow := today.AddDate(0, 0, 1)
	since30d := today.AddDate(0, 0, -29)
	metrics, err := s.branches.MetricsForGroup(ctx, self.BranchGroupId, selfID, today, tomorrow, since30d)
	if err != nil {
		return response.BranchesSummaryResponse{}, err
	}
	return BuildBranchesSummary(groupName, selfID, metrics, now), nil
}

func (s *branchService) LinkBranch(ctx context.Context, in request.LinkBranchRequest) (response.BranchesSummaryResponse, error) {
	selfID, ok := helper.TenantID(ctx)
	if !ok {
		return response.BranchesSummaryResponse{}, helper.NewUnauthorized("Tenant tidak dikenali")
	}
	targetUser, err := s.users.FindByUsername(ctx, strings.TrimSpace(in.Username))
	if err != nil || !helper.CheckPassword(targetUser.PasswordHash, in.Password) {
		return response.BranchesSummaryResponse{}, helper.NewUnauthorized("Username atau password pemilik cabang tidak cocok")
	}
	if !targetUser.IsActive || targetUser.Role != entity.RoleOwner {
		return response.BranchesSummaryResponse{}, helper.NewForbidden("Hanya akun pemilik aktif yang dapat ditautkan sebagai cabang")
	}
	if targetUser.TenantId == selfID {
		return response.BranchesSummaryResponse{}, helper.NewBadRequest("Akun tersebut milik cabang yang sedang Anda buka")
	}
	targetTenant, err := s.tenants.FindById(ctx, targetUser.TenantId)
	if err != nil || targetTenant.IsPlatform() || targetTenant.Status == entity.TenantSuspended {
		return response.BranchesSummaryResponse{}, helper.NewBadRequest("Cabang tujuan tidak aktif atau tidak valid")
	}
	selfTenant, err := s.tenants.FindById(ctx, selfID)
	if err != nil {
		return response.BranchesSummaryResponse{}, err
	}

	err = s.tx.Do(ctx, func(ctx context.Context) error {
		switch {
		case selfTenant.BranchGroupId == nil && targetTenant.BranchGroupId == nil:
			name := strings.TrimSpace(in.GroupName)
			if name == "" {
				name = "Grup " + selfTenant.Name
			}
			gid, err := s.branches.CreateGroup(ctx, name)
			if err != nil {
				return err
			}
			if err := s.branches.AssignGroup(ctx, selfTenant.Id, gid); err != nil {
				return err
			}
			return s.branches.AssignGroup(ctx, targetTenant.Id, gid)
		case selfTenant.BranchGroupId != nil && targetTenant.BranchGroupId == nil:
			return s.branches.AssignGroup(ctx, targetTenant.Id, *selfTenant.BranchGroupId)
		case selfTenant.BranchGroupId == nil && targetTenant.BranchGroupId != nil:
			return s.branches.AssignGroup(ctx, selfTenant.Id, *targetTenant.BranchGroupId)
		default:
			return s.branches.MergeGroups(ctx, *targetTenant.BranchGroupId, *selfTenant.BranchGroupId)
		}
	})
	if err != nil {
		return response.BranchesSummaryResponse{}, err
	}
	return s.Summary(ctx)
}
