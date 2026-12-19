package service

import (
	"context"
	"encoding/base64"
	"regexp"
	"strings"

	"sissi-billing/data/request"
	"sissi-billing/data/response"
	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/helper/mapper"
	"sissi-billing/repository"

	"github.com/google/uuid"
)

// CatalogService mengurus data master: pengaturan, tarif, paket, dan produk
// F&B.
type CatalogService interface {
	GetSetting(ctx context.Context) (response.SettingResponse, error)
	SaveSetting(ctx context.Context, in request.SettingRequest) (response.SettingResponse, error)
	GetQris(ctx context.Context) (response.QrisResponse, error)
	SaveQris(ctx context.Context, image string) (response.QrisResponse, error)
	GetTvBackground(ctx context.Context) (response.TvBackgroundResponse, error)
	SaveTvBackground(ctx context.Context, in request.TvBackgroundRequest) (response.TvBackgroundResponse, error)
	DeleteTvImage(ctx context.Context) (response.TvBackgroundResponse, error)
	TvImage(ctx context.Context) ([]byte, string, error)

	ListRatePlans(ctx context.Context) ([]response.RatePlanResponse, error)
	CreateRatePlan(ctx context.Context, in request.RatePlanRequest) (response.RatePlanResponse, error)
	UpdateRatePlan(ctx context.Context, id uuid.UUID, in request.RatePlanRequest) (response.RatePlanResponse, error)
	DeleteRatePlan(ctx context.Context, id uuid.UUID) error
	CreateRateRule(ctx context.Context, planID uuid.UUID, in request.RateRuleRequest) (response.RateRuleResponse, error)
	UpdateRateRule(ctx context.Context, id uuid.UUID, in request.RateRuleRequest) (response.RateRuleResponse, error)
	DeleteRateRule(ctx context.Context, id uuid.UUID) error

	ListPackages(ctx context.Context) ([]response.PackageResponse, error)
	CreatePackage(ctx context.Context, in request.PackageRequest) (response.PackageResponse, error)
	UpdatePackage(ctx context.Context, id uuid.UUID, in request.PackageRequest) (response.PackageResponse, error)
	DeletePackage(ctx context.Context, id uuid.UUID) error

	ListProducts(ctx context.Context) ([]response.ProductResponse, error)
	CreateProduct(ctx context.Context, in request.ProductRequest) (response.ProductResponse, error)
	UpdateProduct(ctx context.Context, id uuid.UUID, in request.ProductRequest) (response.ProductResponse, error)
	DeleteProduct(ctx context.Context, id uuid.UUID) error
}

type catalogService struct {
	settings repository.SettingRepository
	pricing  repository.PricingRepository
	products repository.ProductRepository
	realtime RealtimeService
}

func NewCatalogService(settings repository.SettingRepository, pricing repository.PricingRepository,
	products repository.ProductRepository, realtime RealtimeService) CatalogService {
	return &catalogService{settings: settings, pricing: pricing, products: products, realtime: realtime}
}

func (s *catalogService) GetSetting(ctx context.Context) (response.SettingResponse, error) {
	st, err := s.settings.Get(ctx)
	return mapper.Setting(st), err
}

func (s *catalogService) SaveSetting(ctx context.Context, in request.SettingRequest) (response.SettingResponse, error) {
	// Kasir lama tidak mengirim field baru: pertahankan nilai tersimpan.
	current, curErr := s.settings.Get(ctx)
	grace := 10
	loyaltyEnabled := false
	loyaltyEarnPerRp := int64(10000)
	loyaltyPointValueRp := int64(500)
	enableConsole, enablePc := true, true
	prepay := false
	if curErr == nil {
		enableConsole, enablePc = current.EnableConsole, current.EnablePc
		prepay = current.PrepayPackages
		grace = current.PcOfflineGraceMinutes
		loyaltyEnabled = current.LoyaltyEnabled
		loyaltyEarnPerRp = current.LoyaltyEarnPerRp
		loyaltyPointValueRp = current.LoyaltyPointValueRp
	}
	if in.PcOfflineGraceMinutes != nil {
		grace = *in.PcOfflineGraceMinutes
	}
	if in.EnableConsole != nil {
		enableConsole = *in.EnableConsole
	}
	if in.EnablePc != nil {
		enablePc = *in.EnablePc
	}
	if in.PrepayPackages != nil {
		prepay = *in.PrepayPackages
	}
	if !enableConsole && !enablePc {
		return response.SettingResponse{}, helper.NewBadRequest("Nyalakan minimal satu: billing PlayStation atau PC warnet")
	}
	if in.LoyaltyEnabled != nil {
		loyaltyEnabled = *in.LoyaltyEnabled
	}
	if in.LoyaltyEarnPerRp != nil {
		loyaltyEarnPerRp = *in.LoyaltyEarnPerRp
	}
	if in.LoyaltyPointValueRp != nil {
		loyaltyPointValueRp = *in.LoyaltyPointValueRp
	}
	st, err := s.settings.Save(ctx, entity.Setting{
		BusinessName: strings.TrimSpace(in.BusinessName), Address: in.Address, Phone: in.Phone,
		WarnBeforeMinutes: in.WarnBeforeMinutes, TaxPercent: in.TaxPercent,
		ReceiptFooter: in.ReceiptFooter, IdleMessage: in.IdleMessage, BookingHoldMinutes: in.BookingHoldMinutes,
		PcOfflineGraceMinutes: grace,
		LoyaltyEnabled:        loyaltyEnabled,
		LoyaltyEarnPerRp:      loyaltyEarnPerRp,
		LoyaltyPointValueRp:   loyaltyPointValueRp,
		EnableConsole:         enableConsole,
		EnablePc:              enablePc,
		PrepayPackages:        prepay,
	})
	if err != nil {
		return response.SettingResponse{}, err
	}
	// Nama rental & pesan layar tunggu tampil di TV.
	s.realtime.RefreshAllDevices(ctx)
	return mapper.Setting(st), nil
}

// notFoundAs mengubah "tidak ada baris" (termasuk data milik rental lain)
// menjadi 404 dengan pesan yang diberikan.
func notFoundAs(err error, message string) error {
	if repository.IsNoRows(err) {
		return helper.NewNotFound(message)
	}
	return err
}

// MaxQrisBytes membatasi ukuran gambar QRIS setelah di-decode. Kasir web
// sudah memperkecilnya sebelum upload; ini hanya pagar pengaman.
const MaxQrisBytes = 1 << 20

var qrisPrefix = regexp.MustCompile(`^data:image/(png|jpeg|webp);base64,`)

func (s *catalogService) GetQris(ctx context.Context) (response.QrisResponse, error) {
	img, at, err := s.settings.GetQris(ctx)
	return response.QrisResponse{Image: img, UpdatedAt: at}, err
}

// SaveQris menyimpan gambar QRIS ("" = hapus).
func (s *catalogService) SaveQris(ctx context.Context, image string) (response.QrisResponse, error) {
	image = strings.TrimSpace(image)
	if image != "" {
		m := qrisPrefix.FindString(image)
		if m == "" {
			return response.QrisResponse{}, helper.NewBadRequest("Gambar QRIS harus PNG, JPG, atau WebP")
		}
		raw, err := base64.StdEncoding.DecodeString(image[len(m):])
		if err != nil {
			return response.QrisResponse{}, helper.NewBadRequest("Gambar QRIS rusak")
		}
		if len(raw) > MaxQrisBytes {
			return response.QrisResponse{}, helper.NewBadRequest("Gambar QRIS terlalu besar (maksimal 1 MB)")
		}
	}
	if err := s.settings.SaveQris(ctx, image); err != nil {
		return response.QrisResponse{}, err
	}
	return s.GetQris(ctx)
}

func ratePlanFrom(in request.RatePlanRequest) entity.RatePlan {
	rounding := in.RoundingMinutes
	if rounding < 1 {
		rounding = 1
	}
	return entity.RatePlan{
		Name: strings.TrimSpace(in.Name), ConsoleType: strings.TrimSpace(in.ConsoleType), PricePerHour: in.PricePerHour,
		MinMinutes: in.MinMinutes, RoundingMinutes: rounding, IsActive: in.IsActive == nil || *in.IsActive,
	}
}

func (s *catalogService) ListRatePlans(ctx context.Context) ([]response.RatePlanResponse, error) {
	items, counts, err := s.pricing.FindRatePlans(ctx)
	if err != nil {
		return nil, err
	}
	rules, err := s.pricing.FindRules(ctx, false)
	if err != nil {
		return nil, err
	}
	out := make([]response.RatePlanResponse, 0, len(items))
	for _, r := range items {
		out = append(out, mapper.RatePlan(r, counts[r.Id], rules[r.Id]))
	}
	return out, nil
}

func (s *catalogService) CreateRatePlan(ctx context.Context, in request.RatePlanRequest) (response.RatePlanResponse, error) {
	r, err := s.pricing.CreateRatePlan(ctx, ratePlanFrom(in))
	return mapper.RatePlan(r, 0, nil), err
}

func (s *catalogService) UpdateRatePlan(ctx context.Context, id uuid.UUID, in request.RatePlanRequest) (response.RatePlanResponse, error) {
	r := ratePlanFrom(in)
	r.Id = id
	r, err := s.pricing.UpdateRatePlan(ctx, r)
	if repository.IsNoRows(err) {
		return response.RatePlanResponse{}, helper.NewNotFound("Tarif tidak ditemukan")
	}
	if err == nil {
		s.realtime.BroadcastAllStations(ctx)
	}
	return mapper.RatePlan(r, 0, nil), err
}

func (s *catalogService) DeleteRatePlan(ctx context.Context, id uuid.UUID) error {
	_, counts, err := s.pricing.FindRatePlans(ctx)
	if err != nil {
		return err
	}
	if counts[id] > 0 {
		return helper.NewConflict("Tarif masih dipakai stasiun. Pindahkan stasiunnya ke tarif lain dulu.")
	}
	return notFoundAs(s.pricing.DeleteRatePlan(ctx, id), "Tarif tidak ditemukan")
}

func packageFrom(in request.PackageRequest) entity.Package {
	return entity.Package{
		Name: strings.TrimSpace(in.Name), ConsoleType: strings.TrimSpace(in.ConsoleType),
		DurationMinutes: in.DurationMinutes, Price: in.Price, IsActive: in.IsActive == nil || *in.IsActive,
	}
}

func (s *catalogService) ListPackages(ctx context.Context) ([]response.PackageResponse, error) {
	items, err := s.pricing.FindPackages(ctx, false)
	return mapper.Packages(items), err
}

func (s *catalogService) resolvePackageItems(ctx context.Context, items []request.PackageItemRequest) ([]entity.PackageItem, error) {
	if len(items) == 0 {
		return nil, nil
	}
	merged := map[uuid.UUID]int{}
	order := make([]uuid.UUID, 0, len(items))
	for _, it := range items {
		if it.Qty < 1 {
			return nil, helper.NewBadRequest("Jumlah item kombo minimal 1")
		}
		if _, seen := merged[it.ProductId]; !seen {
			if _, err := s.products.FindById(ctx, it.ProductId); err != nil {
				return nil, helper.NewBadRequest("Produk item kombo tidak ditemukan")
			}
			order = append(order, it.ProductId)
		}
		merged[it.ProductId] += it.Qty
	}
	out := make([]entity.PackageItem, 0, len(order))
	for _, pid := range order {
		out = append(out, entity.PackageItem{ProductId: pid, Qty: merged[pid]})
	}
	return out, nil
}

func (s *catalogService) CreatePackage(ctx context.Context, in request.PackageRequest) (response.PackageResponse, error) {
	items, err := s.resolvePackageItems(ctx, in.Items)
	if err != nil {
		return response.PackageResponse{}, err
	}
	p := packageFrom(in)
	if err := applyPackageWindow(&p, in); err != nil {
		return response.PackageResponse{}, err
	}
	p, err = s.pricing.CreatePackage(ctx, p)
	if err != nil {
		return response.PackageResponse{}, err
	}
	if len(items) > 0 {
		if err := s.pricing.ReplacePackageItems(ctx, p.Id, items); err != nil {
			return response.PackageResponse{}, err
		}
		if reloaded, err := s.pricing.FindPackage(ctx, p.Id); err == nil {
			p = reloaded
		}
	}
	s.realtime.RefreshAllDevices(ctx)
	return mapper.Package(p), nil
}

func (s *catalogService) UpdatePackage(ctx context.Context, id uuid.UUID, in request.PackageRequest) (response.PackageResponse, error) {
	items, err := s.resolvePackageItems(ctx, in.Items)
	if err != nil {
		return response.PackageResponse{}, err
	}
	before, err := s.pricing.FindPackage(ctx, id)
	if err != nil {
		return response.PackageResponse{}, notFoundAs(err, "Paket tidak ditemukan")
	}
	p := packageFrom(in)
	p.Id = id
	p.AvailableDays, p.AvailableStart, p.AvailableEnd = before.AvailableDays, before.AvailableStart, before.AvailableEnd
	if err := applyPackageWindow(&p, in); err != nil {
		return response.PackageResponse{}, err
	}
	p, err = s.pricing.UpdatePackage(ctx, p)
	if repository.IsNoRows(err) {
		return response.PackageResponse{}, helper.NewNotFound("Paket tidak ditemukan")
	}
	if err != nil {
		return response.PackageResponse{}, err
	}
	if err := s.pricing.ReplacePackageItems(ctx, p.Id, items); err != nil {
		return response.PackageResponse{}, err
	}
	if reloaded, err := s.pricing.FindPackage(ctx, p.Id); err == nil {
		p = reloaded
	}
	s.realtime.RefreshAllDevices(ctx)
	return mapper.Package(p), nil
}

func (s *catalogService) DeletePackage(ctx context.Context, id uuid.UUID) error {
	err := notFoundAs(s.pricing.DeletePackage(ctx, id), "Paket tidak ditemukan")
	if err == nil {
		s.realtime.RefreshAllDevices(ctx)
	}
	return err
}

func productFrom(in request.ProductRequest) entity.Product {
	category := strings.TrimSpace(in.Category)
	if category == "" {
		category = "Makanan"
	}
	return entity.Product{
		Name: strings.TrimSpace(in.Name), Category: category, Price: in.Price, Stock: in.Stock,
		IsActive: in.IsActive == nil || *in.IsActive,
	}
}

func (s *catalogService) ListProducts(ctx context.Context) ([]response.ProductResponse, error) {
	items, err := s.products.FindAll(ctx, false)
	if err != nil {
		return nil, err
	}
	sold, err := s.products.SoldToday(ctx)
	if err != nil {
		return nil, err
	}
	out := make([]response.ProductResponse, 0, len(items))
	for _, p := range items {
		out = append(out, mapper.Product(p, sold[p.Id]))
	}
	return out, nil
}

func (s *catalogService) CreateProduct(ctx context.Context, in request.ProductRequest) (response.ProductResponse, error) {
	p, err := s.products.Create(ctx, productFrom(in))
	return mapper.Product(p, 0), err
}

func (s *catalogService) UpdateProduct(ctx context.Context, id uuid.UUID, in request.ProductRequest) (response.ProductResponse, error) {
	p := productFrom(in)
	p.Id = id
	p, err := s.products.Update(ctx, p)
	if repository.IsNoRows(err) {
		return response.ProductResponse{}, helper.NewNotFound("Produk tidak ditemukan")
	}
	return mapper.Product(p, 0), err
}

func (s *catalogService) DeleteProduct(ctx context.Context, id uuid.UUID) error {
	return notFoundAs(s.products.Delete(ctx, id), "Produk tidak ditemukan")
}

func ruleFrom(in request.RateRuleRequest) (entity.RateRule, error) {
	if in.StartMinute == in.EndMinute || (in.EndMinute == 1440 && in.StartMinute == 0) {
		return entity.RateRule{}, helper.NewBadRequest("Jam mulai dan selesai tidak boleh sama")
	}
	end := in.EndMinute
	if end == 1440 {
		end = 0
	}
	return entity.RateRule{
		Name: strings.TrimSpace(in.Name), Days: in.Days, StartMinute: in.StartMinute, EndMinute: end,
		PricePerHour: in.PricePerHour, IsActive: in.IsActive == nil || *in.IsActive,
	}, nil
}

func (s *catalogService) CreateRateRule(ctx context.Context, planID uuid.UUID, in request.RateRuleRequest) (response.RateRuleResponse, error) {
	if _, err := s.pricing.FindRatePlan(ctx, planID); err != nil {
		return response.RateRuleResponse{}, helper.NewNotFound("Tarif tidak ditemukan")
	}
	r, err := ruleFrom(in)
	if err != nil {
		return response.RateRuleResponse{}, err
	}
	r.RatePlanId = planID
	if r, err = s.pricing.CreateRule(ctx, r); err != nil {
		return response.RateRuleResponse{}, err
	}
	s.realtime.BroadcastAllStations(ctx)
	return mapper.RateRule(r), nil
}

func (s *catalogService) UpdateRateRule(ctx context.Context, id uuid.UUID, in request.RateRuleRequest) (response.RateRuleResponse, error) {
	r, err := ruleFrom(in)
	if err != nil {
		return response.RateRuleResponse{}, err
	}
	r.Id = id
	r, err = s.pricing.UpdateRule(ctx, r)
	if repository.IsNoRows(err) {
		return response.RateRuleResponse{}, helper.NewNotFound("Aturan tarif tidak ditemukan")
	}
	if err != nil {
		return response.RateRuleResponse{}, err
	}
	s.realtime.BroadcastAllStations(ctx)
	return mapper.RateRule(r), nil
}

func (s *catalogService) DeleteRateRule(ctx context.Context, id uuid.UUID) error {
	if err := notFoundAs(s.pricing.DeleteRule(ctx, id), "Aturan tarif tidak ditemukan"); err != nil {
		return err
	}
	s.realtime.BroadcastAllStations(ctx)
	return nil
}
