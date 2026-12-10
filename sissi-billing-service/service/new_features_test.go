package service

import (
	"context"
	"testing"
	"time"

	"sissi-billing/data/request"
	"sissi-billing/entity"
	"sissi-billing/helper/mapper"
	"sissi-billing/repository"

	"github.com/google/uuid"
)

func TestValidatePublicBooking(t *testing.T) {
	stID := uuid.New()
	pkgID := uuid.New()
	start := time.Now().Add(time.Hour)

	// Valid duration booking
	req, err := ValidatePublicBooking(request.PublicBookingRequest{
		StationId:       stID,
		CustomerName:    "  Budi Santoso ",
		Phone:           "0812-3456-7890",
		StartAt:         start,
		DurationMinutes: 120,
		Note:            "  Stik 2  ",
	})
	if err != nil {
		t.Fatalf("expected valid public booking, got %v", err)
	}
	if req.CustomerName != "Budi Santoso" || req.DurationMinutes != 120 || req.Note != "Stik 2" {
		t.Fatalf("unexpected normalized booking request: %+v", req)
	}

	// Valid package booking even when duration_minutes=0
	req, err = ValidatePublicBooking(request.PublicBookingRequest{
		StationId:    stID,
		CustomerName: "Andi",
		Phone:        "+628123456789",
		StartAt:      start,
		PackageId:    &pkgID,
	})
	if err != nil {
		t.Fatalf("expected valid package booking, got %v", err)
	}
	if req.PackageId == nil || *req.PackageId != pkgID {
		t.Fatalf("expected package id to be preserved")
	}

	// Invalid phone
	if _, err := ValidatePublicBooking(request.PublicBookingRequest{
		StationId:       stID,
		CustomerName:    "Andi",
		Phone:           "123",
		StartAt:         start,
		DurationMinutes: 60,
	}); err == nil {
		t.Fatalf("expected short phone to fail validation")
	}

	// Missing package and too-short duration
	if _, err := ValidatePublicBooking(request.PublicBookingRequest{
		StationId:       stID,
		CustomerName:    "Andi",
		Phone:           "081234567890",
		StartAt:         start,
		DurationMinutes: 5,
	}); err == nil {
		t.Fatalf("expected 5-minute booking without package to fail")
	}
}

func TestBuildBranchesSummary(t *testing.T) {
	b1 := uuid.New()
	b2 := uuid.New()
	now := time.Now()
	summary := BuildBranchesSummary("Grup Loka", b1, []repository.BranchMetrics{
		{
			TenantId:          b1,
			Name:              "Cabang Pusat",
			Slug:              "cabang-pusat",
			Status:            "active",
			StationsTotal:     10,
			StationsBusy:      6,
			StationsEnded:     1,
			SessionsToday:     22,
			RevenueToday:      850000,
			TransactionsToday: 20,
			Revenue30d:        18500000,
			Sessions30d:       540,
		},
		{
			TenantId:          b2,
			Name:              "Cabang Timur",
			Slug:              "cabang-timur",
			Status:            "active",
			StationsTotal:     8,
			StationsBusy:      4,
			StationsEnded:     0,
			SessionsToday:     14,
			RevenueToday:      520000,
			TransactionsToday: 13,
			Revenue30d:        11200000,
			Sessions30d:       310,
		},
	}, now)

	if summary.GroupName != "Grup Loka" || summary.TotalBranches != 2 {
		t.Fatalf("unexpected header: %+v", summary)
	}
	if summary.StationsTotal != 18 || summary.StationsBusy != 11 {
		t.Fatalf("expected 11/18 stations busy, got %d/%d", summary.StationsBusy, summary.StationsTotal)
	}
	if summary.RevenueToday != 1370000 || summary.Revenue30d != 29700000 || summary.SessionsToday != 36 {
		t.Fatalf("unexpected totals: today=%d 30d=%d sessions=%d", summary.RevenueToday, summary.Revenue30d, summary.SessionsToday)
	}
	if !summary.Branches[0].IsCurrent || summary.Branches[1].IsCurrent {
		t.Fatalf("expected only branch 0 to be current")
	}
	if summary.Branches[0].OccupancyPercent != 70 || summary.Branches[1].OccupancyPercent != 50 {
		t.Fatalf("expected occupancy 70%% and 50%%, got %d%% and %d%%",
			summary.Branches[0].OccupancyPercent, summary.Branches[1].OccupancyPercent)
	}
}

type stubProductRepo struct {
	repository.ProductRepository
	items map[uuid.UUID]entity.Product
}

func (r *stubProductRepo) FindById(_ context.Context, id uuid.UUID) (entity.Product, error) {
	if p, ok := r.items[id]; ok {
		return p, nil
	}
	return entity.Product{}, context.DeadlineExceeded
}

func TestResolvePackageItemsDeduplicatesCombo(t *testing.T) {
	p1 := uuid.New()
	p2 := uuid.New()
	svc := &catalogService{
		products: &stubProductRepo{
			items: map[uuid.UUID]entity.Product{
				p1: {Id: p1, Name: "Es Teh", Price: 5000, IsActive: true},
				p2: {Id: p2, Name: "Indomie", Price: 12000, IsActive: true},
			},
		},
	}

	resolved, err := svc.resolvePackageItems(context.Background(), []request.PackageItemRequest{
		{ProductId: p1, Qty: 1},
		{ProductId: p2, Qty: 2},
		{ProductId: p1, Qty: 2},
	})
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if len(resolved) != 2 || resolved[0].ProductId != p1 || resolved[0].Qty != 3 || resolved[1].ProductId != p2 || resolved[1].Qty != 2 {
		t.Fatalf("expected merged combo items [(p1,3),(p2,2)], got %+v", resolved)
	}

	// Mapper preserves combo items
	dto := mapper.Package(entity.Package{
		Id:              uuid.New(),
		Name:            "Kombo 2 Jam",
		DurationMinutes: 120,
		Price:           25000,
		IsActive:        true,
		Items: []entity.PackageItem{
			{ProductId: p1, ProductName: "Es Teh", ProductPrice: 5000, Qty: 3},
		},
	})
	if len(dto.Items) != 1 || dto.Items[0].ProductName != "Es Teh" || dto.Items[0].Qty != 3 {
		t.Fatalf("unexpected mapped package dto: %+v", dto)
	}
}

type stubMemberRepo struct {
	repository.MemberRepository
	member  entity.Member
	ledgers []entity.MemberLedger
	points  []entity.MemberPointLedger
}

func (r *stubMemberRepo) FindForUpdate(_ context.Context, id uuid.UUID) (entity.Member, error) {
	return r.member, nil
}
func (r *stubMemberRepo) FindById(_ context.Context, id uuid.UUID) (entity.Member, error) {
	return r.member, nil
}
func (r *stubMemberRepo) ApplyLedger(_ context.Context, _ entity.Member, l entity.MemberLedger) (entity.MemberLedger, error) {
	r.member.Balance = l.BalanceAfter
	r.ledgers = append(r.ledgers, l)
	return l, nil
}
func (r *stubMemberRepo) ApplyPoints(_ context.Context, _ entity.Member, l entity.MemberPointLedger) (entity.MemberPointLedger, error) {
	r.member.LoyaltyPoints = l.BalanceAfter
	r.points = append(r.points, l)
	return l, nil
}

func TestMemberLoyaltyCheckoutRedeemAndEarn(t *testing.T) {
	mid := uuid.New()
	repo := &stubMemberRepo{
		member: entity.Member{
			Id:            mid,
			Code:          "M0001",
			Name:          "Raka",
			Balance:       100000,
			LoyaltyPoints: 20,
			IsActive:      true,
		},
	}
	setting := entity.Setting{
		LoyaltyEnabled:      true,
		LoyaltyEarnPerRp:    10000,
		LoyaltyPointValueRp: 500,
	}

	// Subtotal Rp50.000, redeem 10 points (= Rp5.000 discount) -> total Rp45.000 -> earn 4 points
	payer, err := prepareMemberCheckout(context.Background(), repo, setting, &mid, entity.PaymentCash, 50000, 0, 10)
	if err != nil {
		t.Fatalf("prepareMemberCheckout failed: %v", err)
	}
	if payer.pointsRedeemed != 10 || payer.pointsDiscount != 5000 {
		t.Fatalf("expected 10 points / Rp5000 discount, got %d / %d", payer.pointsRedeemed, payer.pointsDiscount)
	}
	earned := payer.computeEarned(45000)
	if earned != 4 {
		t.Fatalf("expected 4 earned points, got %d", earned)
	}

	trx := entity.Transaction{Id: uuid.New(), Number: "TRX-TEST-0001", Total: 45000}
	if err := payer.settle(context.Background(), trx, "Kasir"); err != nil {
		t.Fatalf("settle failed: %v", err)
	}
	// 20 - 10 + 4 = 14 points
	if repo.member.LoyaltyPoints != 14 {
		t.Fatalf("expected final points 14, got %d", repo.member.LoyaltyPoints)
	}
	if len(repo.points) != 2 || repo.points[0].Kind != entity.PointRedeem || repo.points[1].Kind != entity.PointEarn {
		t.Fatalf("unexpected point ledger entries: %+v", repo.points)
	}
}
