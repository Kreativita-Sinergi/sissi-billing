package controller

import (
	"net/http"

	"sissi-billing/data/request"
	"sissi-billing/data/response"
	"sissi-billing/helper"
	"sissi-billing/service"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
)

type TransactionController interface {
	List(ctx *gin.Context)
	Detail(ctx *gin.Context)
	Sale(ctx *gin.Context)
	Void(ctx *gin.Context)
	Dashboard(ctx *gin.Context)
	Report(ctx *gin.Context)
	Monthly(ctx *gin.Context)
}

type transactionController struct {
	transactions service.TransactionService
	reports      service.ReportService
}

func NewTransactionController(transactions service.TransactionService, reports service.ReportService) TransactionController {
	return &transactionController{transactions: transactions, reports: reports}
}

func (c *transactionController) List(ctx *gin.Context) {
	f := request.TransactionFilter{
		From: ctx.Query("from"), To: ctx.Query("to"), Search: ctx.Query("search"), Method: ctx.Query("method"),
		Status: ctx.Query("status"), Page: helper.QueryInt(ctx, "page", 1), Limit: helper.QueryInt(ctx, "limit", 25),
	}
	items, total, summary, err := c.transactions.List(ctx.Request.Context(), f)
	if err != nil {
		helper.RespondError(ctx, err, "filter")
		return
	}
	res := helper.BuildResponsePagination("!OK", items, max(f.Page, 1), f.Limit, total)
	ctx.JSON(http.StatusOK, gin.H{
		"status": res.Status, "message": res.Message, "data": res.Data, "pagination": res.Pagination, "summary": summary,
	})
}

func (c *transactionController) Detail(ctx *gin.Context) {
	handleID(ctx, "!OK", func(id uuid.UUID) (response.TransactionResponse, error) {
		return c.transactions.Detail(ctx.Request.Context(), id)
	})
}

func (c *transactionController) Sale(ctx *gin.Context) {
	handleBody(ctx, http.StatusCreated, "Penjualan berhasil", func(in request.SaleRequest) (response.TransactionResponse, error) {
		return c.transactions.Sale(ctx.Request.Context(), helper.GetActor(ctx), in)
	})
}

func (c *transactionController) Void(ctx *gin.Context) {
	handleID(ctx, "Transaksi dibatalkan", func(id uuid.UUID) (response.TransactionResponse, error) {
		return c.transactions.Void(ctx.Request.Context(), helper.GetActor(ctx), id)
	})
}

func (c *transactionController) Dashboard(ctx *gin.Context) {
	handleList(ctx, func() (response.DashboardResponse, error) { return c.reports.Dashboard(ctx.Request.Context()) })
}

func (c *transactionController) Report(ctx *gin.Context) {
	handleList(ctx, func() (response.ReportResponse, error) {
		return c.reports.Report(ctx.Request.Context(), ctx.Query("from"), ctx.Query("to"))
	})
}

func (c *transactionController) Monthly(ctx *gin.Context) {
	handleList(ctx, func() (response.MonthlyRecapResponse, error) {
		return c.reports.Monthly(ctx.Request.Context(), helper.QueryInt(ctx, "year", 0))
	})
}
