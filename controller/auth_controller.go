package controller

import (
	"net/http"

	"sissi-billing/data/request"
	"sissi-billing/helper"
	"sissi-billing/service"

	"github.com/gin-gonic/gin"
)

type AuthController interface {
	Register(ctx *gin.Context)
	Login(ctx *gin.Context)
	Me(ctx *gin.Context)
	ChangePassword(ctx *gin.Context)
	ListUsers(ctx *gin.Context)
	CreateUser(ctx *gin.Context)
	UpdateUser(ctx *gin.Context)
	DeleteUser(ctx *gin.Context)
}

type authController struct{ service service.AuthService }

func NewAuthController(s service.AuthService) AuthController { return &authController{service: s} }

func (c *authController) Register(ctx *gin.Context) {
	var input request.RegisterRequest
	if err := ctx.ShouldBindJSON(&input); err != nil {
		helper.RespondBindError(ctx, err)
		return
	}
	res, err := c.service.Register(ctx.Request.Context(), input, ctx.ClientIP())
	if err != nil {
		helper.RespondError(ctx, err, "body")
		return
	}
	ctx.JSON(http.StatusCreated, helper.BuildResponse(true, "Selamat datang di Sissi Billing, "+res.User.Name, res))
}

func (c *authController) Login(ctx *gin.Context) {
	var input request.LoginRequest
	if err := ctx.ShouldBindJSON(&input); err != nil {
		helper.RespondBindError(ctx, err)
		return
	}
	res, err := c.service.Login(ctx.Request.Context(), input, ctx.ClientIP())
	if err != nil {
		helper.RespondError(ctx, err, "username")
		return
	}
	ctx.JSON(http.StatusOK, helper.BuildResponse(true, "Selamat datang, "+res.User.Name, res))
}

func (c *authController) Me(ctx *gin.Context) {
	res, err := c.service.Me(ctx.Request.Context(), helper.GetActor(ctx).Id)
	if err != nil {
		helper.RespondError(ctx, err, "user")
		return
	}
	ctx.JSON(http.StatusOK, helper.BuildResponse(true, "!OK", res))
}

func (c *authController) ChangePassword(ctx *gin.Context) {
	var input request.ChangePasswordRequest
	if err := ctx.ShouldBindJSON(&input); err != nil {
		helper.RespondBindError(ctx, err)
		return
	}
	if err := c.service.ChangePassword(ctx.Request.Context(), helper.GetActor(ctx).Id, input); err != nil {
		helper.RespondError(ctx, err, "password")
		return
	}
	ctx.JSON(http.StatusOK, helper.BuildResponse(true, "Password berhasil diganti", nil))
}

func (c *authController) ListUsers(ctx *gin.Context) {
	res, err := c.service.ListUsers(ctx.Request.Context())
	if err != nil {
		helper.RespondError(ctx, err, "user")
		return
	}
	ctx.JSON(http.StatusOK, helper.BuildResponse(true, "!OK", res))
}

func (c *authController) CreateUser(ctx *gin.Context) {
	var input request.UserRequest
	if err := ctx.ShouldBindJSON(&input); err != nil {
		helper.RespondBindError(ctx, err)
		return
	}
	res, err := c.service.CreateUser(ctx.Request.Context(), input)
	if err != nil {
		helper.RespondError(ctx, err, "user")
		return
	}
	ctx.JSON(http.StatusCreated, helper.BuildResponse(true, "Pengguna ditambahkan", res))
}

func (c *authController) UpdateUser(ctx *gin.Context) {
	id, ok := helper.MustParamUUID(ctx, "id")
	if !ok {
		return
	}
	var input request.UserRequest
	if err := ctx.ShouldBindJSON(&input); err != nil {
		helper.RespondBindError(ctx, err)
		return
	}
	res, err := c.service.UpdateUser(ctx.Request.Context(), id, input)
	if err != nil {
		helper.RespondError(ctx, err, "user")
		return
	}
	ctx.JSON(http.StatusOK, helper.BuildResponse(true, "Pengguna diperbarui", res))
}

func (c *authController) DeleteUser(ctx *gin.Context) {
	id, ok := helper.MustParamUUID(ctx, "id")
	if !ok {
		return
	}
	if err := c.service.DeleteUser(ctx.Request.Context(), helper.GetActor(ctx), id); err != nil {
		helper.RespondError(ctx, err, "user")
		return
	}
	ctx.JSON(http.StatusOK, helper.BuildResponse(true, "Pengguna dihapus", nil))
}
