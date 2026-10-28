package controller

import (
	"net/http"

	"sissi-billing/helper"

	"github.com/google/uuid"

	"github.com/gin-gonic/gin"
)

// handleBody membaca body JSON ke T, memanggil fn, lalu menulis respons.
func handleBody[T any, R any](ctx *gin.Context, status int, message string, fn func(T) (R, error)) {
	var input T
	if err := ctx.ShouldBindJSON(&input); err != nil {
		helper.RespondBindError(ctx, err)
		return
	}
	res, err := fn(input)
	if err != nil {
		helper.RespondError(ctx, err, "body")
		return
	}
	ctx.JSON(status, helper.BuildResponse(true, message, res))
}

// handleIDBody sama dengan handleBody untuk rute ber-:id.
func handleIDBody[T any, R any](ctx *gin.Context, message string, fn func(uuid.UUID, T) (R, error)) {
	id, ok := helper.MustParamUUID(ctx, "id")
	if !ok {
		return
	}
	handleBody(ctx, http.StatusOK, message, func(in T) (R, error) { return fn(id, in) })
}

// handleID untuk aksi ber-:id tanpa body.
func handleID[R any](ctx *gin.Context, message string, fn func(uuid.UUID) (R, error)) {
	id, ok := helper.MustParamUUID(ctx, "id")
	if !ok {
		return
	}
	res, err := fn(id)
	if err != nil {
		helper.RespondError(ctx, err, "id")
		return
	}
	ctx.JSON(http.StatusOK, helper.BuildResponse(true, message, res))
}

func handleDelete(ctx *gin.Context, message string, fn func(uuid.UUID) error) {
	handleID(ctx, message, func(id uuid.UUID) (any, error) { return nil, fn(id) })
}

func handleList[R any](ctx *gin.Context, fn func() (R, error)) {
	res, err := fn()
	if err != nil {
		helper.RespondError(ctx, err, "")
		return
	}
	ctx.JSON(http.StatusOK, helper.BuildResponse(true, "!OK", res))
}
