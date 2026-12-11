package service

import (
	"context"
	"fmt"
	"time"

	"sissi-billing/data/response"
	"sissi-billing/helper/mapper"
	"sissi-billing/realtime"
	"sissi-billing/repository"
)

type ReportService interface {
	// Monthly: rekap per bulan untuk satu tahun (bulan yang belum terjadi bernilai 0).
	Monthly(ctx context.Context, year int) (response.MonthlyRecapResponse, error)
	Dashboard(ctx context.Context) (response.DashboardResponse, error)
	Report(ctx context.Context, from, to string) (response.ReportResponse, error)
}

type reportService struct {
	reports  repository.ReportRepository
	sessions repository.SessionRepository
	devices  repository.DeviceRepository
	stations StationService
	hub      *realtime.Hub
}

func NewReportService(reports repository.ReportRepository, sessions repository.SessionRepository, devices repository.DeviceRepository,
	stations StationService, hub *realtime.Hub) ReportService {
	return &reportService{reports: reports, sessions: sessions, devices: devices, stations: stations, hub: hub}
}

func startOfDay(t time.Time) time.Time {
	return time.Date(t.Year(), t.Month(), t.Day(), 0, 0, 0, 0, t.Location())
}

func (s *reportService) Dashboard(ctx context.Context) (response.DashboardResponse, error) {
	now := time.Now()
	today := startOfDay(now)
	tomorrow := today.AddDate(0, 0, 1)
	out := response.DashboardResponse{ServerTime: now}

	t, err := s.reports.Totals(ctx, today, tomorrow)
	if err != nil {
		return out, err
	}
	out.RevenueToday, out.RentalToday, out.FnbToday = t.Revenue, t.Rental, t.Fnb
	out.TransactionsToday, out.SessionsToday, out.PlaySecondsToday = t.Transactions, t.Sessions, t.PlaySeconds
	if t.Transactions > 0 {
		out.AvgTicketToday = t.Revenue / t.Transactions
	}
	y, err := s.reports.Totals(ctx, today.AddDate(0, 0, -1), today)
	if err != nil {
		return out, err
	}
	out.RevenueYesterday = y.Revenue

	views, err := s.stations.ListViews(ctx)
	if err != nil {
		return out, err
	}
	for _, v := range views {
		if v.Status == StationMaintenance {
			continue
		}
		out.StationsTotal++
		switch v.Status {
		case "running", "paused":
			out.StationsBusy++
		case "ended":
			out.StationsEnded++
		}
	}
	devices, err := s.devices.FindAll(ctx)
	if err != nil {
		return out, err
	}
	for _, d := range devices {
		if d.StationId != nil {
			out.DevicesTotal++
			if s.hub.IsOnline(d.Id) {
				out.DevicesOnline++
			}
		}
	}
	if out.OpenCalls, err = s.devices.CountOpenCalls(ctx); err != nil {
		return out, err
	}
	if out.Last7Days, err = s.reports.Daily(ctx, today.AddDate(0, 0, -6), tomorrow); err != nil {
		return out, err
	}
	if out.HourlyToday, err = s.reports.Hourly(ctx, today, tomorrow); err != nil {
		return out, err
	}
	if out.TopProducts, err = s.reports.TopProducts(ctx, today, tomorrow, 5); err != nil {
		return out, err
	}
	if out.ConsoleUsage, err = s.reports.ByConsole(ctx, today, tomorrow); err != nil {
		return out, err
	}
	events, err := s.sessions.FindRecentEvents(ctx, 15)
	if err != nil {
		return out, err
	}
	out.RecentEvents = mapper.SessionEvents(events)
	return out, nil
}

func (s *reportService) Report(ctx context.Context, fromStr, toStr string) (response.ReportResponse, error) {
	from, to, err := ParseRange(fromStr, toStr)
	if err != nil {
		return response.ReportResponse{}, err
	}
	out := response.ReportResponse{From: from.Format("2006-01-02"), To: to.AddDate(0, 0, -1).Format("2006-01-02")}
	t, err := s.reports.Totals(ctx, from, to)
	if err != nil {
		return out, err
	}
	out.Revenue, out.Rental, out.Fnb, out.Discount = t.Revenue, t.Rental, t.Fnb, t.Discount
	out.Transactions, out.Sessions, out.PlaySeconds, out.Voided = t.Transactions, t.Sessions, t.PlaySeconds, t.Voided
	out.Topups, out.BalanceUsed = t.Topups, t.BalanceUsed
	if t.Transactions > 0 {
		out.AvgTicket = t.Revenue / t.Transactions
	}
	if t.Sessions > 0 {
		out.AvgSessionSecs = t.PlaySeconds / t.Sessions
	}
	if out.Daily, err = s.reports.Daily(ctx, from, to); err != nil {
		return out, err
	}
	if out.Hourly, err = s.reports.Hourly(ctx, from, to); err != nil {
		return out, err
	}
	if out.ByStation, err = s.reports.ByStation(ctx, from, to); err != nil {
		return out, err
	}
	if out.ByConsole, err = s.reports.ByConsole(ctx, from, to); err != nil {
		return out, err
	}
	if out.ByPaymentMethod, err = s.reports.ByPaymentMethod(ctx, from, to); err != nil {
		return out, err
	}
	if out.ByCashier, err = s.reports.ByCashier(ctx, from, to); err != nil {
		return out, err
	}
	out.TopProducts, err = s.reports.TopProducts(ctx, from, to, 10)
	return out, err
}

func (s *reportService) Monthly(ctx context.Context, year int) (response.MonthlyRecapResponse, error) {
	now := time.Now()
	if year < 2000 || year > now.Year()+1 {
		year = now.Year()
	}
	out := response.MonthlyRecapResponse{Year: year, Months: make([]response.MonthRecap, 0, 12)}
	for m := time.January; m <= time.December; m++ {
		from := time.Date(year, m, 1, 0, 0, 0, 0, time.Local)
		row := response.MonthRecap{Month: int(m), Label: from.Format("2006-01")}
		if from.Before(now) {
			t, err := s.reports.Totals(ctx, from, from.AddDate(0, 1, 0))
			if err != nil {
				return out, err
			}
			row.Revenue, row.Rental, row.Fnb, row.Discount = t.Revenue, t.Rental, t.Fnb, t.Discount
			row.Transactions, row.Sessions, row.PlaySeconds, row.Voided = t.Transactions, t.Sessions, t.PlaySeconds, t.Voided
			row.Topups, row.BalanceUsed = t.Topups, t.BalanceUsed
			// Uang yang benar-benar masuk: penjualan yang tidak dibayar pakai
			// saldo + uang isi ulang saldo.
			row.CashIn = t.Revenue - t.BalanceUsed + t.Topups
			if t.Transactions > 0 {
				row.AvgTicket = t.Revenue / t.Transactions
			}
		}
		out.Months = append(out.Months, row)
		out.Total.Revenue += row.Revenue
		out.Total.Rental += row.Rental
		out.Total.Fnb += row.Fnb
		out.Total.Discount += row.Discount
		out.Total.Transactions += row.Transactions
		out.Total.Sessions += row.Sessions
		out.Total.PlaySeconds += row.PlaySeconds
		out.Total.Voided += row.Voided
		out.Total.Topups += row.Topups
		out.Total.BalanceUsed += row.BalanceUsed
		out.Total.CashIn += row.CashIn
	}
	if out.Total.Transactions > 0 {
		out.Total.AvgTicket = out.Total.Revenue / out.Total.Transactions
	}
	out.Total.Label = fmt.Sprintf("%d", year)
	return out, nil
}
