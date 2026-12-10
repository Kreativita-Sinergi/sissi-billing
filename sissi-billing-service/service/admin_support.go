package service

import (
	"context"
	"log"
	"strings"
	"unicode/utf8"

	"sissi-billing/data/request"
	"sissi-billing/data/response"
	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/helper/mapper"
	"sissi-billing/repository"

	"github.com/google/uuid"
)

// Bantuan pemilik rental: reset password, aktif/nonaktifkan akun, dan
// catatan internal tim Sissi per rental.

// TempPasswordLength: panjang password sementara hasil reset akun rental.
const TempPasswordLength = 10

const maxNoteLength = 2000

var errUserNotFound = helper.NewNotFound("Pengguna tidak ditemukan")

func (s *adminService) ResetUserPassword(ctx context.Context, actor helper.Actor, tenantID, userID uuid.UUID) (response.TempPasswordResponse, error) {
	t, err := s.findRental(ctx, tenantID)
	if err != nil {
		return response.TempPasswordResponse{}, err
	}
	password := helper.RandomPassword(TempPasswordLength)
	hash, err := helper.HashPassword(password)
	if err != nil {
		return response.TempPasswordResponse{}, err
	}
	var user entity.User
	err = s.tx.Do(ctx, func(ctx context.Context) error {
		user, err = s.admin.AdminSetUserPassword(ctx, tenantID, userID, hash, true)
		if repository.IsNoRows(err) {
			return errUserNotFound
		}
		if err != nil {
			return err
		}
		// Password tidak pernah ikut dicatat.
		return s.audit(ctx, actor, AuditUserResetPassword, &tenantID, user.Username, map[string]any{
			"user_id": user.Id, "username": user.Username, "name": user.Name, "role": user.Role, "tenant": t.Name,
		})
	})
	if err != nil {
		return response.TempPasswordResponse{}, err
	}
	log.Printf("🛡️ Admin Sissi %s mereset password akun %s di rental %s", actor.Name, user.Username, tenantID)
	return response.TempPasswordResponse{User: mapper.User(user), Password: password}, nil
}

func (s *adminService) SetUserActive(ctx context.Context, actor helper.Actor, tenantID, userID uuid.UUID, active bool) (response.UserResponse, error) {
	t, err := s.findRental(ctx, tenantID)
	if err != nil {
		return response.UserResponse{}, err
	}
	var user entity.User
	err = s.tx.Do(ctx, func(ctx context.Context) error {
		cur, err := s.admin.AdminFindTenantUser(ctx, tenantID, userID)
		if repository.IsNoRows(err) {
			return errUserNotFound
		}
		if err != nil {
			return err
		}
		if user, err = s.admin.AdminSetUserActive(ctx, tenantID, userID, active); err != nil {
			return notFoundAs(err, errUserNotFound.Message)
		}
		if cur.IsActive == active {
			return nil
		}
		action := AuditUserDeactivate
		if active {
			action = AuditUserActivate
		}
		return s.audit(ctx, actor, action, &tenantID, user.Username, map[string]any{
			"user_id": user.Id, "username": user.Username, "name": user.Name, "role": user.Role, "tenant": t.Name,
		})
	})
	if err != nil {
		return response.UserResponse{}, err
	}
	return mapper.User(user), nil
}

func (s *adminService) ListNotes(ctx context.Context, tenantID uuid.UUID) ([]response.TenantNoteResponse, error) {
	if _, err := s.findRental(ctx, tenantID); err != nil {
		return nil, err
	}
	notes, err := s.admin.AdminListNotes(ctx, tenantID)
	if err != nil {
		return nil, err
	}
	out := make([]response.TenantNoteResponse, 0, len(notes))
	for _, n := range notes {
		out = append(out, mapper.TenantNote(n))
	}
	return out, nil
}

func (s *adminService) AddNote(ctx context.Context, actor helper.Actor, tenantID uuid.UUID, in request.AdminNoteRequest) (response.TenantNoteResponse, error) {
	body := strings.TrimSpace(in.Body)
	if body == "" || utf8.RuneCountInString(body) > maxNoteLength {
		return response.TenantNoteResponse{}, helper.NewBadRequest("Catatan wajib diisi (maksimal 2000 karakter)")
	}
	t, err := s.findRental(ctx, tenantID)
	if err != nil {
		return response.TenantNoteResponse{}, err
	}
	var note entity.TenantNote
	err = s.tx.Do(ctx, func(ctx context.Context) error {
		actorID := actor.Id
		note, err = s.admin.AdminInsertNote(ctx, entity.TenantNote{TenantId: tenantID, Body: body, Author: actor.Name, AuthorId: &actorID})
		if repository.IsNoRows(err) {
			return errTenantNotFound
		}
		if err != nil {
			return err
		}
		return s.audit(ctx, actor, AuditNoteCreate, &tenantID, t.Name, map[string]any{"note_id": note.Id, "excerpt": excerpt(body)})
	})
	if err != nil {
		return response.TenantNoteResponse{}, err
	}
	return mapper.TenantNote(note), nil
}

func (s *adminService) DeleteNote(ctx context.Context, actor helper.Actor, tenantID, noteID uuid.UUID) error {
	t, err := s.findRental(ctx, tenantID)
	if err != nil {
		return err
	}
	return s.tx.Do(ctx, func(ctx context.Context) error {
		note, err := s.admin.AdminDeleteNote(ctx, tenantID, noteID)
		if repository.IsNoRows(err) {
			return helper.NewNotFound("Catatan tidak ditemukan")
		}
		if err != nil {
			return err
		}
		return s.audit(ctx, actor, AuditNoteDelete, &tenantID, t.Name, map[string]any{"note_id": note.Id, "excerpt": excerpt(note.Body)})
	})
}
