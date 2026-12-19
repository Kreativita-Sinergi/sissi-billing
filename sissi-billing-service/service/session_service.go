package service

import (
	"context"
	"fmt"
	"log"
	"math"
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

// Jenis kejadian di linimasa sesi.
const (
	EventStart    = "start"
	EventExtend   = "extend"
	EventPause    = "pause"
	EventResume   = "resume"
	EventStop     = "stop"
	EventTimeUp   = "timeup"
	EventMove     = "move"
	EventOrder    = "order"
	EventUnorder  = "order_removed"
	EventPaid     = "paid"
	EventCancel   = "cancel"
	EventWarning  = "warning"
	EventCustomer = "customer"
)

type SessionService interface {
	Start(ctx context.Context, actor helper.Actor, stationID uuid.UUID, in request.StartSessionRequest) (response.StationResponse, error)
	Extend(ctx context.Context, actor helper.Actor, id uuid.UUID, in request.ExtendSessionRequest) (response.StationResponse, error)
	Pause(ctx context.Context, actor helper.Actor, id uuid.UUID) (response.StationResponse, error)
	Resume(ctx context.Context, actor helper.Actor, id uuid.UUID) (response.StationResponse, error)
	Stop(ctx context.Context, actor helper.Actor, id uuid.UUID) (response.StationResponse, error)
	Move(ctx context.Context, actor helper.Actor, id uuid.UUID, in request.MoveSessionRequest) (response.StationResponse, error)
	Cancel(ctx context.Context, actor helper.Actor, id uuid.UUID) (response.StationResponse, error)
	AddOrder(ctx context.Context, actor helper.Actor, id uuid.UUID, in request.SessionOrderRequest) (response.SessionResponse, error)
	RemoveOrder(ctx context.Context, actor helper.Actor, id, orderID uuid.UUID) (response.SessionResponse, error)
	Detail(ctx context.Context, id uuid.UUID) (response.SessionResponse, error)
	Checkout(ctx context.Context, actor helper.Actor, id uuid.UUID, in request.CheckoutRequest) (response.TransactionResponse, error)
	// Pay melunasi tagihan yang belum dibayar tanpa menghentikan sesi.
	Pay(ctx context.Context, actor helper.Actor, id uuid.UUID, in request.CheckoutRequest) (response.StationResponse, error)
	History(ctx context.Context, from, to time.Time) ([]response.SessionResponse, error)
	// ApproveCall menjalankan isi panggilan TV (tambah pesanan / tambah
	// waktu) ke sesi aktif stasiunnya, lalu menandai panggilan selesai.
	ApproveCall(ctx context.Context, actor helper.Actor, callID uuid.UUID) (response.DeviceCallResponse, error)

	// ProcessTimers dijalankan scheduler: mengirim peringatan dan
	// menghentikan sesi paket yang waktunya habis, untuk SEMUA tenant
	// (masing-masing dengan pengaturannya sendiri). Tenant di ctx diabaikan.
	ProcessTimers(ctx context.Context)
}

type sessionService struct {
	tx           repository.TxManager
	sessions     repository.SessionRepository
	stations     repository.StationRepository
	pricing      repository.PricingRepository
	products     repository.ProductRepository
	transactions repository.TransactionRepository
	settings     repository.SettingRepository
	devices      repository.DeviceRepository
	members      repository.MemberRepository
	db           numberSource
	views        StationService
	realtime     RealtimeService
	iot          IoTService
}

// numberSource memisahkan penomoran harian dari repository lain supaya mudah
// diganti saat pengujian.
type numberSource interface {
	Next(ctx context.Context, prefix string, now time.Time) (string, error)
}

func NewSessionService(tx repository.TxManager, sessions repository.SessionRepository, stations repository.StationRepository,
	pricing repository.PricingRepository, products repository.ProductRepository, transactions repository.TransactionRepository,
	settings repository.SettingRepository, devices repository.DeviceRepository, members repository.MemberRepository,
	numbers numberSource, views StationService, realtime RealtimeService, iot IoTService) SessionService {
	return &sessionService{tx: tx, sessions: sessions, stations: stations, pricing: pricing, products: products,
		transactions: transactions, settings: settings, devices: devices, members: members, db: numbers, views: views, realtime: realtime, iot: iot}
}

func formatMinutes(m int) string {
	h, mm := m/60, m%60
	switch {
	case h > 0 && mm > 0:
		return fmt.Sprintf("%d jam %d menit", h, mm)
	case h > 0:
		return fmt.Sprintf("%d jam", h)
	default:
		return fmt.Sprintf("%d menit", mm)
	}
}

func rupiah(v int64) string {
	s := fmt.Sprintf("%d", v)
	var b strings.Builder
	for i, r := range s {
		if i > 0 && (len(s)-i)%3 == 0 {
			b.WriteByte('.')
		}
		b.WriteRune(r)
	}
	return "Rp" + b.String()
}

func (s *sessionService) event(ctx context.Context, sess entity.Session, typ, message, user string) error {
	return s.sessions.AddEvent(ctx, entity.SessionEvent{
		SessionId: sess.Id, StationId: sess.StationId, Type: typ, Message: message, UserName: user,
	})
}

// lockActive mengunci sesi di dalam transaksi dan memastikan masih aktif.
func (s *sessionService) lockActive(ctx context.Context, id uuid.UUID) (entity.Session, error) {
	sess, err := s.sessions.FindForUpdate(ctx, id)
	if repository.IsNoRows(err) {
		return sess, helper.NewNotFound("Sesi tidak ditemukan")
	}
	if err != nil {
		return sess, err
	}
	if !sess.IsActive() {
		return sess, helper.NewConflict("Sesi ini sudah selesai")
	}
	return sess, nil
}

// lockActiveFor: lockActive + akun boleh mengatur stasiun sesi ini.
func (s *sessionService) lockActiveFor(ctx context.Context, actor helper.Actor, id uuid.UUID) (entity.Session, error) {
	sess, err := s.lockActive(ctx, id)
	if err != nil {
		return sess, err
	}
	if _, err := s.guardStation(ctx, actor, sess.StationId); err != nil {
		return sess, err
	}
	return sess, nil
}

// guardStation menolak kasir yang hanya boleh mengatur jenis stasiun lain
// (mis. kasir PS membuka PC warnet).
func (s *sessionService) guardStation(ctx context.Context, actor helper.Actor, stationID uuid.UUID) (entity.Station, error) {
	station, err := s.stations.FindById(ctx, stationID)
	if err != nil {
		return station, helper.NewNotFound("Stasiun tidak ditemukan")
	}
	if !actor.CanManage(station.Kind) {
		return station, helper.NewForbidden(ScopeDeniedMessage(actor.Scope))
	}
	return station, nil
}

// ScopeDeniedMessage: pesan untuk kasir yang membuka stasiun di luar aksesnya.
func ScopeDeniedMessage(scope string) string {
	if scope == entity.ScopePC {
		return "Akun ini hanya boleh mengatur PC warnet"
	}
	return "Akun ini hanya boleh mengatur stasiun PlayStation"
}

// takeMemberTime mengambil [want] menit (0 = semua) dari saldo waktu member
// dan mencatat mutasinya. Panggil di dalam transaksi.
func (s *sessionService) takeMemberTime(ctx context.Context, memberID uuid.UUID, want int, sessionID *uuid.UUID, user string) (int, error) {
	m, err := s.members.FindForUpdate(ctx, memberID)
	if err != nil || !m.IsActive {
		return 0, helper.NewBadRequest("Member tidak ditemukan atau nonaktif")
	}
	if m.TimeMinutes <= 0 {
		return 0, helper.NewConflict("Saldo waktu " + m.Name + " kosong. Beli paket waktu dulu di menu Member.")
	}
	take := want
	if take <= 0 {
		take = m.TimeMinutes
	}
	if take > m.TimeMinutes {
		return 0, helper.NewConflict("Saldo waktu " + m.Name + " tinggal " + formatMinutes(m.TimeMinutes))
	}
	_, err = s.members.ApplyTime(ctx, m.Id, entity.MemberTimeLedger{
		Kind: entity.TimeUse, DeltaMinutes: -take, BalanceAfter: m.TimeMinutes - take, SessionId: sessionID,
		Note: "Main " + formatMinutes(take), UserName: user,
	})
	return take, err
}

// returnMemberTime mengembalikan menit saldo waktu member yang belum
// terpakai (all = semuanya, mis. sesi dibatalkan). Menit yang kembali juga
// dikurangi dari jatah sesi supaya tidak bisa dimainkan dua kali.
func (s *sessionService) returnMemberTime(ctx context.Context, sess *entity.Session, now time.Time, all bool, user string) (int, error) {
	if sess.MemberId == nil || sess.MemberMinutes <= 0 {
		return 0, nil
	}
	back := sess.MemberMinutes
	if !all {
		left := sess.RemainingSeconds(now)
		if left == nil {
			return 0, nil
		}
		if mins := int(*left / 60); mins < back {
			back = mins
		}
	}
	if back <= 0 {
		return 0, nil
	}
	m, err := s.members.FindForUpdate(ctx, *sess.MemberId)
	if err != nil {
		return 0, err
	}
	sid := sess.Id
	if _, err := s.members.ApplyTime(ctx, m.Id, entity.MemberTimeLedger{
		Kind: entity.TimeReturn, DeltaMinutes: back, BalanceAfter: m.TimeMinutes + back, SessionId: &sid,
		Note: "Sisa waktu " + sess.Number, UserName: user,
	}); err != nil {
		return 0, err
	}
	sess.MemberMinutes -= back
	sess.MemberMinutesReturned += back
	sess.BookedMinutes -= back
	if sess.BookedMinutes < 0 {
		sess.BookedMinutes = 0
	}
	return back, nil
}

func endsAtFrom(sess entity.Session, now time.Time) *time.Time {
	remaining := sess.RemainingSeconds(now)
	if remaining == nil {
		return nil
	}
	t := now.Add(time.Duration(*remaining) * time.Second)
	return &t
}

// finalize menghentikan argo pada [at]: tagihan sewa dibekukan (argo dihitung
// menit demi menit sesuai aturan tarif), jeda yang sedang berjalan ditutup.
func (s *sessionService) finalize(ctx context.Context, sess *entity.Session, at time.Time) error {
	pb, err := loadPriceBook(ctx, s.pricing, s.sessions, []uuid.UUID{sess.Id})
	if err != nil {
		return err
	}
	sess.EndedAt = &at
	if sess.BillingMode == entity.BillingPackage {
		sess.RentalAmount = sess.BookedAmount
	} else {
		sess.RentalAmount = pb.openAmount(*sess, at)
	}
	if sess.PausedAt != nil {
		sess.PausedSeconds += int64(at.Sub(*sess.PausedAt).Seconds())
		sess.PausedAt = nil
		if err := s.sessions.ResumePause(ctx, sess.Id, at); err != nil {
			return err
		}
	}
	sess.Status = entity.SessionEnded
	return nil
}

// rulesFor memuat aturan tarif aktif sebuah rate plan.
func (s *sessionService) rulesFor(ctx context.Context, planID *uuid.UUID) ([]helper.RateRule, error) {
	pb, err := loadPriceBook(ctx, s.pricing, s.sessions, nil)
	if err != nil {
		return nil, err
	}
	return pb.rulesFor(planID), nil
}

func (s *sessionService) afterChange(ctx context.Context, stationIDs ...uuid.UUID) (response.StationResponse, error) {
	for _, id := range stationIDs {
		s.realtime.StationChanged(ctx, id)
	}
	return s.views.View(ctx, stationIDs[0])
}

// applyComboItems menambahkan item F&B bawaan Paket Kombo ke session_orders
// dengan harga Rp0 (sudah termasuk paket) dan mengurangi stok secara atomik.
func (s *sessionService) applyComboItems(ctx context.Context, sessionID uuid.UUID, items []entity.PackageItem) ([]string, error) {
	if len(items) == 0 {
		return nil, nil
	}
	labels := make([]string, 0, len(items))
	for _, it := range items {
		prod, err := s.products.FindForUpdate(ctx, it.ProductId)
		if err != nil || !prod.IsActive {
			return nil, helper.NewBadRequest("Produk kombo tidak ditemukan atau nonaktif")
		}
		if prod.Stock != nil && *prod.Stock < it.Qty {
			return nil, helper.NewConflict(fmt.Sprintf("Stok %s (Paket Kombo) tinggal %d", prod.Name, *prod.Stock))
		}
		if _, err := s.sessions.AddOrder(ctx, entity.SessionOrder{
			SessionId:   sessionID,
			ProductId:   prod.Id,
			ProductName: prod.Name,
			Price:       0,
			Qty:         it.Qty,
			Note:        "Termasuk Paket Kombo",
			IsCombo:     true,
		}); err != nil {
			return nil, err
		}
		if err := s.products.AdjustStock(ctx, prod.Id, -it.Qty); err != nil {
			return nil, err
		}
		labels = append(labels, fmt.Sprintf("%dx %s", it.Qty, prod.Name))
	}
	return labels, nil
}

func (s *sessionService) Start(ctx context.Context, actor helper.Actor, stationID uuid.UUID, in request.StartSessionRequest) (response.StationResponse, error) {
	var trx entity.Transaction
	var items []entity.TransactionItem
	var payer *balancePayer
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		station, err := s.stations.FindById(ctx, stationID)
		if err != nil {
			return helper.NewNotFound("Stasiun tidak ditemukan")
		}
		if !station.IsActive {
			return helper.NewConflict("Stasiun sedang dalam perawatan")
		}
		if !actor.CanManage(station.Kind) {
			return helper.NewForbidden(ScopeDeniedMessage(actor.Scope))
		}
		if setting, err := s.settings.Get(ctx); err == nil {
			if station.Kind == entity.StationKindPC && !setting.EnablePc {
				return helper.NewConflict("Billing PC warnet sedang dimatikan di Pengaturan")
			}
			if station.Kind != entity.StationKindPC && !setting.EnableConsole {
				return helper.NewConflict("Billing PlayStation sedang dimatikan di Pengaturan")
			}
		}
		plan, err := s.pricing.FindRatePlan(ctx, station.RatePlanId)
		if err != nil {
			return helper.NewBadRequest("Tarif stasiun belum diatur")
		}
		now := time.Now()
		number, err := s.db.Next(ctx, "SS", now)
		if err != nil {
			return err
		}
		sess := entity.Session{
			Number: number, StationId: station.Id, RatePlanId: &plan.Id, BillingMode: in.BillingMode,
			Status: entity.SessionRunning, CustomerName: strings.TrimSpace(in.CustomerName), PricePerHour: plan.PricePerHour,
			MinMinutes: plan.MinMinutes, RoundingMinutes: plan.RoundingMinutes, StartedAt: now, Note: in.Note,
			CreatedBy: &actor.Id,
		}
		if in.MemberId != nil {
			member, err := s.members.FindById(ctx, *in.MemberId)
			if err != nil || !member.IsActive {
				return helper.NewBadRequest("Member tidak ditemukan atau nonaktif")
			}
			sess.MemberId = &member.Id
			if sess.CustomerName == "" {
				sess.CustomerName = member.Name
			}
		}
		rules, err := s.rulesFor(ctx, &plan.Id)
		if err != nil {
			return err
		}
		price, rateName := helper.PriceAt(now, plan.PricePerHour, rules)
		message := "Argo dimulai · " + rupiah(price) + "/jam"
		if rateName != "" {
			message += " (" + rateName + ")"
		}
		var comboItems []entity.PackageItem
		memberTime := in.UseMemberTime
		if memberTime {
			if sess.MemberId == nil {
				return helper.NewBadRequest("Pilih member yang memakai saldo waktu")
			}
			sess.BillingMode = entity.BillingPackage
		}
		if in.Pay != nil && (memberTime || sess.BillingMode != entity.BillingPackage) {
			return helper.NewBadRequest("Bayar di muka hanya untuk paket atau durasi")
		}
		if memberTime {
			// Menit diambil setelah sesi tersimpan (mutasi mencatat id sesi);
			// di sini hanya dicek supaya jatah sesi sudah benar saat dibuat.
			m, err := s.members.FindForUpdate(ctx, *sess.MemberId)
			if err != nil {
				return helper.NewBadRequest("Member tidak ditemukan atau nonaktif")
			}
			take := in.Minutes
			if take <= 0 {
				take = m.TimeMinutes
			}
			if m.TimeMinutes <= 0 {
				return helper.NewConflict("Saldo waktu " + m.Name + " kosong. Beli paket waktu dulu di menu Member.")
			}
			if take > m.TimeMinutes {
				return helper.NewConflict("Saldo waktu " + m.Name + " tinggal " + formatMinutes(m.TimeMinutes))
			}
			sess.PackageName = "Saldo waktu member"
			sess.BookedMinutes, sess.BookedAmount, sess.MemberMinutes = take, 0, take
			end := now.Add(time.Duration(take) * time.Minute)
			sess.EndsAt = &end
			message = fmt.Sprintf("Main pakai saldo waktu %s · %s", m.Name, formatMinutes(take))
		} else if in.BillingMode == entity.BillingPackage {
			switch {
			case in.PackageId != nil:
				pkg, err := s.pricing.FindPackage(ctx, *in.PackageId)
				if err != nil || !pkg.IsActive {
					return helper.NewBadRequest("Paket tidak ditemukan atau nonaktif")
				}
				if pkg.ConsoleType != "" && pkg.ConsoleType != station.ConsoleType {
					return helper.NewBadRequest("Paket ini untuk " + pkg.ConsoleType + ", bukan " + station.ConsoleType)
				}
				if err := checkPackageOpen(pkg, in.PackageAt); err != nil {
					return err
				}
				sess.PackageId, sess.PackageName = &pkg.Id, pkg.Name
				sess.BookedMinutes, sess.BookedAmount = pkg.DurationMinutes, pkg.Price
				comboItems = pkg.Items
			case in.Minutes > 0:
				sess.PackageName = "Custom " + formatMinutes(in.Minutes)
				sess.BookedMinutes = in.Minutes
				sess.BookedAmount = helper.TimedMinutesAmount(now, in.Minutes, plan.PricePerHour, rules)
			default:
				return helper.NewBadRequest("Pilih paket atau isi durasi")
			}
			end := now.Add(time.Duration(sess.BookedMinutes) * time.Minute)
			sess.EndsAt = &end
			message = fmt.Sprintf("Paket %s (%s) · %s", sess.PackageName, formatMinutes(sess.BookedMinutes), rupiah(sess.BookedAmount))
		}
		sess, err = s.sessions.Create(ctx, sess)
		if repository.IsUniqueViolation(err) {
			return helper.NewConflict("Stasiun ini masih punya sesi yang belum dibayar")
		}
		if err != nil {
			return err
		}
		if memberTime {
			sid := sess.Id
			if _, err := s.takeMemberTime(ctx, *sess.MemberId, sess.MemberMinutes, &sid, actor.Name); err != nil {
				return err
			}
		}
		if len(comboItems) > 0 {
			labels, err := s.applyComboItems(ctx, sess.Id, comboItems)
			if err != nil {
				return err
			}
			message += " · Kombo: " + strings.Join(labels, ", ")
		}
		if err := s.event(ctx, sess, EventStart, message, actor.Name); err != nil {
			return err
		}
		if in.Pay == nil {
			return nil
		}
		if trx, items, payer, err = s.prepay(ctx, actor, &sess, *in.Pay, now); err != nil {
			return err
		}
		_, err = s.sessions.Save(ctx, sess)
		return err
	})
	if err != nil {
		return response.StationResponse{}, err
	}
	if s.iot != nil {
		s.iot.OnSessionStart(ctx, stationID)
	}
	return s.afterPayment(ctx, stationID, trx, items, payer)
}

func (s *sessionService) Extend(ctx context.Context, actor helper.Actor, id uuid.UUID, in request.ExtendSessionRequest) (response.StationResponse, error) {
	var stationID uuid.UUID
	var trx entity.Transaction
	var items []entity.TransactionItem
	var payer *balancePayer
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		sess, err := s.lockActiveFor(ctx, actor, id)
		if err != nil {
			return err
		}
		stationID = sess.StationId
		if sess.BillingMode != entity.BillingPackage {
			return helper.NewBadRequest("Sesi argo berjalan terus; tidak perlu tambah waktu")
		}
		var minutes int
		var amount int64
		var comboItems []entity.PackageItem
		label := ""
		fromMember := 0
		switch {
		case in.UseMemberTime:
			if sess.MemberId == nil {
				return helper.NewBadRequest("Sesi ini belum terhubung ke member")
			}
			sid := sess.Id
			if fromMember, err = s.takeMemberTime(ctx, *sess.MemberId, in.Minutes, &sid, actor.Name); err != nil {
				return err
			}
			minutes, amount, label = fromMember, 0, "saldo waktu member "+formatMinutes(fromMember)
		case in.PackageId != nil:
			pkg, err := s.pricing.FindPackage(ctx, *in.PackageId)
			if err != nil || !pkg.IsActive {
				return helper.NewBadRequest("Paket tidak ditemukan atau nonaktif")
			}
			if err := checkPackageOpen(pkg, in.PackageAt); err != nil {
				return err
			}
			minutes, amount, label = pkg.DurationMinutes, pkg.Price, pkg.Name
			comboItems = pkg.Items
		case in.Minutes > 0:
			rules, err := s.rulesFor(ctx, sess.RatePlanId)
			if err != nil {
				return err
			}
			// Waktu tambahan dimainkan setelah sisa waktu sekarang habis.
			from := time.Now()
			if left := sess.RemainingSeconds(from); left != nil && sess.Status != entity.SessionEnded {
				from = from.Add(time.Duration(*left) * time.Second)
			}
			minutes, amount = in.Minutes, helper.TimedMinutesAmount(from, in.Minutes, sess.PricePerHour, rules)
			label = formatMinutes(in.Minutes)
		default:
			return helper.NewBadRequest("Pilih paket atau isi durasi tambahan")
		}
		now := time.Now()
		// Waktu habis lalu ditambah: jeda antara habis dan ditambah tidak
		// dihitung main.
		if sess.Status == entity.SessionEnded && sess.EndedAt != nil {
			sess.PausedSeconds += int64(now.Sub(*sess.EndedAt).Seconds())
			sess.EndedAt = nil
			sess.Status = entity.SessionRunning
		}
		sess.BookedMinutes += minutes
		sess.BookedAmount += amount
		sess.MemberMinutes += fromMember
		sess.WarnedAt = nil
		if sess.Status == entity.SessionRunning {
			sess.EndsAt = endsAtFrom(sess, now)
		}
		if sess, err = s.sessions.Save(ctx, sess); err != nil {
			return err
		}
		eventMsg := fmt.Sprintf("Tambah %s · +%s", label, rupiah(amount))
		if len(comboItems) > 0 {
			labels, err := s.applyComboItems(ctx, sess.Id, comboItems)
			if err != nil {
				return err
			}
			eventMsg += " · Kombo: " + strings.Join(labels, ", ")
		}
		if err := s.event(ctx, sess, EventExtend, eventMsg, actor.Name); err != nil {
			return err
		}
		if in.Pay == nil {
			return nil
		}
		if due, err := s.dueOf(ctx, sess); err != nil || due.empty() {
			return err
		}
		if trx, items, payer, err = s.prepay(ctx, actor, &sess, *in.Pay, now); err != nil {
			return err
		}
		_, err = s.sessions.Save(ctx, sess)
		return err
	})
	if err != nil {
		return response.StationResponse{}, err
	}
	if s.iot != nil {
		s.iot.OnSessionStart(ctx, stationID)
	}
	return s.afterPayment(ctx, stationID, trx, items, payer)
}

func (s *sessionService) Pause(ctx context.Context, actor helper.Actor, id uuid.UUID) (response.StationResponse, error) {
	var stationID uuid.UUID
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		sess, err := s.lockActiveFor(ctx, actor, id)
		if err != nil {
			return err
		}
		stationID = sess.StationId
		if sess.Status != entity.SessionRunning {
			return helper.NewConflict("Hanya sesi yang sedang berjalan yang bisa dijeda")
		}
		now := time.Now()
		sess.PausedAt = &now
		sess.Status = entity.SessionPaused
		if err := s.sessions.AddPause(ctx, sess.Id, now); err != nil {
			return err
		}
		if sess, err = s.sessions.Save(ctx, sess); err != nil {
			return err
		}
		return s.event(ctx, sess, EventPause, "Waktu dijeda", actor.Name)
	})
	if err != nil {
		return response.StationResponse{}, err
	}
	return s.afterChange(ctx, stationID)
}

func (s *sessionService) Resume(ctx context.Context, actor helper.Actor, id uuid.UUID) (response.StationResponse, error) {
	var stationID uuid.UUID
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		sess, err := s.lockActiveFor(ctx, actor, id)
		if err != nil {
			return err
		}
		stationID = sess.StationId
		if sess.Status != entity.SessionPaused || sess.PausedAt == nil {
			return helper.NewConflict("Sesi ini tidak sedang dijeda")
		}
		now := time.Now()
		pausedFor := now.Sub(*sess.PausedAt)
		sess.PausedSeconds += int64(pausedFor.Seconds())
		sess.PausedAt = nil
		sess.Status = entity.SessionRunning
		sess.EndsAt = endsAtFrom(sess, now)
		if err := s.sessions.ResumePause(ctx, sess.Id, now); err != nil {
			return err
		}
		if sess, err = s.sessions.Save(ctx, sess); err != nil {
			return err
		}
		return s.event(ctx, sess, EventResume, "Lanjut main setelah jeda "+formatMinutes(int(math.Ceil(pausedFor.Minutes()))), actor.Name)
	})
	if err != nil {
		return response.StationResponse{}, err
	}
	return s.afterChange(ctx, stationID)
}

func (s *sessionService) Stop(ctx context.Context, actor helper.Actor, id uuid.UUID) (response.StationResponse, error) {
	var stationID uuid.UUID
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		sess, err := s.lockActiveFor(ctx, actor, id)
		if err != nil {
			return err
		}
		stationID = sess.StationId
		if sess.Status == entity.SessionEnded {
			return nil
		}
		now := time.Now()
		if err := s.finalize(ctx, &sess, now); err != nil {
			return err
		}
		back, err := s.returnMemberTime(ctx, &sess, now, false, actor.Name)
		if err != nil {
			return err
		}
		if sess, err = s.sessions.Save(ctx, sess); err != nil {
			return err
		}
		msg := fmt.Sprintf("Dihentikan · main %s · sewa %s", formatMinutes(int(sess.PlayedSeconds(now)/60)), rupiah(sess.RentalAmount))
		if back > 0 {
			msg += " · sisa " + formatMinutes(back) + " kembali ke saldo member"
		}
		if err := s.event(ctx, sess, EventStop, msg, actor.Name); err != nil {
			return err
		}
		_, err = s.closeIfSettled(ctx, &sess, now, actor.Name)
		return err
	})
	if err != nil {
		return response.StationResponse{}, err
	}
	if s.iot != nil {
		s.iot.OnSessionStop(ctx, stationID)
	}
	return s.afterChange(ctx, stationID)
}

func (s *sessionService) Move(ctx context.Context, actor helper.Actor, id uuid.UUID, in request.MoveSessionRequest) (response.StationResponse, error) {
	var fromID uuid.UUID
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		sess, err := s.lockActiveFor(ctx, actor, id)
		if err != nil {
			return err
		}
		fromID = sess.StationId
		if fromID == in.StationId {
			return helper.NewBadRequest("Pilih stasiun lain")
		}
		from, _ := s.stations.FindById(ctx, fromID)
		target, err := s.stations.FindById(ctx, in.StationId)
		if err != nil {
			return helper.NewNotFound("Stasiun tujuan tidak ditemukan")
		}
		if !target.IsActive {
			return helper.NewConflict("Stasiun tujuan sedang dalam perawatan")
		}
		if from.Kind != "" && target.Kind != from.Kind {
			return helper.NewBadRequest("Sesi hanya bisa dipindah ke stasiun sejenis (PlayStation ke PlayStation, PC ke PC)")
		}
		sess.StationId = target.Id
		sess, err = s.sessions.Save(ctx, sess)
		if repository.IsUniqueViolation(err) {
			return helper.NewConflict(target.Name + " sedang dipakai")
		}
		if err != nil {
			return err
		}
		return s.event(ctx, sess, EventMove, "Pindah dari "+from.Name+" ke "+target.Name, actor.Name)
	})
	if err != nil {
		return response.StationResponse{}, err
	}
	return s.afterChange(ctx, in.StationId, fromID)
}

func (s *sessionService) Cancel(ctx context.Context, actor helper.Actor, id uuid.UUID) (response.StationResponse, error) {
	var stationID uuid.UUID
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		sess, err := s.lockActiveFor(ctx, actor, id)
		if err != nil {
			return err
		}
		stationID = sess.StationId
		voided, err := s.voidSessionPayments(ctx, sess, actor.Name)
		if err != nil {
			return err
		}
		orders, err := s.sessions.FindOrders(ctx, sess.Id)
		if err != nil {
			return err
		}
		for _, o := range orders {
			if err := s.products.AdjustStock(ctx, o.ProductId, o.Qty); err != nil {
				return err
			}
			if err := s.sessions.DeleteOrder(ctx, o.Id); err != nil {
				return err
			}
		}
		now := time.Now()
		if err := s.finalize(ctx, &sess, now); err != nil {
			return err
		}
		if _, err := s.returnMemberTime(ctx, &sess, now, true, actor.Name); err != nil {
			return err
		}
		sess.Status = entity.SessionCancelled
		sess.RentalAmount = 0
		sess.RentalPaid = 0
		if sess, err = s.sessions.Save(ctx, sess); err != nil {
			return err
		}
		msg := "Sesi dibatalkan tanpa tagihan"
		if len(voided) > 0 {
			var refund int64
			numbers := make([]string, 0, len(voided))
			for _, t := range voided {
				refund += t.Total
				numbers = append(numbers, t.Number)
			}
			msg = fmt.Sprintf("Sesi dibatalkan · pembayaran %s dibatalkan, kembalikan %s ke pelanggan", strings.Join(numbers, ", "), rupiah(refund))
		}
		return s.event(ctx, sess, EventCancel, msg, actor.Name)
	})
	if err != nil {
		return response.StationResponse{}, err
	}
	if s.iot != nil {
		s.iot.OnSessionStop(ctx, stationID)
	}
	return s.afterChange(ctx, stationID)
}

func (s *sessionService) AddOrder(ctx context.Context, actor helper.Actor, id uuid.UUID, in request.SessionOrderRequest) (response.SessionResponse, error) {
	var sess entity.Session
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		var err error
		if sess, err = s.lockActiveFor(ctx, actor, id); err != nil {
			return err
		}
		product, err := s.products.FindForUpdate(ctx, in.ProductId)
		if err != nil || !product.IsActive {
			return helper.NewNotFound("Produk tidak ditemukan atau nonaktif")
		}
		if product.Stock != nil && *product.Stock < in.Qty {
			return helper.NewConflict(fmt.Sprintf("Stok %s tinggal %d", product.Name, *product.Stock))
		}
		if _, err := s.sessions.AddOrder(ctx, entity.SessionOrder{
			SessionId: sess.Id, ProductId: product.Id, ProductName: product.Name, Price: product.Price, Qty: in.Qty,
		}); err != nil {
			return err
		}
		if err := s.products.AdjustStock(ctx, product.Id, -in.Qty); err != nil {
			return err
		}
		return s.event(ctx, sess, EventOrder, fmt.Sprintf("%dx %s · %s", in.Qty, product.Name, rupiah(product.Price*int64(in.Qty))), actor.Name)
	})
	if err != nil {
		return response.SessionResponse{}, err
	}
	s.realtime.StationChanged(ctx, sess.StationId)
	return s.Detail(ctx, id)
}

func (s *sessionService) RemoveOrder(ctx context.Context, actor helper.Actor, id, orderID uuid.UUID) (response.SessionResponse, error) {
	var sess entity.Session
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		var err error
		if sess, err = s.lockActiveFor(ctx, actor, id); err != nil {
			return err
		}
		order, err := s.sessions.FindOrder(ctx, orderID)
		if err != nil || order.SessionId != sess.Id {
			return helper.NewNotFound("Pesanan tidak ditemukan")
		}
		if order.TransactionId != nil {
			return helper.NewConflict("Pesanan ini sudah dibayar; batalkan sesinya bila perlu dikembalikan")
		}
		if err := s.sessions.DeleteOrder(ctx, order.Id); err != nil {
			return err
		}
		if err := s.products.AdjustStock(ctx, order.ProductId, order.Qty); err != nil {
			return err
		}
		if err := s.event(ctx, sess, EventUnorder, fmt.Sprintf("Batal %dx %s", order.Qty, order.ProductName), actor.Name); err != nil {
			return err
		}
		_, err = s.closeIfSettled(ctx, &sess, time.Now(), actor.Name)
		return err
	})
	if err != nil {
		return response.SessionResponse{}, err
	}
	s.realtime.StationChanged(ctx, sess.StationId)
	return s.Detail(ctx, id)
}

func (s *sessionService) Detail(ctx context.Context, id uuid.UUID) (response.SessionResponse, error) {
	sess, err := s.sessions.FindById(ctx, id)
	if repository.IsNoRows(err) {
		return response.SessionResponse{}, helper.NewNotFound("Sesi tidak ditemukan")
	}
	if err != nil {
		return response.SessionResponse{}, err
	}
	return s.views.SessionView(ctx, sess, true)
}

func (s *sessionService) History(ctx context.Context, from, to time.Time) ([]response.SessionResponse, error) {
	items, err := s.sessions.FindHistory(ctx, from, to, 500)
	if err != nil {
		return nil, err
	}
	now := time.Now()
	out := make([]response.SessionResponse, 0, len(items))
	for _, sess := range items {
		out = append(out, buildSessionView(sess, nil, now, priceBook{}))
	}
	return out, nil
}

// computeTotals menghitung pajak & total dari subtotal dan diskon.
func computeTotals(subtotal, discount int64, taxPercent float64) (tax, total int64, err error) {
	if discount > subtotal {
		return 0, 0, helper.NewBadRequest("Diskon melebihi total belanja")
	}
	base := subtotal - discount
	tax = int64(math.Round(float64(base) * taxPercent / 100))
	return tax, base + tax, nil
}

func settlePayment(method string, total, paid int64) (int64, int64, error) {
	if method != entity.PaymentCash {
		return total, 0, nil
	}
	if paid < total {
		return 0, 0, helper.NewBadRequest("Uang yang diterima kurang dari total " + rupiah(total))
	}
	return paid, paid - total, nil
}

func (s *sessionService) Checkout(ctx context.Context, actor helper.Actor, id uuid.UUID, in request.CheckoutRequest) (response.TransactionResponse, error) {
	var trx entity.Transaction
	var items []entity.TransactionItem
	var stationID uuid.UUID
	var payer *balancePayer
	prepaidOnly := false
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		sess, err := s.lockActiveFor(ctx, actor, id)
		if err != nil {
			return err
		}
		stationID = sess.StationId
		now := time.Now()
		if sess.Status != entity.SessionEnded {
			if err := s.finalize(ctx, &sess, now); err != nil {
				return err
			}
			if _, err := s.returnMemberTime(ctx, &sess, now, false, actor.Name); err != nil {
				return err
			}
		}
		// Bayar di muka tanpa kekurangan: tidak ada yang ditagih lagi.
		if sess.Prepaid {
			due, err := s.dueOf(ctx, sess)
			if err != nil {
				return err
			}
			if due.empty() {
				paid, err := s.transactions.FindPaidBySession(ctx, sess.Id)
				if err != nil || len(paid) == 0 {
					return helper.NewConflict("Pembayaran sesi ini tidak ditemukan")
				}
				if _, err := s.closeIfSettled(ctx, &sess, now, actor.Name); err != nil {
					return err
				}
				trx = paid[len(paid)-1]
				items, err = s.transactions.FindItems(ctx, trx.Id)
				prepaidOnly = true
				return err
			}
		}
		if trx, items, payer, err = s.chargeDue(ctx, actor, &sess, in, now, true); err != nil {
			return err
		}
		total, number := trx.Total, trx.Number
		sess.Status = entity.SessionPaid
		if sess, err = s.sessions.Save(ctx, sess); err != nil {
			return err
		}
		return s.event(ctx, sess, EventPaid, fmt.Sprintf("Lunas %s · %s · %s", rupiah(total), strings.ToUpper(in.PaymentMethod), number), actor.Name)
	})
	if err != nil {
		return response.TransactionResponse{}, err
	}
	if s.iot != nil {
		s.iot.OnSessionStop(ctx, stationID)
	}
	out := mapper.Transaction(trx, items)
	s.realtime.StationChanged(ctx, stationID)
	if prepaidOnly {
		return out, nil
	}
	out.MemberName, out.MemberBalance, out.MemberPoints = payer.memberName(), payer.balanceAfter(), payer.pointsAfter()
	s.realtime.Admins(ctx, EventTransactionCreated, out)
	return out, nil
}

func (s *sessionService) ProcessTimers(ctx context.Context) {
	tenants, err := s.sessions.TenantsWithRunningPackages(ctx)
	if err != nil {
		log.Printf("⚠️ scheduler: %v", err)
		return
	}
	for _, tid := range tenants {
		s.processTenantTimers(helper.WithTenant(ctx, tid))
	}
}

func (s *sessionService) processTenantTimers(ctx context.Context) {
	active, err := s.sessions.FindActive(ctx)
	if err != nil {
		log.Printf("⚠️ scheduler: %v", err)
		return
	}
	setting, err := s.settings.Get(ctx)
	if err != nil {
		return
	}
	warnSeconds := int64(setting.WarnBeforeMinutes) * 60
	now := time.Now()
	for _, sess := range active {
		if sess.Status != entity.SessionRunning || sess.BillingMode != entity.BillingPackage {
			continue
		}
		remaining := *sess.RemainingSeconds(now)
		switch {
		case remaining <= 0:
			s.timeUp(ctx, sess.Id)
		case warnSeconds > 0 && remaining <= warnSeconds && sess.WarnedAt == nil:
			s.warn(ctx, sess, remaining)
		}
	}
}

func (s *sessionService) timeUp(ctx context.Context, id uuid.UUID) {
	var sess entity.Session
	closed := false
	err := s.tx.Do(ctx, func(ctx context.Context) error {
		var err error
		if sess, err = s.lockActive(ctx, id); err != nil {
			return err
		}
		now := time.Now()
		if sess.Status != entity.SessionRunning || *sess.RemainingSeconds(now) > 0 {
			return helper.NewConflict("skip")
		}
		// Berhenti tepat saat jatah habis, bukan saat scheduler sempat
		// memeriksa (bisa terlambat bila server sempat mati). Tanpa ini,
		// kelebihannya memotong waktu tambahan bila pemain lalu tambah waktu.
		overshoot := sess.PlayedSeconds(now) - int64(sess.BookedMinutes)*60
		if overshoot < 0 {
			overshoot = 0
		}
		if err := s.finalize(ctx, &sess, now.Add(-time.Duration(overshoot)*time.Second)); err != nil {
			return err
		}
		if sess, err = s.sessions.Save(ctx, sess); err != nil {
			return err
		}
		if err := s.event(ctx, sess, EventTimeUp, "Waktu habis · tagihan "+rupiah(sess.RentalAmount), "Sistem"); err != nil {
			return err
		}
		closed, err = s.closeIfSettled(ctx, &sess, now, "Sistem")
		return err
	})
	if err != nil {
		return
	}
	station, _ := s.stations.FindById(ctx, sess.StationId)
	// paid: sesi bayar di muka yang langsung selesai (TV tidak menyuruh ke kasir).
	payload := map[string]any{"station_id": sess.StationId, "station_name": station.Name, "session_id": sess.Id, "paid": closed}
	s.realtime.Admins(ctx, EventSessionTimeUp, payload)
	if device, err := s.devices.FindByStation(ctx, sess.StationId); err == nil {
		s.realtime.Device(device.Id, DeviceEventTimeUp, payload)
	}
	if s.iot != nil {
		s.iot.OnSessionStop(ctx, sess.StationId)
	}
	s.realtime.StationChanged(ctx, sess.StationId)
}

func (s *sessionService) warn(ctx context.Context, sess entity.Session, remaining int64) {
	// Ditandai dengan UPDATE terarah, bukan Save: scheduler membaca sesi di
	// luar transaksi dan tidak boleh menimpa jeda/tambah waktu dari kasir.
	if marked, err := s.sessions.MarkWarned(ctx, sess.Id); err != nil || !marked {
		return
	}
	minutes := int((remaining + 59) / 60)
	_ = s.event(ctx, sess, EventWarning, fmt.Sprintf("Sisa %d menit", minutes), "Sistem")
	station, _ := s.stations.FindById(ctx, sess.StationId)
	payload := map[string]any{
		"station_id": sess.StationId, "station_name": station.Name, "session_id": sess.Id,
		"minutes_left": minutes, "remaining_seconds": remaining,
	}
	s.realtime.Admins(ctx, EventSessionWarning, payload)
	if device, err := s.devices.FindByStation(ctx, sess.StationId); err == nil {
		s.realtime.Device(device.Id, DeviceEventWarning, payload)
	}
}

func (s *sessionService) ApproveCall(ctx context.Context, actor helper.Actor, callID uuid.UUID) (response.DeviceCallResponse, error) {
	call, err := s.devices.FindCall(ctx, callID)
	if repository.IsNoRows(err) {
		return response.DeviceCallResponse{}, helper.NewNotFound("Panggilan tidak ditemukan")
	}
	if err != nil {
		return response.DeviceCallResponse{}, err
	}
	if call.Status != "open" {
		return response.DeviceCallResponse{}, helper.NewConflict("Panggilan ini sudah ditangani")
	}
	if call.StationId == nil {
		return response.DeviceCallResponse{}, helper.NewConflict("TV tidak terhubung ke stasiun")
	}
	sess, err := s.sessions.FindActiveByStation(ctx, *call.StationId)
	if err != nil {
		return response.DeviceCallResponse{}, helper.NewConflict(call.StationName + " sedang tidak ada sesi aktif")
	}
	reply := ""
	switch {
	case call.Kind == entity.CallOrder && len(call.Payload.Items) > 0:
		for _, it := range call.Payload.Items {
			if _, err := s.AddOrder(ctx, actor, sess.Id, request.SessionOrderRequest{ProductId: it.ProductId, Qty: it.Qty}); err != nil {
				return response.DeviceCallResponse{}, err
			}
		}
		reply = "Pesananmu diterima dan sedang disiapkan 🍜"
	case call.Kind == entity.CallExtend && call.Payload.PackageId != nil:
		if _, err := s.Extend(ctx, actor, sess.Id, request.ExtendSessionRequest{PackageId: call.Payload.PackageId, PackageAt: call.CreatedAt}); err != nil {
			return response.DeviceCallResponse{}, err
		}
		reply = "Waktu ditambah " + call.Payload.PackageName + ". Selamat bermain! 🎮"
	default:
		return response.DeviceCallResponse{}, helper.NewBadRequest("Panggilan ini tidak berisi pesanan atau paket")
	}
	closed, err := s.devices.CloseCall(ctx, call.Id, actor.Name)
	if err != nil {
		return response.DeviceCallResponse{}, err
	}
	out := mapper.DeviceCall(closed)
	s.realtime.Admins(ctx, EventCallUpdated, out)
	if call.DeviceId != nil {
		s.realtime.TenantDevice(ctx, *call.DeviceId, DeviceEventMessage, map[string]any{"text": reply, "from": actor.Name})
	}
	return out, nil
}
