// Bentuk data dari server Go (sissi-billing-service/data/response/response.go).
// Semua uang dalam rupiah (bilangan bulat), waktu berupa string ISO 8601.

export interface ApiEnvelope<T> {
  status: boolean
  message: string
  data: T
  pagination?: Pagination
  summary?: TransactionSummary
}

export interface Pagination {
  page: number
  limit: number
  total: number
  total_pages?: number
}

export type Role = 'owner' | 'kasir'

export interface User {
  id: string
  name: string
  username: string
  role: Role
  is_active: boolean
  last_login_at: string | null
  created_at: string
  /** Akun tim Sissi (akun aktif di tenant platform): boleh membuka /admin. */
  is_platform_admin?: boolean
  /** Login berikutnya wajib ganti password (mis. setelah direset Admin Sissi). */
  must_change_password?: boolean
  /** Stasiun yang boleh diatur: all (PS & PC) · console (PlayStation) · pc (PC warnet). Pemilik selalu all. */
  station_scope?: StationScope
}

export type StationScope = 'all' | 'console' | 'pc'

export type TenantStatus = 'trial' | 'active' | 'suspended'

/**
 * Status akses turunan (server = sumber kebenaran): trial · trial_expired ·
 * active (berlangganan / aktif) · subscription_expired · suspended.
 */
export type TenantAccess = 'trial' | 'trial_expired' | 'active' | 'subscription_expired' | 'suspended'

/** Rental pemilik akun (multi-tenant). Rental baru mulai dengan masa coba 14 hari. */
export interface Tenant {
  id: string
  name: string
  slug?: string
  status: TenantStatus
  trial_ends_at: string | null
  /** Sisa hari masa coba menurut server saat respons dibuat. */
  days_left: number | null
  /** Tenant internal tim Sissi (bukan rental): akunnya hanya memakai Admin Sissi. */
  is_platform?: boolean
  /** none = biasa · mirror = salinan read-only dari server di rental (lihat Sinkron cloud). */
  sync_mode?: 'none' | 'mirror'
  /** Langganan berlaku sampai (null = belum pernah bayar / tanpa batas). */
  paid_until?: string | null
  /** Nama paket langganan, mis. "Bulanan". */
  plan?: string
  /** Status akses turunan; tidak ada pada server lama. */
  access?: TenantAccess
}

export interface LoginResponse {
  token: string
  user: User
  must_change_password: boolean
  /** Bisa tidak ada pada server lama (sebelum multi-tenant). */
  tenant?: Tenant | null
}

/** `POST /auth/register` → sama dengan login. */
export interface RegisterRequest {
  business_name: string
  name: string
  email: string
  phone: string
  password: string
}

/** `GET /auth/me`: profil + rental. Diterima juga bentuk `{user, tenant}`. */
export type MeResponse = (User & { tenant?: Tenant | null }) | { user: User; tenant?: Tenant | null }

export interface Settings {
  business_name: string
  address: string
  phone: string
  warn_before_minutes: number
  tax_percent: number
  receipt_footer: string
  idle_message: string
  booking_hold_minutes: number
  /** Lama PC warnet tetap terbuka (sesi argo) saat koneksi ke server putus. */
  pc_offline_grace_minutes: number
  loyalty_enabled?: boolean
  loyalty_earn_per_rp?: number
  loyalty_point_value_rp?: number
  /** Billing PlayStation / PC warnet menyala (minimal salah satu). Server lama: tidak ada = menyala. */
  enable_console?: boolean
  enable_pc?: boolean
  /** Kasir meminta bayar dulu saat memulai paket (tombol paket cepat & dialog mulai). */
  prepay_packages?: boolean
  /** Gambar QRIS statis sudah di-upload (ambil lewat GET /settings/qris). */
  has_qris: boolean
  qris_updated_at: string | null
  /** Background layar TV: "" animasi bawaan, id gambar bawaan, atau "custom". */
  tv_background: string
  tv_background_dim: number
  updated_at: string
}

/** GET/PUT /settings/tv-background. */
export interface TvBackground {
  /** "" = animasi bawaan, id gambar bawaan (lihat presets), atau "custom". */
  background: string
  /** Persen lapisan gelap di atas gambar (0–80). */
  dim: number
  /** Data URL gambar upload ("" = belum ada). */
  image: string
  image_updated_at: string | null
  presets: string[]
}

export interface Qris {
  /** Data URL gambar ("" = belum ada). */
  image: string
  updated_at: string | null
}

export interface RateRule {
  id: string
  rate_plan_id: string
  name: string
  /** 1 = Senin … 7 = Minggu */
  days: number[]
  start_minute: number
  end_minute: number
  price_per_hour: number
  is_active: boolean
}

export interface RatePlan {
  id: string
  name: string
  console_type: string
  price_per_hour: number
  min_minutes: number
  rounding_minutes: number
  is_active: boolean
  station_count: number
  rules: RateRule[]
}

export interface PackageItem {
  product_id: string
  product_name: string
  product_price: number
  qty: number
}

export interface RentalPackage {
  id: string
  name: string
  console_type: string
  duration_minutes: number
  price: number
  is_active: boolean
  items?: PackageItem[]
  /** Hari boleh dimulai (1 = Senin … 7 = Minggu); kosong = selalu. */
  available_days?: number[]
  /** Menit sejak 00:00; 0 & 0 = sepanjang hari. */
  available_start?: number
  available_end?: number
  utc_offset_minutes?: number
}

export interface Product {
  id: string
  name: string
  category: string
  price: number
  stock: number | null
  is_active: boolean
  sold_today: number
}

/** console = PlayStation + Android TV · pc = PC warnet. */
export type StationKind = 'console' | 'pc'
export type DeviceKind = 'tv' | 'pc'

export interface DeviceBrief {
  id: string
  /** Tidak ada pada server lama (= tv). */
  kind?: DeviceKind
  name: string
  online: boolean
  last_seen_at: string | null
}

export interface SessionOrder {
  id: string
  product_id: string
  product_name: string
  price: number
  qty: number
  subtotal: number
  note?: string
  is_combo?: boolean
  /** Sudah masuk transaksi (dibayar di muka / bayar sebagian). */
  paid?: boolean
  created_at: string
}

export interface SessionEvent {
  id: string
  session_id: string
  station_id: string
  station_name: string
  type: string
  message: string
  user_name: string
  created_at: string
}

export type StationStatus = 'idle' | 'running' | 'paused' | 'ended' | 'maintenance'
export type BillingMode = 'open' | 'package'

/** Potret sesi pada `server_time`; hitung mundur dilakukan klien (lib/clock). */
export interface Session {
  id: string
  number: string
  station_id: string
  billing_mode: BillingMode
  status: StationStatus
  customer_name: string
  package_name: string
  price_per_hour: number
  current_price_per_hour: number
  active_rate_name: string
  member_id: string | null
  /** Menit dari saldo waktu member (sisa yang belum terpakai kembali saat dihentikan). */
  member_minutes?: number
  member_minutes_returned?: number
  min_minutes: number
  rounding_minutes: number
  booked_minutes: number
  started_at: string
  ends_at: string | null
  ended_at: string | null
  paused_at: string | null
  played_seconds: number
  remaining_seconds: number | null
  rental_amount: number
  fnb_amount: number
  total_amount: number
  /** Dibayar di muka: selesai sendiri saat waktu habis bila amount_due 0. */
  prepaid?: boolean
  /** Sewa yang sudah dibayar. */
  rental_paid?: number
  /** Bagian total_amount yang sudah dibayar dan sisanya. */
  paid_amount?: number
  amount_due?: number
  note: string
  orders: SessionOrder[] | null
  events?: SessionEvent[] | null
  server_time: string
}

export interface BookingBrief {
  id: string
  customer_name: string
  start_at: string
  end_at: string
  duration_minutes: number
}

export type IotProvider = '' | 'webhook' | 'tasmota' | 'esphome' | 'tuya_bridge' | 'hdmi_cec'

export interface Station {
  id: string
  code: string
  name: string
  /** Tidak ada pada server lama (= console). */
  kind?: StationKind
  console_type: string
  rate_plan_id: string
  rate_plan_name: string
  /** Harga yang berlaku sekarang (setelah happy hour / tarif malam). */
  price_per_hour: number
  base_price_per_hour: number
  active_rate_name: string
  next_booking: BookingBrief | null
  sort_order: number
  is_active: boolean
  note: string
  iot_enabled?: boolean
  iot_provider?: IotProvider
  iot_endpoint?: string
  iot_device_id?: string
  iot_token_set?: boolean
  iot_auto_on?: boolean
  iot_auto_off?: boolean
  iot_off_delay_sec?: number
  status: StationStatus
  device: DeviceBrief | null
  session: Session | null
  server_time: string
  /** Hanya pada jawaban mulai / tambah waktu / bayar yang sekaligus menerima pembayaran. */
  transaction?: Transaction
}

export interface StationPowerResult {
  station_id: string
  station_code: string
  action: 'on' | 'off'
  provider: string
  tv_notified: boolean
}

export interface HdmiInput {
  id: string
  label: string
}

/** '' = aplikasi di Android TV membuka input HDMI sendiri. */
export type TvControlMode = '' | 'broadlink' | 'http' | 'cec' | 'manual'
export type TvCommandName = 'ps' | 'billing' | 'on' | 'off'

export interface TvStep {
  code?: string
  method?: string
  url?: string
  body?: string
  delay_ms?: number
}

export interface TvControl {
  mode: TvControlMode
  host?: string
  token_set?: boolean
  ps_port?: number
  stb_port?: number
  power_toggle?: boolean
  wake_delay_sec?: number
  commands?: Partial<Record<TvCommandName, TvStep[]>>
}

export interface TvControlResult {
  ok: boolean
  message: string
  code?: string
  devices?: { host: string; name: string }[]
}

export interface DeviceSpecs {
  hostname: string
  os: string
  cpu: string
  ram_gb: number
  gpu: string
  mac: string
}

export type PcCommand = 'lock' | 'unlock' | 'restart' | 'shutdown' | 'logoff'

export interface Device {
  id: string
  kind?: DeviceKind
  specs?: DeviceSpecs
  name: string
  pair_code: string | null
  station_id: string | null
  station_name: string
  model: string
  app_version: string
  ip_address: string
  hdmi_inputs: HdmiInput[] | null
  hdmi_input_id: string
  /** Tidak ada pada server lama. */
  tv_control?: TvControl
  online: boolean
  last_seen_at: string | null
  paired_at: string | null
  created_at: string
}

export interface CallItem {
  product_id: string
  name: string
  qty: number
  price: number
}

export type CallKind = 'help' | 'order' | 'extend' | 'other'

export interface DeviceCall {
  id: string
  device_id: string | null
  station_id: string | null
  station_name: string
  source?: 'device' | 'qr'
  kind: CallKind
  message: string
  items: CallItem[] | null
  package_id: string | null
  package_name: string
  /** Bisa langsung dijalankan kasir lewat "Setujui". */
  actionable: boolean
  status: 'open' | 'done'
  handled_by: string
  created_at: string
  handled_at: string | null
}

export type PaymentMethod = 'cash' | 'qris' | 'transfer' | 'debit' | 'balance'

export interface TransactionItem {
  id: string
  kind: string
  product_id: string | null
  name: string
  qty: number
  price: number
  subtotal: number
}

export interface Transaction {
  id: string
  number: string
  session_id: string | null
  station_name: string
  customer_name: string
  rental_amount: number
  fnb_amount: number
  discount: number
  tax: number
  total: number
  paid: number
  change_amount: number
  payment_method: PaymentMethod
  play_seconds: number
  status: 'paid' | 'void'
  note: string
  cashier_name: string
  member_id: string | null
  member_name: string
  member_balance?: number
  member_points?: number
  points_earned?: number
  points_redeemed?: number
  points_discount?: number
  /** Saldo waktu member setelah membeli (hanya di respons beli). */
  member_time_minutes?: number
  /** Menit saldo waktu member yang dibeli di transaksi ini. */
  bought_minutes?: number
  created_at: string
  voided_at: string | null
  items?: TransactionItem[]
}

export interface TransactionSummary {
  count: number
  total: number
  rental: number
  fnb: number
}

export interface SeriesPoint {
  label: string
  revenue: number
  sessions: number
}

export interface NamedValue {
  name: string
  value: number
  count: number
  seconds: number
}

export interface Dashboard {
  revenue_today: number
  revenue_yesterday: number
  rental_today: number
  fnb_today: number
  transactions_today: number
  sessions_today: number
  play_seconds_today: number
  avg_ticket_today: number
  stations_total: number
  stations_busy: number
  stations_ended: number
  devices_online: number
  devices_total: number
  open_calls: number
  last_7_days: SeriesPoint[]
  hourly_today: SeriesPoint[]
  top_products: NamedValue[]
  console_usage: NamedValue[]
  recent_events: SessionEvent[]
  server_time: string
}

export interface Report {
  from: string
  to: string
  revenue: number
  rental: number
  fnb: number
  discount: number
  transactions: number
  sessions: number
  play_seconds: number
  avg_session_seconds: number
  avg_ticket: number
  voided: number
  topups: number
  balance_used: number
  daily: SeriesPoint[]
  hourly: SeriesPoint[]
  by_station: NamedValue[]
  by_console: NamedValue[]
  by_payment_method: NamedValue[]
  top_products: NamedValue[]
  by_cashier: NamedValue[]
}

export interface Shift {
  id: string
  user_name: string
  status: 'open' | 'closed'
  opening_cash: number
  closing_cash: number | null
  expected_cash: number
  difference: number | null
  cash_sales: number
  non_cash_sales: number
  transactions: number
  voided: number
  topup_cash: number
  topup_non_cash: number
  by_method: Record<string, number>
  note: string
  closed_by: string
  opened_at: string
  closed_at: string | null
}

export type BookingStatus = 'booked' | 'checked_in' | 'cancelled' | 'no_show'

export interface Booking {
  id: string
  station_id: string
  station_name: string
  member_id: string | null
  customer_name: string
  phone: string
  start_at: string
  end_at: string
  duration_minutes: number
  package_id: string | null
  package_name: string
  status: BookingStatus
  session_id: string | null
  note: string
  created_by: string
  created_at: string
}

export interface Member {
  id: string
  code: string
  name: string
  phone: string
  balance: number
  loyalty_points?: number
  /** Sisa saldo waktu main (menit). */
  time_minutes?: number
  note: string
  is_active: boolean
  visits: number
  total_spent: number
  last_visit: string | null
  created_at: string
}

export interface MemberPointLedger {
  id: string
  transaction_id: string | null
  delta: number
  balance_after: number
  kind: 'earn' | 'redeem' | 'adjust' | 'void_refund' | string
  note: string
  user_name: string
  created_at: string
}

export interface RedeemPointsResult {
  member_id: string
  mode: 'balance' | 'voucher'
  points_used: number
  value_rp: number
  points_after: number
  balance_after: number
  voucher_code?: string
}

export interface MemberLedger {
  id: string
  type: 'topup' | 'payment' | 'refund' | 'adjust' | string
  amount: number
  bonus: number
  balance_after: number
  payment_method: string
  paid: number
  transaction_id: string | null
  note: string
  user_name: string
  created_at: string
}

export interface MemberDetail extends Member {
  ledger: MemberLedger[] | null
  time_ledger?: MemberTimeLedger[] | null
}

// ── Admin Sissi (lintas rental) ─────────────────────────────────────────

export interface AdminTenant {
  id: string
  name: string
  status: TenantStatus
  trial_ends_at: string | null
  days_left: number | null
  trial_expired: boolean
  paid_until: string | null
  plan: string
  access: TenantAccess
  /** Akhir akses saat ini: akhir trial (trial*) atau akhir langganan (active/subscription_expired). */
  ends_at: string | null
  /** Rental akun admin yang sedang login (tidak bisa dinonaktifkan). */
  is_own: boolean
  created_at: string
  updated_at: string
  owner: { name: string; username: string; phone: string }
  counts: { stations: number; devices: number; users: number }
  activity: { last_session_at: string | null; last_login_at: string | null; sessions_30d: number; revenue_30d: number }
}

export interface AdminTenantSummary {
  total: number
  trial: number
  trial_expired: number
  /** Akses aktif (termasuk tanpa tanggal langganan). */
  active: number
  /** Aktif dengan langganan yang masih berlaku. */
  subscribed: number
  subscription_expired: number
  suspended: number
}

export interface AdminTenantList {
  items: AdminTenant[] | null
  summary: AdminTenantSummary
}

export type StationStatusLite = 'idle' | 'running' | 'paused' | 'ended' | 'maintenance'

export interface AdminStation {
  id: string
  code: string
  name: string
  console_type: string
  status: StationStatusLite
  is_active: boolean
}

export interface AdminDevice {
  id: string
  name: string
  model: string
  app_version: string
  online: boolean
  last_seen_at: string | null
  station_name: string
}

export interface AdminTenantDetail extends AdminTenant {
  today: { transactions: number; revenue: number }
  users: User[] | null
  stations: AdminStation[] | null
  devices: AdminDevice[] | null
}

/** Filter status di daftar Admin Sissi. */
export type AdminTenantFilter = '' | 'trial' | 'trial_expired' | 'active' | 'subscription_expired' | 'suspended' | 'expiring'

export interface AdminTenantUpdate {
  status?: TenantStatus
  trial_ends_at?: string
  extend_trial_days?: number
  name?: string
}

export interface AdminDashboard {
  summary: AdminTenantSummary
  devices_online: number
  today: { transactions: number; revenue: number }
  last_30d: { transactions: number; revenue: number }
  subscription_month: { payments: number; amount: number }
  signups: { date: string; count: number }[] | null
  expiring: AdminTenant[] | null
  recent: AdminTenant[] | null
}

export type SubscriptionMethod = 'cash' | 'transfer' | 'qris'

export interface SubscriptionPayment {
  id: string
  tenant_id: string
  amount: number
  months: number
  plan: string
  method: SubscriptionMethod
  paid_at: string
  note: string
  period_start: string
  period_end: string
  recorded_by: string
  created_at: string
}

export interface SubscriptionPaymentInput {
  amount: number
  months: number
  plan?: string
  method: SubscriptionMethod
  paid_at?: string
  note?: string
}

export interface TenantNote {
  id: string
  tenant_id: string
  body: string
  author: string
  created_at: string
}

/** Hasil reset password: password sementara hanya dikirim sekali. */
export interface TempPasswordResult<U = User> {
  user: U
  password: string
}

export type AnnouncementLevel = 'info' | 'warning' | 'danger'

export interface Announcement {
  id: string
  title: string
  body: string
  level: AnnouncementLevel
  starts_at: string
  ends_at: string | null
}

export interface AdminAnnouncement extends Announcement {
  is_active: boolean
  state: 'active' | 'scheduled' | 'ended' | 'inactive'
  created_by: string
  created_at: string
  updated_at: string
}

export interface AnnouncementInput {
  title: string
  body: string
  level: AnnouncementLevel
  starts_at?: string
  ends_at?: string | null
  is_active?: boolean
}

export interface PlatformSettings {
  trial_days: number
  contact_whatsapp: string
  contact_email: string
  pricing_note: string
  show_pricing: boolean
  enforce_expiry: boolean
  /** TRIAL_ENFORCE=true di server: pemblokiran selalu menyala apa pun pilihan di sini. */
  enforce_env_override: boolean
  updated_at: string | null
  updated_by: string
}

export type PlatformSettingsInput = Omit<PlatformSettings, 'enforce_env_override' | 'updated_at' | 'updated_by'>

/** `GET /public/config` (tanpa login) untuk halaman depan. */
export interface PublicConfig {
  contact_whatsapp: string
  whatsapp_url: string
  contact_email: string
  pricing_note: string
  show_pricing: boolean
  trial_days: number
}

export interface TeamMember {
  id: string
  name: string
  username: string
  is_active: boolean
  last_login_at: string | null
  created_at: string
  must_change_password: boolean
  is_self: boolean
}

export interface AuditEntry {
  id: string
  actor_id: string
  actor_name: string
  action: string
  tenant_id: string | null
  tenant_name: string
  target: string
  detail: Record<string, unknown> | null
  created_at: string
}

export interface AuditFilter {
  tenant_id?: string
  action?: string
  from?: string
  to?: string
  page?: number
  limit?: number
}

/** Server sempat mati (mati lampu): sesi berjalan dijeda otomatis sampai kasir memutuskan. */
export interface OutageSession {
  session_id: string
  station_id: string
  station_name: string
  billing_mode: 'open' | 'package'
  customer_name: string
  /** Masih dijeda otomatis (belum dilanjutkan sendiri dari monitor). */
  held: boolean
}

export interface Outage {
  id: string
  started_at: string
  ended_at: string
  minutes: number
  status: 'pending' | 'compensated' | 'charged'
  resolved_by: string
  resolved_at: string | null
  held_count: number
  sessions: OutageSession[]
}

export interface PublicRentalInfo {
  slug: string
  business_name: string
  address: string
  phone: string
}

export interface PublicStationAvailability {
  id: string
  code: string
  name: string
  kind: StationKind
  console_type: string
  status: StationStatus
  price_per_hour: number
  base_price_per_hour: number
  active_rate_name: string
  estimated_end_at: string | null
  remaining_seconds: number | null
  next_booking: BookingBrief | null
}

export interface PublicOverview {
  rental: PublicRentalInfo
  stations: PublicStationAvailability[]
  packages: RentalPackage[]
  rate_plans: RatePlan[]
  products: Product[]
  server_time: string
}

export interface PublicTableSession {
  status: StationStatus
  billing_mode: BillingMode
  package_name: string
  started_at: string
  ends_at: string | null
  played_seconds: number
  remaining_seconds: number | null
  rental_amount: number
  fnb_amount: number
  total_amount: number
  orders: SessionOrder[] | null
  server_time: string
}

export interface PublicTableData {
  rental: PublicRentalInfo
  station: PublicStationAvailability
  session: PublicTableSession | null
  products: Product[]
  packages: RentalPackage[]
  server_time: string
}

export interface BranchSummaryItem {
  tenant_id: string
  name: string
  slug: string
  status: TenantStatus
  is_current: boolean
  stations_total: number
  stations_busy: number
  stations_ended: number
  occupancy_percent: number
  sessions_today: number
  revenue_today: number
  transactions_today: number
  revenue_30d: number
  sessions_30d: number
}

export interface BranchesSummary {
  group_name: string
  total_branches: number
  stations_total: number
  stations_busy: number
  sessions_today: number
  revenue_today: number
  revenue_30d: number
  branches: BranchSummaryItem[]
  server_time: string
}

export interface MemberTimeLedger {
  id: string
  kind: 'buy' | 'use' | 'return' | 'adjust' | 'void' | string
  delta_minutes: number
  balance_after: number
  transaction_id: string | null
  session_id: string | null
  note: string
  user_name: string
  created_at: string
}

/** `GET /reports/monthly?year=` */
export interface MonthRecap {
  month: number
  label: string
  revenue: number
  rental: number
  fnb: number
  discount: number
  transactions: number
  sessions: number
  play_seconds: number
  voided: number
  topups: number
  balance_used: number
  /** Uang masuk = pendapatan − dibayar pakai saldo + isi ulang saldo. */
  cash_in: number
  avg_ticket: number
}

export interface MonthlyRecap {
  year: number
  months: MonthRecap[]
  total: MonthRecap
}
