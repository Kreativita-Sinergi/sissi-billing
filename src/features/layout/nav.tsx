import { BarChart3, Building2, CalendarDays, Coffee, Gamepad2, Gauge, History, LayoutDashboard, Megaphone, MonitorPlay, Receipt, Settings, ShieldCheck, ShoppingBag, SlidersHorizontal, Smartphone, UserRoundCog, UsersRound, Wallet } from 'lucide-react'
import type { ReactNode } from 'react'

export interface NavItem {
  path: string
  label: string
  subtitle: string
  icon: ReactNode
  ownerOnly?: boolean
  /** Hanya untuk akun tim Sissi (`user.is_platform_admin`). */
  platformAdminOnly?: boolean
  /** Hanya aktif bila alamatnya persis sama (mis. /admin, bukan /admin/rental). */
  exact?: boolean
  /** Tombol fungsi pintas (F1…F8). */
  shortcut?: string
  group: 'Utama' | 'Transaksi' | 'Kelola' | 'Bisnis' | 'Sissi'
}

// Urutan & pintasan sama dengan kasir Flutter.
export const NAV: NavItem[] = [
  { path: '/', label: 'Beranda', subtitle: 'Ringkasan bisnis hari ini', icon: <LayoutDashboard />, shortcut: 'F1', group: 'Utama' },
  { path: '/monitor', label: 'Monitor Stasiun', subtitle: 'Pantau dan kendalikan semua TV secara langsung', icon: <MonitorPlay />, shortcut: 'F2', group: 'Utama' },
  { path: '/booking', label: 'Booking', subtitle: 'Reservasi stasiun per jam', icon: <CalendarDays />, shortcut: 'F7', group: 'Utama' },
  { path: '/pos', label: 'Kasir F&B', subtitle: 'Jual makanan & minuman tanpa sesi main', icon: <ShoppingBag />, shortcut: 'F3', group: 'Transaksi' },
  { path: '/transaksi', label: 'Riwayat Transaksi', subtitle: 'Semua pembayaran yang sudah masuk', icon: <Receipt />, shortcut: 'F4', group: 'Transaksi' },
  { path: '/shift', label: 'Shift Kasir', subtitle: 'Buka & tutup laci kas, cek selisih', icon: <Wallet />, shortcut: 'F5', group: 'Transaksi' },
  { path: '/member', label: 'Member & Saldo', subtitle: 'Pelanggan tetap, deposit saldo, dan isi ulang', icon: <UsersRound />, shortcut: 'F8', group: 'Kelola' },
  { path: '/stasiun', label: 'Stasiun & Tarif', subtitle: 'Stasiun PlayStation & PC warnet, tarif per jam, dan paket waktu', icon: <Gamepad2 />, group: 'Kelola' },
  { path: '/produk', label: 'Produk F&B', subtitle: 'Menu makanan, minuman, dan stoknya', icon: <Coffee />, group: 'Kelola' },
  { path: '/perangkat', label: 'Perangkat', subtitle: 'Pasangkan Android TV & PC warnet ke stasiun dan pantau koneksinya', icon: <Smartphone />, shortcut: 'F6', group: 'Kelola' },
  { path: '/laporan', label: 'Laporan', subtitle: 'Pendapatan, jam ramai, dan performa stasiun', icon: <BarChart3 />, ownerOnly: true, group: 'Bisnis' },
  { path: '/pengguna', label: 'Pengguna', subtitle: 'Akun pemilik dan kasir', icon: <UserRoundCog />, ownerOnly: true, group: 'Bisnis' },
  { path: '/pengaturan', label: 'Pengaturan', subtitle: 'Profil rental, peringatan, dan akun', icon: <Settings />, group: 'Bisnis' },
  { path: '/admin', label: 'Beranda admin', subtitle: 'Ringkasan semua rental Sissi Billing', icon: <Gauge />, platformAdminOnly: true, exact: true, group: 'Sissi' },
  { path: '/admin/rental', label: 'Rental', subtitle: 'Rental yang terdaftar di Sissi Billing', icon: <Building2 />, platformAdminOnly: true, group: 'Sissi' },
  { path: '/admin/pengumuman', label: 'Pengumuman', subtitle: 'Pesan untuk semua rental', icon: <Megaphone />, platformAdminOnly: true, group: 'Sissi' },
  { path: '/admin/tim', label: 'Tim admin', subtitle: 'Akun Admin Sissi', icon: <ShieldCheck />, platformAdminOnly: true, group: 'Sissi' },
  { path: '/admin/log', label: 'Log aktivitas', subtitle: 'Semua perubahan oleh Admin Sissi', icon: <History />, platformAdminOnly: true, group: 'Sissi' },
  { path: '/admin/pengaturan', label: 'Pengaturan platform', subtitle: 'Trial, kontak, harga, dan pemblokiran', icon: <SlidersHorizontal />, platformAdminOnly: true, group: 'Sissi' },
]

/**
 * Menu yang boleh tampil untuk akun ini. `platformOnly` = sesi khusus Admin
 * Sissi (tenant platform, bukan rental): hanya menu grup Sissi.
 */
export const navVisible = (n: NavItem, isOwner: boolean, isPlatformAdmin: boolean, platformOnly = false) =>
  platformOnly ? !!n.platformAdminOnly : (!n.ownerOnly || isOwner) && (!n.platformAdminOnly || isPlatformAdmin)

/** Beranda sesi khusus Admin Sissi. */
export const PLATFORM_HOME = '/admin'

const isPlatformPath = (path: string) => /^\/admin(?:[/?#]|$)/.test(path)

/**
 * Tujuan setelah login dari `?ke=`: hanya jalur internal (bukan //host).
 * Sesi khusus Admin Sissi selalu ke halaman admin (jalur rental diabaikan).
 */
export function afterLoginPath(ke: string | null | undefined, platformOnly: boolean) {
  const safe = ke && ke.startsWith('/') && !ke.startsWith('//') ? ke : '/'
  if (platformOnly) return isPlatformPath(safe) ? safe : PLATFORM_HOME
  return safe
}

/** Menu untuk alamat ini: yang paling spesifik (/admin/rental/123 → Rental, bukan Beranda admin). */
export function navFor(pathname: string): NavItem | undefined {
  let best: NavItem | undefined
  for (const n of NAV) {
    const hit = n.path === '/' || n.exact ? pathname === n.path : pathname === n.path || pathname.startsWith(`${n.path}/`)
    if (hit && (!best || n.path.length > best.path.length)) best = n
  }
  return best
}
