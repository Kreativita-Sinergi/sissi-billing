import { BarChart3, CalendarDays, Coffee, Gamepad2, LayoutDashboard, MonitorPlay, Receipt, Settings, ShoppingBag, Smartphone, UserRoundCog, UsersRound, Wallet } from 'lucide-react'
import type { ReactNode } from 'react'

export interface NavItem {
  path: string
  label: string
  subtitle: string
  icon: ReactNode
  ownerOnly?: boolean
  /** Tombol fungsi pintas (F1…F8). */
  shortcut?: string
  group: 'Utama' | 'Transaksi' | 'Kelola' | 'Bisnis'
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
  { path: '/stasiun', label: 'Stasiun & Tarif', subtitle: 'Stasiun PlayStation, tarif per jam, dan paket waktu', icon: <Gamepad2 />, group: 'Kelola' },
  { path: '/produk', label: 'Produk F&B', subtitle: 'Menu makanan, minuman, dan stoknya', icon: <Coffee />, group: 'Kelola' },
  { path: '/perangkat', label: 'Perangkat TV', subtitle: 'Pasangkan Android TV ke stasiun dan pantau koneksinya', icon: <Smartphone />, shortcut: 'F6', group: 'Kelola' },
  { path: '/laporan', label: 'Laporan', subtitle: 'Pendapatan, jam ramai, dan performa stasiun', icon: <BarChart3 />, ownerOnly: true, group: 'Bisnis' },
  { path: '/pengguna', label: 'Pengguna', subtitle: 'Akun pemilik dan kasir', icon: <UserRoundCog />, ownerOnly: true, group: 'Bisnis' },
  { path: '/pengaturan', label: 'Pengaturan', subtitle: 'Profil rental, peringatan, dan akun', icon: <Settings />, group: 'Bisnis' },
]

export const navFor = (pathname: string) => NAV.find((n) => (n.path === '/' ? pathname === '/' : pathname.startsWith(n.path)))
