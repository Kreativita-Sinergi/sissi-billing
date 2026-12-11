package helper

import (
	"net/http"
	"strconv"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
)

// RespondError menulis error service ke HTTP secara konsisten.
func RespondError(ctx *gin.Context, err error, field string) {
	if appErr, ok := AsAppError(err); ok {
		ctx.JSON(appErr.Status, BuildErrorResponse(appErr.Message, appErr.Code, field, appErr.Message, nil))
		return
	}
	ctx.JSON(http.StatusInternalServerError, BuildErrorResponse(
		"Terjadi kesalahan pada server", "INTERNAL_ERROR", field, err.Error(), nil))
}

func RespondBindError(ctx *gin.Context, err error) {
	ctx.JSON(http.StatusBadRequest, BuildErrorResponse("Data yang dikirim tidak valid", "BAD_REQUEST", "body", err.Error(), nil))
}

// MustParamUUID membaca :name sebagai UUID; menulis 400 dan mengembalikan
// false bila tidak valid.
func MustParamUUID(ctx *gin.Context, name string) (uuid.UUID, bool) {
	id, err := uuid.Parse(ctx.Param(name))
	if err != nil {
		ctx.JSON(http.StatusBadRequest, BuildErrorResponse("ID tidak valid", "INVALID_PARAMETER", name, err.Error(), nil))
		return uuid.Nil, false
	}
	return id, true
}

// Actor adalah pengguna yang sedang login, diisi middleware JWT.
type Actor struct {
	Id   uuid.UUID
	Name string
	Role string
	// Scope: stasiun yang boleh diatur (all · console · pc).
	Scope string
}

// CanManage: aktor boleh mengatur stasiun jenis [kind] ("console" / "pc").
func (a Actor) CanManage(kind string) bool {
	if a.Role == "owner" || a.Scope == "" || a.Scope == "all" {
		return true
	}
	if kind == "" {
		kind = "console"
	}
	return a.Scope == kind
}

func GetActor(ctx *gin.Context) Actor {
	id, _ := uuid.Parse(ctx.GetString("user_id"))
	return Actor{Id: id, Name: ctx.GetString("user_name"), Role: ctx.GetString("role"), Scope: ctx.GetString("station_scope")}
}

func QueryInt(ctx *gin.Context, key string, fallback int) int {
	if v, err := strconv.Atoi(ctx.Query(key)); err == nil {
		return v
	}
	return fallback
}
