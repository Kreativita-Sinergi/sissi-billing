package service

import (
	"context"
	"fmt"
	"net/http"
	"net/mail"
	"os"
	"strconv"
	"strings"
	"time"

	"sissi-billing/data/request"
	"sissi-billing/data/response"
	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/helper/mapper"
	"sissi-billing/repository"

	"github.com/google/uuid"
)

type AuthService interface {
	// Register mendaftarkan rental baru (tenant + pemilik + data awal) dan
	// langsung login.
	Register(ctx context.Context, in request.RegisterRequest, ip string) (response.LoginResponse, error)
	Login(ctx context.Context, in request.LoginRequest, ip string) (response.LoginResponse, error)
	Me(ctx context.Context, id uuid.UUID) (response.MeResponse, error)
	ChangePassword(ctx context.Context, id uuid.UUID, in request.ChangePasswordRequest) error

	ListUsers(ctx context.Context) ([]response.UserResponse, error)
	CreateUser(ctx context.Context, in request.UserRequest) (response.UserResponse, error)
	UpdateUser(ctx context.Context, id uuid.UUID, in request.UserRequest) (response.UserResponse, error)
	DeleteUser(ctx context.Context, actor helper.Actor, id uuid.UUID) error
}

type authService struct {
	tx       repository.TxManager
	users    repository.UserRepository
	tenants  repository.TenantRepository
	settings repository.SettingRepository
	pricing  repository.PricingRepository
	jwt      JWTService
	limiter  *helper.LoginLimiter
	// registers membatasi jumlah pendaftaran per alamat IP.
	registers *helper.LoginLimiter
	// trial: lama trial rental baru (pengaturan platform); nil = env TRIAL_DAYS / 14.
	trial TrialDaysProvider
}

// TrialDaysProvider: lama masa uji coba rental baru (PlatformService).
type TrialDaysProvider interface {
	TrialDays(ctx context.Context) int
}

func NewAuthService(tx repository.TxManager, users repository.UserRepository, tenants repository.TenantRepository,
	settings repository.SettingRepository, pricing repository.PricingRepository, jwt JWTService, trial TrialDaysProvider) AuthService {
	return &authService{
		tx: tx, users: users, tenants: tenants, settings: settings, pricing: pricing, jwt: jwt,
		limiter:   helper.NewLoginLimiter(5, 5*time.Minute),
		registers: helper.NewLoginLimiter(envInt("REGISTER_LIMIT_PER_HOUR", 5), time.Hour),
		trial:     trial,
	}
}

func (s *authService) trialDays(ctx context.Context) int {
	if s.trial != nil {
		return s.trial.TrialDays(ctx)
	}
	return defaultTrialDays()
}

func envInt(key string, fallback int) int {
	if v, err := strconv.Atoi(strings.TrimSpace(os.Getenv(key))); err == nil && v > 0 {
		return v
	}
	return fallback
}

// weakPasswords: password bawaan seeder dan yang paling sering ditebak.
var weakPasswords = map[string]bool{
	"admin123": true, "kasir123": true, "123456": true, "1234567": true, "12345678": true,
	"password": true, "admin": true, "kasir": true, "qwerty": true,
}

const usernameTaken = "Username sudah dipakai, coba yang lain"

func tooManyAttempts(message string, wait time.Duration) error {
	return &helper.AppError{
		Status: http.StatusTooManyRequests, Code: "TOO_MANY_ATTEMPTS",
		Message: fmt.Sprintf(message, int(wait.Minutes())+1),
	}
}

// validEmail: alamat email biasa (tanpa nama tampilan), domain bertitik.
func validEmail(email string) bool {
	if len(email) > 254 || strings.ContainsAny(email, " \t\r\n") {
		return false
	}
	addr, err := mail.ParseAddress(email)
	if err != nil || addr.Address != email {
		return false
	}
	at := strings.LastIndex(email, "@")
	domain := email[at+1:]
	return at > 0 && strings.Contains(domain, ".") && !strings.HasPrefix(domain, ".") && !strings.HasSuffix(domain, ".")
}

// validPhone: 8–15 angka (spasi, tanda hubung, titik, kurung, dan + boleh).
func validPhone(phone string) bool {
	digits := 0
	for _, r := range phone {
		switch {
		case r >= '0' && r <= '9':
			digits++
		case strings.ContainsRune(" -.()+", r):
		default:
			return false
		}
	}
	return digits >= 8 && digits <= 15
}

func (s *authService) Register(ctx context.Context, in request.RegisterRequest, ip string) (response.LoginResponse, error) {
	if wait, blocked := s.registers.Blocked(ip, "register"); blocked {
		return response.LoginResponse{}, tooManyAttempts("Terlalu banyak pendaftaran dari jaringan ini. Coba lagi dalam %d menit.", wait)
	}
	business := strings.TrimSpace(in.BusinessName)
	name := strings.TrimSpace(in.Name)
	email := strings.ToLower(strings.TrimSpace(in.Email))
	phone := strings.TrimSpace(in.Phone)
	switch {
	case business == "" || len(business) > 100:
		return response.LoginResponse{}, helper.NewBadRequest("Nama rental wajib diisi (maksimal 100 karakter)")
	case name == "" || len(name) > 100:
		return response.LoginResponse{}, helper.NewBadRequest("Nama kamu wajib diisi (maksimal 100 karakter)")
	case !validEmail(email):
		return response.LoginResponse{}, helper.NewBadRequest("Email tidak valid")
	case !validPhone(phone):
		return response.LoginResponse{}, helper.NewBadRequest("Nomor HP/WhatsApp tidak valid")
	case len(in.Password) < 8:
		return response.LoginResponse{}, helper.NewBadRequest("Password minimal 8 karakter")
	case len(in.Password) > 72:
		return response.LoginResponse{}, helper.NewBadRequest("Password maksimal 72 karakter")
	case weakPasswords[strings.ToLower(in.Password)]:
		return response.LoginResponse{}, helper.NewBadRequest("Password terlalu mudah ditebak. Pakai kombinasi lain.")
	}
	// Setiap percobaan yang sampai ke database dihitung (juga yang gagal
	// karena email sudah ada), supaya tidak bisa dipakai menebak email.
	s.registers.Fail(ip, "register")

	hash, err := helper.HashPassword(in.Password)
	if err != nil {
		return response.LoginResponse{}, err
	}
	trialDays := s.trialDays(ctx)
	var user entity.User
	var tenant entity.Tenant
	err = s.tx.Do(ctx, func(ctx context.Context) error {
		if _, err := s.users.FindByUsername(ctx, email); err == nil {
			return helper.NewConflict("Email sudah terdaftar")
		} else if !repository.IsNoRows(err) {
			return err
		}
		trialEnds := time.Now().AddDate(0, 0, trialDays)
		if tenant, err = s.tenants.Create(ctx, entity.Tenant{
			Name: business, Status: entity.TenantTrial, TrialEndsAt: &trialEnds, Phone: phone,
		}); err != nil {
			return err
		}
		ctx = helper.WithTenant(ctx, tenant.Id)
		if err := s.settings.Init(ctx, business, phone); err != nil {
			return err
		}
		user, err = s.users.Create(ctx, entity.User{
			Name: name, Username: email, PasswordHash: hash, Role: entity.RoleOwner, IsActive: true,
		})
		if repository.IsUniqueViolation(err) {
			return helper.NewConflict("Email sudah terdaftar")
		}
		if err != nil {
			return err
		}
		return seedStarterCatalog(ctx, s.pricing)
	})
	if err != nil {
		return response.LoginResponse{}, err
	}
	token, err := s.jwt.GenerateToken(user)
	if err != nil {
		return response.LoginResponse{}, err
	}
	_ = s.users.TouchLogin(ctx, user.Id)
	return response.LoginResponse{Token: token, User: mapper.User(user), Tenant: mapper.Tenant(tenant, time.Now())}, nil
}

// seedStarterCatalog: tarif & paket awal rental baru (tanpa stasiun dan
// tanpa menu F&B — pemilik mengisinya sendiri).
func seedStarterCatalog(ctx context.Context, pricing repository.PricingRepository) error {
	for _, p := range []struct {
		name, console string
		price         int64
	}{
		{"Reguler PS4", "PS4", 8000},
		{"Reguler PS5", "PS5", 12000},
	} {
		if _, err := pricing.CreateRatePlan(ctx, entity.RatePlan{
			Name: p.name, ConsoleType: p.console, PricePerHour: p.price, MinMinutes: 30, RoundingMinutes: 5, IsActive: true,
		}); err != nil {
			return err
		}
	}
	for _, p := range []struct {
		name, console string
		minutes       int
		price         int64
	}{
		{"1 Jam", "PS4", 60, 8000}, {"2 Jam", "PS4", 120, 15000}, {"3 Jam", "PS4", 180, 21000},
		{"1 Jam", "PS5", 60, 12000}, {"2 Jam", "PS5", 120, 23000}, {"3 Jam", "PS5", 180, 32000},
	} {
		if _, err := pricing.CreatePackage(ctx, entity.Package{
			Name: p.name, ConsoleType: p.console, DurationMinutes: p.minutes, Price: p.price, IsActive: true,
		}); err != nil {
			return err
		}
	}
	return nil
}

// Login menerima username atau email (email = username pemilik), tanpa
// membedakan huruf besar/kecil.
func (s *authService) Login(ctx context.Context, in request.LoginRequest, ip string) (response.LoginResponse, error) {
	if wait, blocked := s.limiter.Blocked(ip, in.Username); blocked {
		return response.LoginResponse{}, tooManyAttempts("Terlalu banyak percobaan salah. Coba lagi dalam %d menit.", wait)
	}
	user, err := s.users.FindByUsername(ctx, strings.TrimSpace(in.Username))
	if err != nil || !helper.CheckPassword(user.PasswordHash, in.Password) {
		s.limiter.Fail(ip, in.Username)
		return response.LoginResponse{}, helper.NewUnauthorized("Username atau password salah")
	}
	s.limiter.Reset(ip, in.Username)
	if !user.IsActive {
		return response.LoginResponse{}, helper.NewForbidden("Akun ini dinonaktifkan pemilik")
	}
	tenant, err := s.tenants.FindById(ctx, user.TenantId)
	if err != nil {
		return response.LoginResponse{}, err
	}
	// Masa uji coba habis tetap boleh login (aplikasi menampilkan statusnya);
	// yang diblokir adalah request lain bila TRIAL_ENFORCE=true.
	if tenant.Status == entity.TenantSuspended {
		return response.LoginResponse{}, ErrTenantSuspended
	}
	token, err := s.jwt.GenerateToken(user)
	if err != nil {
		return response.LoginResponse{}, err
	}
	_ = s.users.TouchLogin(ctx, user.Id)
	return response.LoginResponse{
		Token: token, User: mapper.User(user), Tenant: mapper.Tenant(tenant, time.Now()),
		// Password sementara dari Admin Sissi (reset / akun admin baru) atau
		// password bawaan/lemah: wajib diganti.
		MustChangePassword: user.MustChangePassword || weakPasswords[strings.ToLower(in.Password)] || len(in.Password) < 6,
	}, nil
}

func (s *authService) Me(ctx context.Context, id uuid.UUID) (response.MeResponse, error) {
	user, err := s.users.FindById(ctx, id)
	if err != nil {
		return response.MeResponse{}, helper.NewUnauthorized("Sesi login tidak valid")
	}
	tenant, err := s.tenants.FindById(ctx, user.TenantId)
	if err != nil {
		return response.MeResponse{}, err
	}
	return response.MeResponse{UserResponse: mapper.User(user), Tenant: mapper.Tenant(tenant, time.Now())}, nil
}

func (s *authService) ChangePassword(ctx context.Context, id uuid.UUID, in request.ChangePasswordRequest) error {
	user, err := s.users.FindById(ctx, id)
	if err != nil {
		return helper.NewNotFound("Pengguna tidak ditemukan")
	}
	if !helper.CheckPassword(user.PasswordHash, in.OldPassword) {
		return helper.NewBadRequest("Password lama salah")
	}
	if weakPasswords[strings.ToLower(in.NewPassword)] {
		return helper.NewBadRequest("Password terlalu mudah ditebak. Pakai kombinasi lain.")
	}
	if in.NewPassword == in.OldPassword {
		return helper.NewBadRequest("Password baru harus berbeda dari password lama")
	}
	hash, err := helper.HashPassword(in.NewPassword)
	if err != nil {
		return err
	}
	// Password sementara (must_change_password) selesai diganti.
	_, err = s.users.SetPassword(ctx, user.Id, hash, false)
	return err
}

func (s *authService) ListUsers(ctx context.Context) ([]response.UserResponse, error) {
	users, err := s.users.FindAll(ctx)
	if err != nil {
		return nil, err
	}
	out := make([]response.UserResponse, 0, len(users))
	for _, u := range users {
		out = append(out, mapper.User(u))
	}
	return out, nil
}

func (s *authService) CreateUser(ctx context.Context, in request.UserRequest) (response.UserResponse, error) {
	if len(in.Password) < 6 {
		return response.UserResponse{}, helper.NewBadRequest("Password minimal 6 karakter")
	}
	username := strings.TrimSpace(in.Username)
	if username == "" {
		return response.UserResponse{}, helper.NewBadRequest("Username wajib diisi")
	}
	// Username unik di SEMUA rental karena dipakai untuk login.
	if _, err := s.users.FindByUsername(ctx, username); err == nil {
		return response.UserResponse{}, helper.NewConflict(usernameTaken)
	}
	hash, err := helper.HashPassword(in.Password)
	if err != nil {
		return response.UserResponse{}, err
	}
	// Akun baru selalu milik rental pemilik yang membuatnya (tenant di ctx).
	user, err := s.users.Create(ctx, entity.User{
		Name: strings.TrimSpace(in.Name), Username: username, PasswordHash: hash,
		Role: in.Role, IsActive: in.IsActive == nil || *in.IsActive, StationScope: entity.NormalizeScope(in.StationScope),
	})
	if repository.IsUniqueViolation(err) {
		return response.UserResponse{}, helper.NewConflict(usernameTaken)
	}
	if err != nil {
		return response.UserResponse{}, err
	}
	return mapper.User(user), nil
}

func (s *authService) UpdateUser(ctx context.Context, id uuid.UUID, in request.UserRequest) (response.UserResponse, error) {
	user, err := s.users.FindById(ctx, id)
	if err != nil {
		return response.UserResponse{}, helper.NewNotFound("Pengguna tidak ditemukan")
	}
	user.Name = strings.TrimSpace(in.Name)
	username := strings.TrimSpace(in.Username)
	if !strings.EqualFold(username, user.Username) {
		if _, err := s.users.FindByUsername(ctx, username); err == nil {
			return response.UserResponse{}, helper.NewConflict(usernameTaken)
		}
	}
	user.Username = username
	user.Role = in.Role
	if in.StationScope != "" {
		user.StationScope = entity.NormalizeScope(in.StationScope)
	}
	if in.IsActive != nil {
		user.IsActive = *in.IsActive
	}
	if in.Password != "" {
		if len(in.Password) < 6 {
			return response.UserResponse{}, helper.NewBadRequest("Password minimal 6 karakter")
		}
		if user.PasswordHash, err = helper.HashPassword(in.Password); err != nil {
			return response.UserResponse{}, err
		}
	}
	user, err = s.users.Update(ctx, user)
	if repository.IsUniqueViolation(err) {
		return response.UserResponse{}, helper.NewConflict(usernameTaken)
	}
	if err != nil {
		return response.UserResponse{}, err
	}
	return mapper.User(user), nil
}

func (s *authService) DeleteUser(ctx context.Context, actor helper.Actor, id uuid.UUID) error {
	if actor.Id == id {
		return helper.NewBadRequest("Tidak bisa menghapus akun sendiri")
	}
	return notFoundAs(s.users.Delete(ctx, id), "Pengguna tidak ditemukan")
}
