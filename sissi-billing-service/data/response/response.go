package response

import (
	"time"

	"sissi-billing/entity"

	"github.com/google/uuid"
)

type UserResponse struct {
	Id          uuid.UUID  `json:"id"`
	Name        string     `json:"name"`
	Username    string     `json:"username"`
	Role        string     `json:"role"`
	IsActive    bool       `json:"is_active"`
	LastLoginAt *time.Time `json:"last_login_at"`
	CreatedAt   time.Time  `json:"created_at"`
	// IsPlatformAdmin: akun aktif di tenant platform tim Sissi yang boleh
	// membuka /admin untuk mengatur semua rental.
	IsPlatformAdmin bool `json:"is_platform_admin"`
	// MustChangePassword: password sementara (reset Admin Sissi) yang wajib
	// diganti saat login berikutnya.
	MustChangePassword bool `json:"must_change_password"`
	// StationScope: stasiun yang boleh diatur — all · console · pc. Pemilik selalu all.
	StationScope string `json:"station_scope"`
}

// TenantResponse: rental pemilik akun yang sedang login.
type TenantResponse struct {
	Id          uuid.UUID  `json:"id"`
	Name        string     `json:"name"`
	Slug        string     `json:"slug"`
	Status      string     `json:"status"`
	TrialEndsAt *time.Time `json:"trial_ends_at"`
	// DaysLeft: sisa hari uji coba; null bila bukan masa uji coba.
	DaysLeft *int `json:"days_left"`
	// IsPlatform: tenant internal tim Sissi (bukan rental). Akunnya hanya
	// memakai halaman Admin Sissi; trial_ends_at & days_left selalu null.
	IsPlatform bool `json:"is_platform"`
	// PaidUntil: akhir langganan yang sudah dibayar (null = belum pernah).
	PaidUntil *time.Time `json:"paid_until"`
	Plan      string     `json:"plan"`
	// Access: trial · trial_expired · active · subscription_expired · suspended.
	Access string `json:"access"`
	// SyncMode: none · mirror (rental di cloud yang hanya memantau server lokal; read-only).
	SyncMode string `json:"sync_mode"`
}

type LoginResponse struct {
	Token string       `json:"token"`
	User  UserResponse `json:"user"`
	// True bila password yang dipakai adalah password bawaan/lemah; aplikasi
	// meminta pengguna menggantinya.
	MustChangePassword bool           `json:"must_change_password"`
	Tenant             TenantResponse `json:"tenant"`
}

// MeResponse: data pengguna (sama seperti UserResponse) ditambah rentalnya.
type MeResponse struct {
	UserResponse
	Tenant TenantResponse `json:"tenant"`
}

type SettingResponse struct {
	BusinessName          string     `json:"business_name"`
	Address               string     `json:"address"`
	Phone                 string     `json:"phone"`
	WarnBeforeMinutes     int        `json:"warn_before_minutes"`
	TaxPercent            float64    `json:"tax_percent"`
	ReceiptFooter         string     `json:"receipt_footer"`
	IdleMessage           string     `json:"idle_message"`
	BookingHoldMinutes    int        `json:"booking_hold_minutes"`
	PcOfflineGraceMinutes int        `json:"pc_offline_grace_minutes"`
	LoyaltyEnabled        bool       `json:"loyalty_enabled"`
	LoyaltyEarnPerRp      int64      `json:"loyalty_earn_per_rp"`
	LoyaltyPointValueRp   int64      `json:"loyalty_point_value_rp"`
	EnableConsole         bool       `json:"enable_console"`
	EnablePc              bool       `json:"enable_pc"`
	PrepayPackages        bool       `json:"prepay_packages"`
	HasQris               bool       `json:"has_qris"`
	QrisUpdatedAt         *time.Time `json:"qris_updated_at"`
	TvBackground          string     `json:"tv_background"`
	TvBackgroundDim       int        `json:"tv_background_dim"`
	UpdatedAt             time.Time  `json:"updated_at"`
}

// TvBackgroundResponse: GET/PUT /settings/tv-background.
type TvBackgroundResponse struct {
	Background string `json:"background"`
	Dim        int    `json:"dim"`
	// Image: data URL gambar upload ("" = belum ada).
	Image          string     `json:"image"`
	ImageUpdatedAt *time.Time `json:"image_updated_at"`
	// Presets: id gambar bawaan yang bisa dipilih.
	Presets []string `json:"presets"`
}

// DeviceTvBackground: background layar TV di DeviceStateResponse.
type DeviceTvBackground struct {
	// "" = animasi bawaan, id gambar bawaan, atau "custom".
	Id  string `json:"id"`
	Dim int    `json:"dim"`
	// ImageVersion: berubah setiap gambar upload diganti; TV mengunduh ulang
	// GET /device/tv-background?v=<versi> bila berbeda dari simpanannya.
	ImageVersion int64 `json:"image_version"`
}

type QrisResponse struct {
	// Data URL gambar QRIS ("" = belum di-upload).
	Image     string     `json:"image"`
	UpdatedAt *time.Time `json:"updated_at"`
}

type RatePlanResponse struct {
	Id              uuid.UUID          `json:"id"`
	Name            string             `json:"name"`
	ConsoleType     string             `json:"console_type"`
	PricePerHour    int64              `json:"price_per_hour"`
	MinMinutes      int                `json:"min_minutes"`
	RoundingMinutes int                `json:"rounding_minutes"`
	IsActive        bool               `json:"is_active"`
	StationCount    int                `json:"station_count"`
	Rules           []RateRuleResponse `json:"rules"`
}

type PackageItemResponse struct {
	ProductId    uuid.UUID `json:"product_id"`
	ProductName  string    `json:"product_name"`
	ProductPrice int64     `json:"product_price"`
	Qty          int       `json:"qty"`
}

type PackageResponse struct {
	Id              uuid.UUID             `json:"id"`
	Name            string                `json:"name"`
	ConsoleType     string                `json:"console_type"`
	DurationMinutes int                   `json:"duration_minutes"`
	Price           int64                 `json:"price"`
	IsActive        bool                  `json:"is_active"`
	Items           []PackageItemResponse `json:"items"`
	// Kapan paket boleh dimulai; available_days kosong = selalu.
	AvailableDays  []int32 `json:"available_days"`
	AvailableStart int     `json:"available_start"`
	AvailableEnd   int     `json:"available_end"`
	// Selisih zona waktu rental dari UTC, untuk mencocokkan jam di atas.
	UtcOffsetMinutes int `json:"utc_offset_minutes"`
}

type ProductResponse struct {
	Id        uuid.UUID `json:"id"`
	Name      string    `json:"name"`
	Category  string    `json:"category"`
	Price     int64     `json:"price"`
	Stock     *int      `json:"stock"`
	IsActive  bool      `json:"is_active"`
	SoldToday int       `json:"sold_today"`
}

type DeviceBrief struct {
	Id         uuid.UUID  `json:"id"`
	Kind       string     `json:"kind"`
	Name       string     `json:"name"`
	Online     bool       `json:"online"`
	LastSeenAt *time.Time `json:"last_seen_at"`
}

type SessionOrderResponse struct {
	Id          uuid.UUID `json:"id"`
	ProductId   uuid.UUID `json:"product_id"`
	ProductName string    `json:"product_name"`
	Price       int64     `json:"price"`
	Qty         int       `json:"qty"`
	Subtotal    int64     `json:"subtotal"`
	Note        string    `json:"note"`
	IsCombo     bool      `json:"is_combo"`
	// Paid: pesanan sudah masuk transaksi (dibayar di muka / bayar sebagian).
	Paid      bool      `json:"paid"`
	CreatedAt time.Time `json:"created_at"`
}

type SessionEventResponse struct {
	Id          uuid.UUID `json:"id"`
	SessionId   uuid.UUID `json:"session_id"`
	StationId   uuid.UUID `json:"station_id"`
	StationName string    `json:"station_name"`
	Type        string    `json:"type"`
	Message     string    `json:"message"`
	UserName    string    `json:"user_name"`
	CreatedAt   time.Time `json:"created_at"`
}

// SessionResponse adalah potret sesi pada saat server_time; klien
// menghitung mundur sendiri dari sini.
type SessionResponse struct {
	Id           uuid.UUID `json:"id"`
	Number       string    `json:"number"`
	StationId    uuid.UUID `json:"station_id"`
	BillingMode  string    `json:"billing_mode"`
	Status       string    `json:"status"`
	CustomerName string    `json:"customer_name"`
	PackageName  string    `json:"package_name"`
	PricePerHour int64     `json:"price_per_hour"`
	// Harga per jam yang berlaku saat ini (setelah aturan happy hour / malam).
	CurrentPricePerHour int64      `json:"current_price_per_hour"`
	ActiveRateName      string     `json:"active_rate_name"`
	MemberId            *uuid.UUID `json:"member_id"`
	// MemberMinutes: menit dari saldo waktu member (sisa yang tidak terpakai
	// kembali ke member saat sesi dihentikan).
	MemberMinutes         int        `json:"member_minutes"`
	MemberMinutesReturned int        `json:"member_minutes_returned"`
	MinMinutes            int        `json:"min_minutes"`
	RoundingMinutes       int        `json:"rounding_minutes"`
	BookedMinutes         int        `json:"booked_minutes"`
	StartedAt             time.Time  `json:"started_at"`
	EndsAt                *time.Time `json:"ends_at"`
	EndedAt               *time.Time `json:"ended_at"`
	PausedAt              *time.Time `json:"paused_at"`
	PlayedSeconds         int64      `json:"played_seconds"`
	RemainingSeconds      *int64     `json:"remaining_seconds"`
	RentalAmount          int64      `json:"rental_amount"`
	FnbAmount             int64      `json:"fnb_amount"`
	TotalAmount           int64      `json:"total_amount"`
	// Prepaid: dibayar di muka, selesai sendiri saat waktu habis bila
	// AmountDue 0. PaidAmount: bagian TotalAmount yang sudah dibayar;
	// AmountDue: sisanya (tambah waktu / pesanan yang belum dibayar).
	Prepaid    bool                   `json:"prepaid"`
	RentalPaid int64                  `json:"rental_paid"`
	PaidAmount int64                  `json:"paid_amount"`
	AmountDue  int64                  `json:"amount_due"`
	Note       string                 `json:"note"`
	Orders     []SessionOrderResponse `json:"orders"`
	Events     []SessionEventResponse `json:"events,omitempty"`
	ServerTime time.Time              `json:"server_time"`
}

type StationResponse struct {
	Id           uuid.UUID `json:"id"`
	Code         string    `json:"code"`
	Name         string    `json:"name"`
	Kind         string    `json:"kind"`
	ConsoleType  string    `json:"console_type"`
	RatePlanId   uuid.UUID `json:"rate_plan_id"`
	RatePlanName string    `json:"rate_plan_name"`
	// PricePerHour = harga yang berlaku sekarang; BasePricePerHour = harga dasar.
	PricePerHour     int64            `json:"price_per_hour"`
	BasePricePerHour int64            `json:"base_price_per_hour"`
	ActiveRateName   string           `json:"active_rate_name"`
	NextBooking      *BookingBrief    `json:"next_booking"`
	SortOrder        int              `json:"sort_order"`
	IsActive         bool             `json:"is_active"`
	Note             string           `json:"note"`
	IotEnabled       bool             `json:"iot_enabled"`
	IotProvider      string           `json:"iot_provider"`
	IotEndpoint      string           `json:"iot_endpoint"`
	IotDeviceId      string           `json:"iot_device_id"`
	IotTokenSet      bool             `json:"iot_token_set"`
	IotAutoOn        bool             `json:"iot_auto_on"`
	IotAutoOff       bool             `json:"iot_auto_off"`
	IotOffDelaySec   int              `json:"iot_off_delay_sec"`
	Status           string           `json:"status"`
	Device           *DeviceBrief     `json:"device"`
	Session          *SessionResponse `json:"session"`
	ServerTime       time.Time        `json:"server_time"`
	// Transaction: hanya pada jawaban mulai / tambah waktu / bayar yang
	// sekaligus menerima pembayaran (untuk struk).
	Transaction *TransactionResponse `json:"transaction,omitempty"`
}

type StationPowerResponse struct {
	StationId   uuid.UUID `json:"station_id"`
	StationCode string    `json:"station_code"`
	Action      string    `json:"action"`
	Provider    string    `json:"provider"`
	TvNotified  bool      `json:"tv_notified"`
}

type DeviceResponse struct {
	Id          uuid.UUID           `json:"id"`
	Kind        string              `json:"kind"`
	Specs       DeviceSpecsResponse `json:"specs"`
	Name        string              `json:"name"`
	PairCode    *string             `json:"pair_code"`
	StationId   *uuid.UUID          `json:"station_id"`
	StationName string              `json:"station_name"`
	Model       string              `json:"model"`
	AppVersion  string              `json:"app_version"`
	IpAddress   string              `json:"ip_address"`
	HdmiInputs  []HdmiInputResponse `json:"hdmi_inputs"`
	HdmiInputId string              `json:"hdmi_input_id"`
	TvControl   TvControlResponse   `json:"tv_control"`
	Online      bool                `json:"online"`
	LastSeenAt  *time.Time          `json:"last_seen_at"`
	PairedAt    *time.Time          `json:"paired_at"`
	CreatedAt   time.Time           `json:"created_at"`
}

type DeviceSpecsResponse struct {
	Hostname string  `json:"hostname"`
	Os       string  `json:"os"`
	Cpu      string  `json:"cpu"`
	RamGb    float64 `json:"ram_gb"`
	Gpu      string  `json:"gpu"`
	Mac      string  `json:"mac"`
}

// TvControlResponse untuk kasir: token tidak pernah dikirim balik.
type TvControlResponse struct {
	entity.TvControl
	TokenSet bool `json:"token_set"`
}

// TvControlResult: jawaban aplikasi TV atas satu perintah.
type TvControlResult struct {
	Ok      bool            `json:"ok"`
	Message string          `json:"message"`
	Code    string          `json:"code,omitempty"`
	Devices []TvFoundDevice `json:"devices,omitempty"`
}

type TvFoundDevice struct {
	Host string `json:"host"`
	Name string `json:"name"`
}

type HdmiInputResponse struct {
	Id    string `json:"id"`
	Label string `json:"label"`
}

type DeviceRegisterResponse struct {
	DeviceId uuid.UUID `json:"device_id"`
	Token    string    `json:"token"`
	PairCode string    `json:"pair_code"`
}

// DeviceStateResponse adalah semua yang perlu ditampilkan layar TV.
type DeviceStateResponse struct {
	DeviceId   uuid.UUID `json:"device_id"`
	DeviceKind string    `json:"device_kind"`
	// PcOfflineGraceMinutes: hanya bermakna untuk PC warnet (lihat API.md).
	PcOfflineGraceMinutes int                `json:"pc_offline_grace_minutes"`
	DeviceName            string             `json:"device_name"`
	Paired                bool               `json:"paired"`
	PairCode              *string            `json:"pair_code"`
	BusinessName          string             `json:"business_name"`
	IdleMessage           string             `json:"idle_message"`
	WarnBeforeMinutes     int                `json:"warn_before_minutes"`
	HdmiInputId           string             `json:"hdmi_input_id"`
	TvControl             entity.TvControl   `json:"tv_control"`
	Station               *StationResponse   `json:"station"`
	Packages              []PackageResponse  `json:"packages"`
	Products              []ProductResponse  `json:"products"`
	TvBackground          DeviceTvBackground `json:"tv_background"`
	ServerTime            time.Time          `json:"server_time"`
}

type DeviceCallResponse struct {
	Id          uuid.UUID  `json:"id"`
	DeviceId    *uuid.UUID `json:"device_id"`
	StationId   *uuid.UUID `json:"station_id"`
	StationName string     `json:"station_name"`
	Source      string     `json:"source"`
	Kind        string     `json:"kind"`
	Message     string     `json:"message"`
	Items       []CallItem `json:"items"`
	PackageId   *uuid.UUID `json:"package_id"`
	PackageName string     `json:"package_name"`
	Actionable  bool       `json:"actionable"`
	Status      string     `json:"status"`
	HandledBy   string     `json:"handled_by"`
	CreatedAt   time.Time  `json:"created_at"`
	HandledAt   *time.Time `json:"handled_at"`
}

type TransactionItemResponse struct {
	Id        uuid.UUID  `json:"id"`
	Kind      string     `json:"kind"`
	ProductId *uuid.UUID `json:"product_id"`
	Name      string     `json:"name"`
	Qty       int        `json:"qty"`
	Price     int64      `json:"price"`
	Subtotal  int64      `json:"subtotal"`
}

type TransactionResponse struct {
	Id            uuid.UUID  `json:"id"`
	Number        string     `json:"number"`
	SessionId     *uuid.UUID `json:"session_id"`
	StationName   string     `json:"station_name"`
	CustomerName  string     `json:"customer_name"`
	RentalAmount  int64      `json:"rental_amount"`
	FnbAmount     int64      `json:"fnb_amount"`
	Discount      int64      `json:"discount"`
	Tax           int64      `json:"tax"`
	Total         int64      `json:"total"`
	Paid          int64      `json:"paid"`
	ChangeAmount  int64      `json:"change_amount"`
	PaymentMethod string     `json:"payment_method"`
	PlaySeconds   int64      `json:"play_seconds"`
	Status        string     `json:"status"`
	Note          string     `json:"note"`
	CashierName   string     `json:"cashier_name"`
	MemberId      *uuid.UUID `json:"member_id"`
	MemberName    string     `json:"member_name"`
	MemberBalance *int64     `json:"member_balance,omitempty"`
	MemberPoints  *int64     `json:"member_points,omitempty"`
	// MemberTimeMinutes: saldo waktu member setelah membeli (hanya di respons beli).
	MemberTimeMinutes *int `json:"member_time_minutes,omitempty"`
	// BoughtMinutes: menit saldo waktu member yang dibeli di transaksi ini.
	BoughtMinutes  int                       `json:"bought_minutes"`
	PointsEarned   int64                     `json:"points_earned"`
	PointsRedeemed int64                     `json:"points_redeemed"`
	PointsDiscount int64                     `json:"points_discount"`
	CreatedAt      time.Time                 `json:"created_at"`
	VoidedAt       *time.Time                `json:"voided_at"`
	Items          []TransactionItemResponse `json:"items,omitempty"`
}

type TransactionSummary struct {
	Count  int64 `json:"count"`
	Total  int64 `json:"total"`
	Rental int64 `json:"rental"`
	Fnb    int64 `json:"fnb"`
}

// ── Dashboard & laporan ─────────────────────────────────────────────────────

type SeriesPoint struct {
	Label    string `json:"label"`
	Revenue  int64  `json:"revenue"`
	Sessions int64  `json:"sessions"`
}

type NamedValue struct {
	Name    string `json:"name"`
	Value   int64  `json:"value"`
	Count   int64  `json:"count"`
	Seconds int64  `json:"seconds"`
}

type DashboardResponse struct {
	RevenueToday      int64                  `json:"revenue_today"`
	RevenueYesterday  int64                  `json:"revenue_yesterday"`
	RentalToday       int64                  `json:"rental_today"`
	FnbToday          int64                  `json:"fnb_today"`
	TransactionsToday int64                  `json:"transactions_today"`
	SessionsToday     int64                  `json:"sessions_today"`
	PlaySecondsToday  int64                  `json:"play_seconds_today"`
	AvgTicketToday    int64                  `json:"avg_ticket_today"`
	StationsTotal     int                    `json:"stations_total"`
	StationsBusy      int                    `json:"stations_busy"`
	StationsEnded     int                    `json:"stations_ended"`
	DevicesOnline     int                    `json:"devices_online"`
	DevicesTotal      int                    `json:"devices_total"`
	OpenCalls         int64                  `json:"open_calls"`
	Last7Days         []SeriesPoint          `json:"last_7_days"`
	HourlyToday       []SeriesPoint          `json:"hourly_today"`
	TopProducts       []NamedValue           `json:"top_products"`
	ConsoleUsage      []NamedValue           `json:"console_usage"`
	RecentEvents      []SessionEventResponse `json:"recent_events"`
	ServerTime        time.Time              `json:"server_time"`
}

type ReportResponse struct {
	From            string        `json:"from"`
	To              string        `json:"to"`
	Revenue         int64         `json:"revenue"`
	Rental          int64         `json:"rental"`
	Fnb             int64         `json:"fnb"`
	Discount        int64         `json:"discount"`
	Transactions    int64         `json:"transactions"`
	Sessions        int64         `json:"sessions"`
	PlaySeconds     int64         `json:"play_seconds"`
	AvgSessionSecs  int64         `json:"avg_session_seconds"`
	AvgTicket       int64         `json:"avg_ticket"`
	Voided          int64         `json:"voided"`
	Topups          int64         `json:"topups"`
	BalanceUsed     int64         `json:"balance_used"`
	Daily           []SeriesPoint `json:"daily"`
	Hourly          []SeriesPoint `json:"hourly"`
	ByStation       []NamedValue  `json:"by_station"`
	ByConsole       []NamedValue  `json:"by_console"`
	ByPaymentMethod []NamedValue  `json:"by_payment_method"`
	TopProducts     []NamedValue  `json:"top_products"`
	ByCashier       []NamedValue  `json:"by_cashier"`
}

type CallItem struct {
	ProductId uuid.UUID `json:"product_id"`
	Name      string    `json:"name"`
	Qty       int       `json:"qty"`
	Price     int64     `json:"price"`
}

type ShiftResponse struct {
	Id           uuid.UUID        `json:"id"`
	UserName     string           `json:"user_name"`
	Status       string           `json:"status"`
	OpeningCash  int64            `json:"opening_cash"`
	ClosingCash  *int64           `json:"closing_cash"`
	ExpectedCash int64            `json:"expected_cash"`
	Difference   *int64           `json:"difference"`
	CashSales    int64            `json:"cash_sales"`
	NonCashSales int64            `json:"non_cash_sales"`
	Transactions int              `json:"transactions"`
	Voided       int              `json:"voided"`
	TopupCash    int64            `json:"topup_cash"`
	TopupNonCash int64            `json:"topup_non_cash"`
	ByMethod     map[string]int64 `json:"by_method"`
	Note         string           `json:"note"`
	ClosedBy     string           `json:"closed_by"`
	OpenedAt     time.Time        `json:"opened_at"`
	ClosedAt     *time.Time       `json:"closed_at"`
}

type BookingBrief struct {
	Id              uuid.UUID `json:"id"`
	CustomerName    string    `json:"customer_name"`
	StartAt         time.Time `json:"start_at"`
	EndAt           time.Time `json:"end_at"`
	DurationMinutes int       `json:"duration_minutes"`
}

type BookingResponse struct {
	Id              uuid.UUID  `json:"id"`
	StationId       uuid.UUID  `json:"station_id"`
	StationName     string     `json:"station_name"`
	MemberId        *uuid.UUID `json:"member_id"`
	CustomerName    string     `json:"customer_name"`
	Phone           string     `json:"phone"`
	StartAt         time.Time  `json:"start_at"`
	EndAt           time.Time  `json:"end_at"`
	DurationMinutes int        `json:"duration_minutes"`
	PackageId       *uuid.UUID `json:"package_id"`
	PackageName     string     `json:"package_name"`
	Status          string     `json:"status"`
	SessionId       *uuid.UUID `json:"session_id"`
	Note            string     `json:"note"`
	CreatedBy       string     `json:"created_by"`
	CreatedAt       time.Time  `json:"created_at"`
}

type RateRuleResponse struct {
	Id           uuid.UUID `json:"id"`
	RatePlanId   uuid.UUID `json:"rate_plan_id"`
	Name         string    `json:"name"`
	Days         []int32   `json:"days"`
	StartMinute  int       `json:"start_minute"`
	EndMinute    int       `json:"end_minute"`
	PricePerHour int64     `json:"price_per_hour"`
	IsActive     bool      `json:"is_active"`
}

type MemberResponse struct {
	Id            uuid.UUID `json:"id"`
	Code          string    `json:"code"`
	Name          string    `json:"name"`
	Phone         string    `json:"phone"`
	Balance       int64     `json:"balance"`
	LoyaltyPoints int64     `json:"loyalty_points"`
	// TimeMinutes: sisa saldo waktu main.
	TimeMinutes int        `json:"time_minutes"`
	Note        string     `json:"note"`
	IsActive    bool       `json:"is_active"`
	Visits      int64      `json:"visits"`
	TotalSpent  int64      `json:"total_spent"`
	LastVisit   *time.Time `json:"last_visit"`
	CreatedAt   time.Time  `json:"created_at"`
}

type MemberPointLedgerResponse struct {
	Id            uuid.UUID  `json:"id"`
	TransactionId *uuid.UUID `json:"transaction_id"`
	Delta         int64      `json:"delta"`
	BalanceAfter  int64      `json:"balance_after"`
	Kind          string     `json:"kind"`
	Note          string     `json:"note"`
	UserName      string     `json:"user_name"`
	CreatedAt     time.Time  `json:"created_at"`
}

type RedeemPointsResponse struct {
	MemberId     uuid.UUID `json:"member_id"`
	Mode         string    `json:"mode"`
	PointsUsed   int64     `json:"points_used"`
	ValueRp      int64     `json:"value_rp"`
	PointsAfter  int64     `json:"points_after"`
	BalanceAfter int64     `json:"balance_after"`
	VoucherCode  string    `json:"voucher_code,omitempty"`
}

type MemberLedgerResponse struct {
	Id            uuid.UUID  `json:"id"`
	Type          string     `json:"type"`
	Amount        int64      `json:"amount"`
	Bonus         int64      `json:"bonus"`
	BalanceAfter  int64      `json:"balance_after"`
	PaymentMethod string     `json:"payment_method"`
	Paid          int64      `json:"paid"`
	TransactionId *uuid.UUID `json:"transaction_id"`
	Note          string     `json:"note"`
	UserName      string     `json:"user_name"`
	CreatedAt     time.Time  `json:"created_at"`
}

type MemberDetailResponse struct {
	MemberResponse
	Ledger     []MemberLedgerResponse     `json:"ledger"`
	TimeLedger []MemberTimeLedgerResponse `json:"time_ledger"`
}

type MemberTimeLedgerResponse struct {
	Id            uuid.UUID  `json:"id"`
	Kind          string     `json:"kind"`
	DeltaMinutes  int        `json:"delta_minutes"`
	BalanceAfter  int        `json:"balance_after"`
	TransactionId *uuid.UUID `json:"transaction_id"`
	SessionId     *uuid.UUID `json:"session_id"`
	Note          string     `json:"note"`
	UserName      string     `json:"user_name"`
	CreatedAt     time.Time  `json:"created_at"`
}

// ── Admin Sissi (lintas rental) ─────────────────────────────────────────

type AdminTenantOwner struct {
	Name     string `json:"name"`
	Username string `json:"username"`
	// Phone: HP/WhatsApp saat mendaftar (atau HP di pengaturan rental).
	Phone string `json:"phone"`
}

type AdminTenantCounts struct {
	Stations int `json:"stations"`
	// Devices: TV yang sudah dipasangkan ke rental ini.
	Devices int `json:"devices"`
	Users   int `json:"users"`
}

type AdminTenantActivity struct {
	LastSessionAt *time.Time `json:"last_session_at"`
	LastLoginAt   *time.Time `json:"last_login_at"`
	Sessions30d   int        `json:"sessions_30d"`
	Revenue30d    int64      `json:"revenue_30d"`
}

// AdminTenantResponse: satu rental di halaman Admin Sissi.
type AdminTenantResponse struct {
	Id           uuid.UUID  `json:"id"`
	Name         string     `json:"name"`
	Status       string     `json:"status"`
	TrialEndsAt  *time.Time `json:"trial_ends_at"`
	DaysLeft     *int       `json:"days_left"`
	TrialExpired bool       `json:"trial_expired"`
	PaidUntil    *time.Time `json:"paid_until"`
	Plan         string     `json:"plan"`
	// Access: trial · trial_expired · active · subscription_expired · suspended.
	Access string `json:"access"`
	// EndsAt: akhir akses saat ini (akhir trial / akhir langganan), null bila tidak ada.
	EndsAt *time.Time `json:"ends_at"`
	// IsOwn: rental akun Admin Sissi yang sedang login (tidak bisa
	// dinonaktifkan).
	IsOwn     bool                `json:"is_own"`
	CreatedAt time.Time           `json:"created_at"`
	UpdatedAt time.Time           `json:"updated_at"`
	Owner     AdminTenantOwner    `json:"owner"`
	Counts    AdminTenantCounts   `json:"counts"`
	Activity  AdminTenantActivity `json:"activity"`
}

// AdminTenantSummary: jumlah rental per status. trial = masa uji coba yang
// masih berjalan; trial_expired = trial yang sudah lewat tanggalnya.
type AdminTenantSummary struct {
	Total        int `json:"total"`
	Trial        int `json:"trial"`
	TrialExpired int `json:"trial_expired"`
	// Active: akses aktif (termasuk tanpa langganan berbatas); Subscribed:
	// aktif dengan langganan yang masih berjalan.
	Active              int `json:"active"`
	Subscribed          int `json:"subscribed"`
	SubscriptionExpired int `json:"subscription_expired"`
	Suspended           int `json:"suspended"`
}

type AdminTenantListResponse struct {
	Items   []AdminTenantResponse `json:"items"`
	Summary AdminTenantSummary    `json:"summary"`
}

type AdminTenantToday struct {
	Transactions int   `json:"transactions"`
	Revenue      int64 `json:"revenue"`
}

type AdminTenantDetailResponse struct {
	AdminTenantResponse
	Today    AdminTenantToday    `json:"today"`
	Users    []UserResponse      `json:"users"`
	Stations []AdminStationBrief `json:"stations"`
	Devices  []AdminDeviceBrief  `json:"devices"`
}

// AdminStationBrief: stasiun rental (hanya baca). Status: idle · running ·
// paused · ended · maintenance.
type AdminStationBrief struct {
	Id          uuid.UUID `json:"id"`
	Code        string    `json:"code"`
	Name        string    `json:"name"`
	ConsoleType string    `json:"console_type"`
	Status      string    `json:"status"`
	IsActive    bool      `json:"is_active"`
}

// AdminDeviceBrief: TV rental (hanya baca).
type AdminDeviceBrief struct {
	Id          uuid.UUID  `json:"id"`
	Name        string     `json:"name"`
	Model       string     `json:"model"`
	AppVersion  string     `json:"app_version"`
	Online      bool       `json:"online"`
	LastSeenAt  *time.Time `json:"last_seen_at"`
	StationName string     `json:"station_name"`
}

// ── Beranda Admin Sissi ─────────────────────────────────────────────────

type AdminSales struct {
	Transactions int   `json:"transactions"`
	Revenue      int64 `json:"revenue"`
}

type AdminSubscriptionTotals struct {
	Payments int   `json:"payments"`
	Amount   int64 `json:"amount"`
}

type AdminDayCount struct {
	Date  string `json:"date"`
	Count int    `json:"count"`
}

type AdminDashboardResponse struct {
	Summary           AdminTenantSummary      `json:"summary"`
	DevicesOnline     int                     `json:"devices_online"`
	Today             AdminSales              `json:"today"`
	Last30d           AdminSales              `json:"last_30d"`
	SubscriptionMonth AdminSubscriptionTotals `json:"subscription_month"`
	Signups           []AdminDayCount         `json:"signups"`
	Expiring          []AdminTenantResponse   `json:"expiring"`
	Recent            []AdminTenantResponse   `json:"recent"`
}

// ── Langganan ───────────────────────────────────────────────────────────

type SubscriptionPaymentResponse struct {
	Id          uuid.UUID `json:"id"`
	TenantId    uuid.UUID `json:"tenant_id"`
	Amount      int64     `json:"amount"`
	Months      int       `json:"months"`
	Plan        string    `json:"plan"`
	Method      string    `json:"method"`
	PaidAt      time.Time `json:"paid_at"`
	Note        string    `json:"note"`
	PeriodStart time.Time `json:"period_start"`
	PeriodEnd   time.Time `json:"period_end"`
	RecordedBy  string    `json:"recorded_by"`
	CreatedAt   time.Time `json:"created_at"`
}

type AdminPaymentResult struct {
	Payment *SubscriptionPaymentResponse `json:"payment,omitempty"`
	Tenant  AdminTenantResponse          `json:"tenant"`
}

// ── Bantuan pemilik ─────────────────────────────────────────────────────

// TempPasswordResponse: password sementara — hanya dikirim SEKALI di
// respons ini, tidak pernah disimpan atau dicatat.
type TempPasswordResponse struct {
	User     any    `json:"user"`
	Password string `json:"password"`
}

type TenantNoteResponse struct {
	Id        uuid.UUID `json:"id"`
	TenantId  uuid.UUID `json:"tenant_id"`
	Body      string    `json:"body"`
	Author    string    `json:"author"`
	CreatedAt time.Time `json:"created_at"`
}

// ── Pengumuman & pengaturan platform ────────────────────────────────────

// AnnouncementResponse: pengumuman untuk aplikasi rental.
type AnnouncementResponse struct {
	Id       uuid.UUID  `json:"id"`
	Title    string     `json:"title"`
	Body     string     `json:"body"`
	Level    string     `json:"level"`
	StartsAt time.Time  `json:"starts_at"`
	EndsAt   *time.Time `json:"ends_at"`
}

// AdminAnnouncementResponse: pengumuman di halaman admin. State: active ·
// scheduled · ended · inactive.
type AdminAnnouncementResponse struct {
	AnnouncementResponse
	IsActive  bool      `json:"is_active"`
	State     string    `json:"state"`
	CreatedBy string    `json:"created_by"`
	CreatedAt time.Time `json:"created_at"`
	UpdatedAt time.Time `json:"updated_at"`
}

type PlatformSettingsResponse struct {
	TrialDays       int    `json:"trial_days"`
	ContactWhatsapp string `json:"contact_whatsapp"`
	ContactEmail    string `json:"contact_email"`
	PricingNote     string `json:"pricing_note"`
	ShowPricing     bool   `json:"show_pricing"`
	EnforceExpiry   bool   `json:"enforce_expiry"`
	// EnforceEnvOverride: env TRIAL_ENFORCE=true di server memaksa pemblokiran
	// menyala apa pun nilai enforce_expiry.
	EnforceEnvOverride bool       `json:"enforce_env_override"`
	UpdatedAt          *time.Time `json:"updated_at"`
	UpdatedBy          string     `json:"updated_by"`
}

// PublicConfigResponse: GET /public/config (tanpa login) untuk halaman depan.
type PublicConfigResponse struct {
	ContactWhatsapp string `json:"contact_whatsapp"`
	// WhatsappUrl: https://wa.me/62… ('' bila nomor kosong).
	WhatsappUrl  string `json:"whatsapp_url"`
	ContactEmail string `json:"contact_email"`
	PricingNote  string `json:"pricing_note"`
	ShowPricing  bool   `json:"show_pricing"`
	TrialDays    int    `json:"trial_days"`
}

// ── Tim admin & log ─────────────────────────────────────────────────────

type AdminTeamMemberResponse struct {
	Id                 uuid.UUID  `json:"id"`
	Name               string     `json:"name"`
	Username           string     `json:"username"`
	IsActive           bool       `json:"is_active"`
	LastLoginAt        *time.Time `json:"last_login_at"`
	CreatedAt          time.Time  `json:"created_at"`
	MustChangePassword bool       `json:"must_change_password"`
	IsSelf             bool       `json:"is_self"`
}

type AuditEntryResponse struct {
	Id         uuid.UUID  `json:"id"`
	ActorId    *uuid.UUID `json:"actor_id"`
	ActorName  string     `json:"actor_name"`
	Action     string     `json:"action"`
	TenantId   *uuid.UUID `json:"tenant_id"`
	TenantName string     `json:"tenant_name"`
	Target     string     `json:"target"`
	Detail     any        `json:"detail"`
	CreatedAt  time.Time  `json:"created_at"`
}

// OutageResponse: kejadian server mati yang menjeda sesi berjalan.
type OutageResponse struct {
	Id         uuid.UUID               `json:"id"`
	StartedAt  time.Time               `json:"started_at"`
	EndedAt    time.Time               `json:"ended_at"`
	Minutes    int                     `json:"minutes"`
	Status     string                  `json:"status"`
	ResolvedBy string                  `json:"resolved_by"`
	ResolvedAt *time.Time              `json:"resolved_at"`
	HeldCount  int                     `json:"held_count"`
	Sessions   []OutageSessionResponse `json:"sessions"`
}

type OutageSessionResponse struct {
	SessionId    uuid.UUID `json:"session_id"`
	StationId    uuid.UUID `json:"station_id"`
	StationName  string    `json:"station_name"`
	BillingMode  string    `json:"billing_mode"`
	CustomerName string    `json:"customer_name"`
	// Held: masih dijeda otomatis (belum dilanjutkan kasir satu per satu).
	Held bool `json:"held"`
}

// ── Halaman Publik & QR Meja ─────────────────────────────────────────────────

type PublicRentalInfo struct {
	Slug         string `json:"slug"`
	BusinessName string `json:"business_name"`
	Address      string `json:"address"`
	Phone        string `json:"phone"`
}

type PublicStationAvailability struct {
	Id               uuid.UUID     `json:"id"`
	Code             string        `json:"code"`
	Name             string        `json:"name"`
	Kind             string        `json:"kind"`
	ConsoleType      string        `json:"console_type"`
	Status           string        `json:"status"`
	PricePerHour     int64         `json:"price_per_hour"`
	BasePricePerHour int64         `json:"base_price_per_hour"`
	ActiveRateName   string        `json:"active_rate_name"`
	EstimatedEndAt   *time.Time    `json:"estimated_end_at"`
	RemainingSeconds *int64        `json:"remaining_seconds"`
	NextBooking      *BookingBrief `json:"next_booking"`
}

type PublicOverviewResponse struct {
	Rental     PublicRentalInfo            `json:"rental"`
	Stations   []PublicStationAvailability `json:"stations"`
	Packages   []PackageResponse           `json:"packages"`
	RatePlans  []RatePlanResponse          `json:"rate_plans"`
	Products   []ProductResponse           `json:"products"`
	ServerTime time.Time                   `json:"server_time"`
}

type PublicTableSession struct {
	Status           string                 `json:"status"`
	BillingMode      string                 `json:"billing_mode"`
	PackageName      string                 `json:"package_name"`
	StartedAt        time.Time              `json:"started_at"`
	EndsAt           *time.Time             `json:"ends_at"`
	PlayedSeconds    int64                  `json:"played_seconds"`
	RemainingSeconds *int64                 `json:"remaining_seconds"`
	RentalAmount     int64                  `json:"rental_amount"`
	FnbAmount        int64                  `json:"fnb_amount"`
	TotalAmount      int64                  `json:"total_amount"`
	Orders           []SessionOrderResponse `json:"orders"`
	ServerTime       time.Time              `json:"server_time"`
}

type PublicTableResponse struct {
	Rental     PublicRentalInfo          `json:"rental"`
	Station    PublicStationAvailability `json:"station"`
	Session    *PublicTableSession       `json:"session"`
	Products   []ProductResponse         `json:"products"`
	Packages   []PackageResponse         `json:"packages"`
	ServerTime time.Time                 `json:"server_time"`
}

// ── Multi-Cabang Pemilik ─────────────────────────────────────────────────────

type BranchSummaryItem struct {
	TenantId          uuid.UUID `json:"tenant_id"`
	Name              string    `json:"name"`
	Slug              string    `json:"slug"`
	Status            string    `json:"status"`
	IsCurrent         bool      `json:"is_current"`
	StationsTotal     int       `json:"stations_total"`
	StationsBusy      int       `json:"stations_busy"`
	StationsEnded     int       `json:"stations_ended"`
	OccupancyPercent  int       `json:"occupancy_percent"`
	SessionsToday     int64     `json:"sessions_today"`
	RevenueToday      int64     `json:"revenue_today"`
	TransactionsToday int64     `json:"transactions_today"`
	Revenue30d        int64     `json:"revenue_30d"`
	Sessions30d       int64     `json:"sessions_30d"`
}

type BranchesSummaryResponse struct {
	GroupName     string              `json:"group_name"`
	TotalBranches int                 `json:"total_branches"`
	StationsTotal int                 `json:"stations_total"`
	StationsBusy  int                 `json:"stations_busy"`
	SessionsToday int64               `json:"sessions_today"`
	RevenueToday  int64               `json:"revenue_today"`
	Revenue30d    int64               `json:"revenue_30d"`
	Branches      []BranchSummaryItem `json:"branches"`
	ServerTime    time.Time           `json:"server_time"`
}

// MonthRecap: angka satu bulan di rekap bulanan.
type MonthRecap struct {
	Month        int    `json:"month"`
	Label        string `json:"label"`
	Revenue      int64  `json:"revenue"`
	Rental       int64  `json:"rental"`
	Fnb          int64  `json:"fnb"`
	Discount     int64  `json:"discount"`
	Transactions int64  `json:"transactions"`
	Sessions     int64  `json:"sessions"`
	PlaySeconds  int64  `json:"play_seconds"`
	Voided       int64  `json:"voided"`
	Topups       int64  `json:"topups"`
	BalanceUsed  int64  `json:"balance_used"`
	// CashIn: uang masuk = pendapatan − dibayar pakai saldo + isi ulang saldo.
	CashIn    int64 `json:"cash_in"`
	AvgTicket int64 `json:"avg_ticket"`
}

type MonthlyRecapResponse struct {
	Year   int          `json:"year"`
	Months []MonthRecap `json:"months"`
	Total  MonthRecap   `json:"total"`
}
