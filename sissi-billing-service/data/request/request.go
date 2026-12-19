package request

import (
	"time"

	"sissi-billing/entity"

	"github.com/google/uuid"
)

type LoginRequest struct {
	Username string `json:"username" binding:"required"`
	Password string `json:"password" binding:"required"`
}

// RegisterRequest: pendaftaran rental baru. Validasi (dengan pesan yang
// jelas) dilakukan di AuthService.Register.
type RegisterRequest struct {
	BusinessName string `json:"business_name"`
	Name         string `json:"name"`
	Email        string `json:"email"`
	Phone        string `json:"phone"`
	Password     string `json:"password"`
}

type UserRequest struct {
	Name     string `json:"name" binding:"required"`
	Username string `json:"username" binding:"required"`
	// Kosong saat ubah = password tidak diganti.
	Password string `json:"password"`
	Role     string `json:"role" binding:"required,oneof=owner kasir"`
	IsActive *bool  `json:"is_active"`
	// StationScope: all · console · pc. Kosong = all (saat ubah: tidak diubah).
	StationScope string `json:"station_scope" binding:"omitempty,oneof=all console pc"`
}

type ChangePasswordRequest struct {
	OldPassword string `json:"old_password" binding:"required"`
	NewPassword string `json:"new_password" binding:"required,min=6"`
}

type SettingRequest struct {
	BusinessName      string  `json:"business_name" binding:"required"`
	Address           string  `json:"address"`
	Phone             string  `json:"phone"`
	WarnBeforeMinutes int     `json:"warn_before_minutes" binding:"min=0,max=60"`
	TaxPercent        float64 `json:"tax_percent" binding:"min=0,max=100"`
	ReceiptFooter     string  `json:"receipt_footer"`
	IdleMessage       string  `json:"idle_message"`
	// 0 = pakai default 15 menit.
	BookingHoldMinutes int `json:"booking_hold_minutes" binding:"min=0,max=240"`
	// Lama PC warnet tetap terbuka (sesi argo) saat koneksi putus. nil = tidak diubah.
	PcOfflineGraceMinutes *int   `json:"pc_offline_grace_minutes" binding:"omitempty,min=0,max=240"`
	LoyaltyEnabled        *bool  `json:"loyalty_enabled"`
	LoyaltyEarnPerRp      *int64 `json:"loyalty_earn_per_rp" binding:"omitempty,min=0"`
	LoyaltyPointValueRp   *int64 `json:"loyalty_point_value_rp" binding:"omitempty,min=0"`
	// Billing PlayStation / PC warnet menyala. nil = tidak diubah.
	EnableConsole *bool `json:"enable_console"`
	EnablePc      *bool `json:"enable_pc"`
	// Paket dibayar di muka di kasir. nil = tidak diubah.
	PrepayPackages *bool `json:"prepay_packages"`
}

type RatePlanRequest struct {
	Name            string `json:"name" binding:"required"`
	ConsoleType     string `json:"console_type" binding:"required"`
	PricePerHour    int64  `json:"price_per_hour" binding:"min=0"`
	MinMinutes      int    `json:"min_minutes" binding:"min=0"`
	RoundingMinutes int    `json:"rounding_minutes" binding:"min=0"`
	IsActive        *bool  `json:"is_active"`
}

type PackageItemRequest struct {
	ProductId uuid.UUID `json:"product_id" binding:"required"`
	Qty       int       `json:"qty" binding:"required,min=1"`
}

type PackageRequest struct {
	Name            string               `json:"name" binding:"required"`
	ConsoleType     string               `json:"console_type"`
	DurationMinutes int                  `json:"duration_minutes" binding:"required,min=1"`
	Price           int64                `json:"price" binding:"min=0"`
	IsActive        *bool                `json:"is_active"`
	Items           []PackageItemRequest `json:"items" binding:"omitempty,max=20,dive"`
	// AvailableDays: nil = tidak diubah, kosong = selalu berlaku.
	AvailableDays  *[]int32 `json:"available_days" binding:"omitempty,max=7,dive,min=1,max=7"`
	AvailableStart int      `json:"available_start" binding:"min=0,max=1439"`
	AvailableEnd   int      `json:"available_end" binding:"min=0,max=1440"`
}

type StationRequest struct {
	Code string `json:"code" binding:"required"`
	Name string `json:"name" binding:"required"`
	// Kind: console (bawaan) atau pc.
	Kind           string    `json:"kind" binding:"omitempty,oneof=console pc"`
	ConsoleType    string    `json:"console_type" binding:"required"`
	RatePlanId     uuid.UUID `json:"rate_plan_id" binding:"required"`
	SortOrder      int       `json:"sort_order"`
	IsActive       *bool     `json:"is_active"`
	Note           string    `json:"note"`
	IotEnabled     *bool     `json:"iot_enabled"`
	IotProvider    string    `json:"iot_provider" binding:"omitempty,oneof=webhook tasmota esphome tuya_bridge hdmi_cec"`
	IotEndpoint    string    `json:"iot_endpoint"`
	IotDeviceId    string    `json:"iot_device_id"`
	IotToken       *string   `json:"iot_token"`
	IotAutoOn      *bool     `json:"iot_auto_on"`
	IotAutoOff     *bool     `json:"iot_auto_off"`
	IotOffDelaySec *int      `json:"iot_off_delay_sec" binding:"omitempty,min=0,max=600"`
}

type StationPowerRequest struct {
	Action string `json:"action" binding:"required,oneof=on off"`
}

type ProductRequest struct {
	Name     string `json:"name" binding:"required"`
	Category string `json:"category"`
	Price    int64  `json:"price" binding:"min=0"`
	Stock    *int   `json:"stock"`
	IsActive *bool  `json:"is_active"`
}

type StartSessionRequest struct {
	// PackageAt: waktu yang dipakai memeriksa jam berlaku paket (jam booking /
	// jam permintaan dari TV). Diisi server; kosong = sekarang.
	PackageAt   time.Time  `json:"-"`
	BillingMode string     `json:"billing_mode" binding:"required,oneof=open package"`
	PackageId   *uuid.UUID `json:"package_id"`
	// Untuk paket custom: menit bebas, harga mengikuti tarif per jam.
	Minutes      int        `json:"minutes"`
	CustomerName string     `json:"customer_name"`
	Note         string     `json:"note"`
	MemberId     *uuid.UUID `json:"member_id"`
	// UseMemberTime: main memakai saldo waktu member (billing_mode package).
	// Minutes = menit yang diambil; 0 = seluruh saldo waktu member.
	UseMemberTime bool `json:"use_member_time"`
	// Pay: bayar di muka (hanya paket / durasi). Transaksi dibuat saat
	// sesi dimulai, dan sesi selesai sendiri saat waktunya habis.
	Pay *CheckoutRequest `json:"pay"`
}

type ExtendSessionRequest struct {
	// PackageAt: waktu yang dipakai memeriksa jam berlaku paket (jam booking /
	// jam permintaan dari TV). Diisi server; kosong = sekarang.
	PackageAt time.Time  `json:"-"`
	PackageId *uuid.UUID `json:"package_id"`
	Minutes   int        `json:"minutes"`
	// UseMemberTime: tambah waktu dari saldo waktu member sesi ini
	// (Minutes 0 = seluruh saldonya).
	UseMemberTime bool `json:"use_member_time"`
	// Pay: waktu tambahan (dan pesanan yang belum dibayar) langsung dibayar.
	Pay *CheckoutRequest `json:"pay"`
}

// BuyMemberTimeRequest: member membeli saldo waktu main (paket atau menit bebas).
type BuyMemberTimeRequest struct {
	PackageId *uuid.UUID `json:"package_id"`
	// Menit & harga bebas bila tanpa paket.
	Minutes       int    `json:"minutes" binding:"min=0,max=100000"`
	Price         int64  `json:"price" binding:"min=0"`
	Discount      int64  `json:"discount" binding:"min=0"`
	PaymentMethod string `json:"payment_method" binding:"required,oneof=cash qris transfer debit balance"`
	Paid          int64  `json:"paid" binding:"min=0"`
	Note          string `json:"note"`
}

// AdjustMemberTimeRequest: koreksi saldo waktu (positif menambah, negatif mengurangi).
type AdjustMemberTimeRequest struct {
	Minutes int    `json:"minutes" binding:"required"`
	Note    string `json:"note" binding:"required"`
}

type MoveSessionRequest struct {
	StationId uuid.UUID `json:"station_id" binding:"required"`
}

type SessionOrderRequest struct {
	ProductId uuid.UUID `json:"product_id" binding:"required"`
	Qty       int       `json:"qty" binding:"required,min=1"`
}

type CheckoutRequest struct {
	Discount      int64  `json:"discount" binding:"min=0"`
	PaymentMethod string `json:"payment_method" binding:"required,oneof=cash qris transfer debit balance"`
	Paid          int64  `json:"paid" binding:"min=0"`
	Note          string `json:"note"`
	// Member pembayar (wajib untuk payment_method=balance bila sesi belum
	// terhubung ke member).
	MemberId     *uuid.UUID `json:"member_id"`
	RedeemPoints int64      `json:"redeem_points" binding:"min=0"`
}

type SaleItemRequest struct {
	ProductId uuid.UUID `json:"product_id" binding:"required"`
	Qty       int       `json:"qty" binding:"required,min=1"`
}

type SaleRequest struct {
	Items         []SaleItemRequest `json:"items" binding:"required,min=1,dive"`
	CustomerName  string            `json:"customer_name"`
	Discount      int64             `json:"discount" binding:"min=0"`
	PaymentMethod string            `json:"payment_method" binding:"required,oneof=cash qris transfer debit balance"`
	Paid          int64             `json:"paid" binding:"min=0"`
	Note          string            `json:"note"`
	MemberId      *uuid.UUID        `json:"member_id"`
	RedeemPoints  int64             `json:"redeem_points" binding:"min=0"`
}

type TransactionFilter struct {
	From   string
	To     string
	Search string
	Method string
	Status string
	Page   int
	Limit  int
}

type PairDeviceRequest struct {
	PairCode  string    `json:"pair_code" binding:"required"`
	StationId uuid.UUID `json:"station_id" binding:"required"`
	Name      string    `json:"name"`
}

type UpdateDeviceRequest struct {
	Name      string     `json:"name"`
	StationId *uuid.UUID `json:"station_id"`
	// HdmiInputId: nil = tidak diubah, "" = otomatis (HDMI pertama).
	HdmiInputId *string `json:"hdmi_input_id"`
	// TvControl: nil = tidak diubah.
	TvControl *TvControlRequest `json:"tv_control"`
}

type TvControlRequest struct {
	Mode string `json:"mode" binding:"omitempty,oneof=broadlink http cec manual"`
	Host string `json:"host" binding:"max=100"`
	// Token: nil = tetap memakai yang tersimpan, "" = dihapus.
	Token        *string                    `json:"token" binding:"omitempty,max=500"`
	PsPort       int                        `json:"ps_port" binding:"min=0,max=8"`
	StbPort      int                        `json:"stb_port" binding:"min=0,max=8"`
	PowerToggle  bool                       `json:"power_toggle"`
	WakeDelaySec int                        `json:"wake_delay_sec" binding:"min=0,max=60"`
	Commands     map[string][]entity.TvStep `json:"commands"`
}

// TvControlActionRequest: coba satu perintah, rekam tombol remote, atau cari
// alat. Control = isian yang belum disimpan; nil = yang tersimpan.
type TvControlActionRequest struct {
	Action  string            `json:"action" binding:"required,oneof=run learn discover"`
	Command string            `json:"command" binding:"omitempty,oneof=ps billing on off"`
	Control *TvControlRequest `json:"control"`
}

// TvControlResultRequest: hasil yang dilaporkan aplikasi TV.
type TvControlResultRequest struct {
	Id      string          `json:"id" binding:"max=64"`
	Ok      bool            `json:"ok"`
	Message string          `json:"message" binding:"max=300"`
	Code    string          `json:"code" binding:"max=8192"`
	Devices []TvFoundDevice `json:"devices" binding:"max=32,dive"`
}

type TvFoundDevice struct {
	Host string `json:"host" binding:"max=100"`
	Name string `json:"name" binding:"max=100"`
}

type DeviceInputsRequest struct {
	Inputs []HdmiInputRequest `json:"inputs" binding:"max=16,dive"`
}

type HdmiInputRequest struct {
	Id    string `json:"id" binding:"required,max=200"`
	Label string `json:"label" binding:"max=60"`
}

type TestHdmiInputRequest struct {
	// Kosong = input yang tersimpan untuk TV itu.
	InputId string `json:"input_id" binding:"max=200"`
}

type DeviceMessageRequest struct {
	Text string `json:"text" binding:"required,max=200"`
}

type DeviceRegisterRequest struct {
	Model      string `json:"model"`
	AppVersion string `json:"app_version"`
	// Kind: tv (bawaan, aplikasi Android TV) atau pc (aplikasi PC warnet).
	Kind  string              `json:"kind" binding:"omitempty,oneof=tv pc"`
	Specs *DeviceSpecsRequest `json:"specs"`
}

// DeviceSpecsRequest: spesifikasi yang dilaporkan aplikasi PC warnet.
type DeviceSpecsRequest struct {
	Hostname string  `json:"hostname" binding:"max=100"`
	Os       string  `json:"os" binding:"max=120"`
	Cpu      string  `json:"cpu" binding:"max=160"`
	RamGb    float64 `json:"ram_gb" binding:"min=0,max=4096"`
	Gpu      string  `json:"gpu" binding:"max=160"`
	Mac      string  `json:"mac" binding:"max=40"`
}

// PcCommandRequest: perintah jarak jauh dari kasir ke PC warnet.
type PcCommandRequest struct {
	Command string `json:"command" binding:"required,oneof=lock unlock restart shutdown logoff"`
}

type DeviceCallRequest struct {
	Kind    string `json:"kind" binding:"required,oneof=help order extend other"`
	Message string `json:"message" binding:"max=500"`
	// Isi terstruktur (opsional): item pesanan untuk kind=order, paket untuk
	// kind=extend. Bila ada, kasir bisa menyetujuinya dengan satu klik.
	Items     []SaleItemRequest `json:"items" binding:"omitempty,max=30,dive"`
	PackageId *uuid.UUID        `json:"package_id"`
}

type OpenShiftRequest struct {
	OpeningCash int64  `json:"opening_cash" binding:"min=0"`
	Note        string `json:"note"`
}

type CloseShiftRequest struct {
	ClosingCash int64  `json:"closing_cash" binding:"min=0"`
	Note        string `json:"note"`
}

type RateRuleRequest struct {
	Name         string  `json:"name" binding:"required"`
	Days         []int32 `json:"days" binding:"required,min=1,dive,min=1,max=7"`
	StartMinute  int     `json:"start_minute" binding:"min=0,max=1439"`
	EndMinute    int     `json:"end_minute" binding:"min=0,max=1440"`
	PricePerHour int64   `json:"price_per_hour" binding:"min=0"`
	IsActive     *bool   `json:"is_active"`
}

type MemberRequest struct {
	Code     string `json:"code"`
	Name     string `json:"name" binding:"required"`
	Phone    string `json:"phone"`
	Note     string `json:"note"`
	IsActive *bool  `json:"is_active"`
}

type TopupRequest struct {
	// Uang yang dibayar pelanggan.
	Amount int64 `json:"amount" binding:"required,min=1000"`
	// Saldo bonus di luar uang yang dibayar (promo isi ulang).
	Bonus         int64  `json:"bonus" binding:"min=0"`
	PaymentMethod string `json:"payment_method" binding:"required,oneof=cash qris transfer debit"`
	Note          string `json:"note"`
}

type AdjustBalanceRequest struct {
	// Positif menambah, negatif mengurangi.
	Amount int64  `json:"amount" binding:"required"`
	Note   string `json:"note" binding:"required"`
}

type BookingRequest struct {
	StationId       uuid.UUID  `json:"station_id" binding:"required"`
	MemberId        *uuid.UUID `json:"member_id"`
	CustomerName    string     `json:"customer_name"`
	Phone           string     `json:"phone"`
	StartAt         time.Time  `json:"start_at" binding:"required"`
	DurationMinutes int        `json:"duration_minutes" binding:"required,min=15,max=1440"`
	PackageId       *uuid.UUID `json:"package_id"`
	Note            string     `json:"note"`
}

// TvBackgroundRequest: PUT /settings/tv-background.
type TvBackgroundRequest struct {
	// "" = animasi bawaan, id gambar bawaan, atau "custom" = gambar upload.
	Background string `json:"background"`
	Dim        int    `json:"dim" binding:"min=0,max=80"`
	// Image: data URL gambar baru (JPG / PNG / WebP). Kosong = gambar
	// tersimpan tidak diubah.
	Image string `json:"image"`
}

type QrisRequest struct {
	// Data URL gambar QRIS (PNG / JPEG / WebP).
	Image string `json:"image" binding:"required"`
}

// AdminTenantUpdateRequest: PATCH /admin/tenants/:id. Semua kolom opsional;
// trial_ends_at dan extend_trial_days tidak boleh dikirim bersamaan.
type AdminTenantUpdateRequest struct {
	Name   *string `json:"name"`
	Status *string `json:"status"`
	// TrialEndsAt: RFC3339, mis. 2026-12-31T23:59:59+07:00.
	TrialEndsAt *time.Time `json:"trial_ends_at"`
	// ExtendTrialDays: tambah N hari dari akhir trial (atau dari sekarang
	// bila trial sudah lewat).
	ExtendTrialDays *int `json:"extend_trial_days"`
}

// AdminPaymentRequest: POST /admin/tenants/:id/payments (catat pembayaran
// langganan). Validasi di AdminService.
type AdminPaymentRequest struct {
	Amount int64  `json:"amount"`
	Months int    `json:"months"`
	Plan   string `json:"plan"`
	Method string `json:"method"`
	// PaidAt: RFC3339; kosong = sekarang.
	PaidAt *time.Time `json:"paid_at"`
	Note   string     `json:"note"`
}

// AdminUserActiveRequest: aktifkan / nonaktifkan akun (rental atau tim admin).
type AdminUserActiveRequest struct {
	IsActive *bool `json:"is_active" binding:"required"`
}

// AdminNoteRequest: catatan internal tentang rental.
type AdminNoteRequest struct {
	Body string `json:"body"`
}

// AnnouncementRequest: buat / ubah pengumuman platform.
type AnnouncementRequest struct {
	Title    string     `json:"title"`
	Body     string     `json:"body"`
	Level    string     `json:"level"`
	StartsAt *time.Time `json:"starts_at"`
	EndsAt   *time.Time `json:"ends_at"`
	IsActive *bool      `json:"is_active"`
}

// PlatformSettingsRequest: PUT /admin/settings. Kolom kosong (null) tidak diubah.
type PlatformSettingsRequest struct {
	TrialDays       *int    `json:"trial_days"`
	ContactWhatsapp *string `json:"contact_whatsapp"`
	ContactEmail    *string `json:"contact_email"`
	PricingNote     *string `json:"pricing_note"`
	ShowPricing     *bool   `json:"show_pricing"`
	EnforceExpiry   *bool   `json:"enforce_expiry"`
}

// AdminTeamRequest: tambah akun Admin Sissi (password sementara dibuat server).
type AdminTeamRequest struct {
	Name     string `json:"name"`
	Username string `json:"username"`
}

// RedeemPointsRequest: tukar poin loyalitas member ke saldo deposit atau voucher.
type RedeemPointsRequest struct {
	Points int64  `json:"points" binding:"required,min=1"`
	Mode   string `json:"mode" binding:"required,oneof=balance voucher"`
	Note   string `json:"note"`
}

// PublicBookingRequest: permintaan booking dari halaman publik /p/:slug.
type PublicBookingRequest struct {
	StationId       uuid.UUID  `json:"station_id" binding:"required"`
	CustomerName    string     `json:"customer_name" binding:"required,max=100"`
	Phone           string     `json:"phone" binding:"required,max=30"`
	StartAt         time.Time  `json:"start_at" binding:"required"`
	DurationMinutes int        `json:"duration_minutes" binding:"min=0,max=1440"`
	PackageId       *uuid.UUID `json:"package_id"`
	Note            string     `json:"note" binding:"max=300"`
}

// PublicTableOrderRequest: pesanan F&B / tambah waktu / panggil kasir via QR meja.
type PublicTableOrderRequest struct {
	Kind         string            `json:"kind" binding:"required,oneof=order extend help"`
	Items        []SaleItemRequest `json:"items" binding:"omitempty,max=30,dive"`
	PackageId    *uuid.UUID        `json:"package_id"`
	Message      string            `json:"message" binding:"max=300"`
	CustomerName string            `json:"customer_name" binding:"max=80"`
}

// LinkBranchRequest: menautkan cabang lain milik pemilik yang sama.
type LinkBranchRequest struct {
	Username  string `json:"username" binding:"required"`
	Password  string `json:"password" binding:"required"`
	GroupName string `json:"group_name" binding:"max=100"`
}
