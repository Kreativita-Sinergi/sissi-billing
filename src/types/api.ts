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
  /** Akun tim Sissi (tenant platform + env PLATFORM_ADMINS di server): boleh membuka /admin. */
  is_platform_admin?: boolean
}

export type TenantStatus = 'trial' | 'active' | 'suspended'

/** Rental pemilik akun (multi-tenant). Rental baru mulai dengan masa coba 14 hari. */
export interface Tenant {
  id: string
  name: string
  status: TenantStatus
  trial_ends_at: string | null
  /** Sisa hari masa coba menurut server saat respons dibuat. */
  days_left: number | null
  /** Tenant internal tim Sissi (bukan rental): akunnya hanya memakai Admin Sissi. */
  is_platform?: boolean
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
  /** Gambar QRIS statis sudah di-upload (ambil lewat GET /settings/qris). */
  has_qris: boolean
  qris_updated_at: string | null
  updated_at: string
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

export interface RentalPackage {
  id: string
  name: string
  console_type: string
  duration_minutes: number
  price: number
  is_active: boolean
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

export interface DeviceBrief {
  id: string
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

export interface Station {
  id: string
  code: string
  name: string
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
  status: StationStatus
  device: DeviceBrief | null
  session: Session | null
  server_time: string
}

export interface HdmiInput {
  id: string
  label: string
}

export interface Device {
  id: string
  name: string
  pair_code: string | null
  station_id: string | null
  station_name: string
  model: string
  app_version: string
  ip_address: string
  hdmi_inputs: HdmiInput[] | null
  hdmi_input_id: string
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
  device_id: string
  station_id: string | null
  station_name: string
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
  note: string
  is_active: boolean
  visits: number
  total_spent: number
  last_visit: string | null
  created_at: string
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
}

// ── Admin Sissi (lintas rental) ─────────────────────────────────────────

export interface AdminTenant {
  id: string
  name: string
  status: TenantStatus
  trial_ends_at: string | null
  days_left: number | null
  trial_expired: boolean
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
  active: number
  suspended: number
}

export interface AdminTenantList {
  items: AdminTenant[] | null
  summary: AdminTenantSummary
}

export interface AdminTenantDetail extends AdminTenant {
  today: { transactions: number; revenue: number }
  users: User[] | null
}

/** Filter status di daftar Admin Sissi. */
export type AdminTenantFilter = '' | 'trial' | 'trial_expired' | 'active' | 'suspended'

export interface AdminTenantUpdate {
  status?: TenantStatus
  trial_ends_at?: string
  extend_trial_days?: number
  name?: string
}
