package service

import (
	"context"
	"fmt"
	"net/http"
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
	Login(ctx context.Context, in request.LoginRequest, ip string) (response.LoginResponse, error)
	Me(ctx context.Context, id uuid.UUID) (response.UserResponse, error)
	ChangePassword(ctx context.Context, id uuid.UUID, in request.ChangePasswordRequest) error

	ListUsers(ctx context.Context) ([]response.UserResponse, error)
	CreateUser(ctx context.Context, in request.UserRequest) (response.UserResponse, error)
	UpdateUser(ctx context.Context, id uuid.UUID, in request.UserRequest) (response.UserResponse, error)
	DeleteUser(ctx context.Context, actor helper.Actor, id uuid.UUID) error
}

type authService struct {
	users   repository.UserRepository
	jwt     JWTService
	limiter *helper.LoginLimiter
}

func NewAuthService(users repository.UserRepository, jwt JWTService) AuthService {
	return &authService{users: users, jwt: jwt, limiter: helper.NewLoginLimiter(5, 5*time.Minute)}
}

// weakPasswords: password bawaan seeder dan yang paling sering ditebak.
var weakPasswords = map[string]bool{
	"admin123": true, "kasir123": true, "123456": true, "1234567": true, "12345678": true,
	"password": true, "admin": true, "kasir": true, "qwerty": true,
}

func (s *authService) Login(ctx context.Context, in request.LoginRequest, ip string) (response.LoginResponse, error) {
	if wait, blocked := s.limiter.Blocked(ip, in.Username); blocked {
		return response.LoginResponse{}, &helper.AppError{
			Status: http.StatusTooManyRequests, Code: "TOO_MANY_ATTEMPTS",
			Message: fmt.Sprintf("Terlalu banyak percobaan salah. Coba lagi dalam %d menit.", int(wait.Minutes())+1),
		}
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
	token, err := s.jwt.GenerateToken(user)
	if err != nil {
		return response.LoginResponse{}, err
	}
	_ = s.users.TouchLogin(ctx, user.Id)
	return response.LoginResponse{
		Token: token, User: mapper.User(user),
		MustChangePassword: weakPasswords[strings.ToLower(in.Password)] || len(in.Password) < 6,
	}, nil
}

func (s *authService) Me(ctx context.Context, id uuid.UUID) (response.UserResponse, error) {
	user, err := s.users.FindById(ctx, id)
	if err != nil {
		return response.UserResponse{}, helper.NewUnauthorized("Sesi login tidak valid")
	}
	return mapper.User(user), nil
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
	hash, err := helper.HashPassword(in.NewPassword)
	if err != nil {
		return err
	}
	user.PasswordHash = hash
	_, err = s.users.Update(ctx, user)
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
	hash, err := helper.HashPassword(in.Password)
	if err != nil {
		return response.UserResponse{}, err
	}
	user, err := s.users.Create(ctx, entity.User{
		Name: strings.TrimSpace(in.Name), Username: strings.TrimSpace(in.Username), PasswordHash: hash,
		Role: in.Role, IsActive: in.IsActive == nil || *in.IsActive,
	})
	if repository.IsUniqueViolation(err) {
		return response.UserResponse{}, helper.NewConflict("Username sudah dipakai")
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
	user.Username = strings.TrimSpace(in.Username)
	user.Role = in.Role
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
		return response.UserResponse{}, helper.NewConflict("Username sudah dipakai")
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
	return s.users.Delete(ctx, id)
}
