package service

import (
	"errors"
	"log"
	"os"
	"time"

	"sissi-billing/entity"

	"github.com/golang-jwt/jwt/v5"
)

type JWTService interface {
	GenerateToken(user entity.User) (string, error)
	ValidateToken(token string) (*jwt.Token, error)
}

type jwtService struct {
	secret []byte
	ttl    time.Duration
}

func NewJWTService() JWTService {
	secret := os.Getenv("JWT_SECRET")
	if secret == "" {
		// Produksi wajib punya rahasia sendiri: token yang ditandatangani
		// rahasia bawaan bisa dipalsukan siapa pun yang membaca kode ini.
		if os.Getenv("GIN_MODE") == "release" {
			log.Fatal("❌ JWT_SECRET wajib diisi di mode release")
		}
		secret = "sissi-billing-dev-secret-ganti-di-produksi"
	}
	return &jwtService{secret: []byte(secret), ttl: 7 * 24 * time.Hour}
}

func (s *jwtService) GenerateToken(user entity.User) (string, error) {
	claims := jwt.MapClaims{
		"user_id":   user.Id.String(),
		"tenant_id": user.TenantId.String(),
		"name":      user.Name,
		"role":      user.Role,
		"exp":       time.Now().Add(s.ttl).Unix(),
		"iat":       time.Now().Unix(),
	}
	return jwt.NewWithClaims(jwt.SigningMethodHS256, claims).SignedString(s.secret)
}

func (s *jwtService) ValidateToken(token string) (*jwt.Token, error) {
	return jwt.Parse(token, func(t *jwt.Token) (any, error) {
		if _, ok := t.Method.(*jwt.SigningMethodHMAC); !ok {
			return nil, errors.New("metode tanda tangan tidak dikenal")
		}
		return s.secret, nil
	})
}
