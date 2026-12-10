package controller

import (
	"net/http"

	"sissi-billing/data/request"
	"sissi-billing/data/response"
	"sissi-billing/service"

	"github.com/gin-gonic/gin"
)

type BranchController interface {
	Summary(ctx *gin.Context)
	Link(ctx *gin.Context)
}

type branchController struct{ service service.BranchService }

func NewBranchController(s service.BranchService) BranchController {
	return &branchController{service: s}
}

func (c *branchController) Summary(ctx *gin.Context) {
	handleList(ctx, func() (response.BranchesSummaryResponse, error) {
		return c.service.Summary(ctx.Request.Context())
	})
}

func (c *branchController) Link(ctx *gin.Context) {
	handleBody(ctx, http.StatusOK, "Cabang berhasil ditautkan", func(in request.LinkBranchRequest) (response.BranchesSummaryResponse, error) {
		return c.service.LinkBranch(ctx.Request.Context(), in)
	})
}
