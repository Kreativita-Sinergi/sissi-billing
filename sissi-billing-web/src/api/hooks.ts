import { useQuery } from '@tanstack/react-query'
import { api, list } from './client'
import { isPackageOpen } from '@/lib/packageWindow'
import type { Device, Member, Product, Qris, RatePlan, RentalPackage, Settings, Shift } from '@/types/api'

// Kunci query bersama. Fitur boleh menambah kunci sendiri; kunci di sini
// juga dibatalkan otomatis oleh event realtime (lihat RealtimeBridge).
export const qk = {
  settings: ['settings'] as const,
  qris: ['settings', 'qris'] as const,
  tvBackground: ['settings', 'tv-background'] as const,
  shiftCurrent: ['shift', 'current'] as const,
  shifts: ['shifts'] as const,
  packages: ['packages'] as const,
  products: ['products'] as const,
  ratePlans: ['rate-plans'] as const,
  devices: ['devices'] as const,
  outages: ['outages'] as const,
  calls: ['calls'] as const,
  members: ['members'] as const,
  member: (id: string) => ['members', id] as const,
  memberPoints: (id: string) => ['members', id, 'points'] as const,
  bookings: ['bookings'] as const,
  transactions: ['transactions'] as const,
  dashboard: ['dashboard'] as const,
  reports: ['reports'] as const,
  branches: ['branches'] as const,
  users: ['users'] as const,
  sessions: ['sessions'] as const,
}

export const useSettings = () => useQuery({ queryKey: qk.settings, queryFn: () => api.get<Settings>('/settings'), staleTime: 60_000 })

/** Gambar QRIS rental. Dimuat saat dibutuhkan (dialog bayar / pengaturan), di-cache lama. */
export const useQris = (enabled = true) =>
  useQuery({ queryKey: qk.qris, queryFn: () => api.get<Qris>('/settings/qris'), staleTime: 10 * 60_000, enabled })

/** Shift terbuka (`null` bila laci kas belum dibuka). */
export const useCurrentShift = () => useQuery({ queryKey: qk.shiftCurrent, queryFn: () => api.get<Shift | null>('/shifts/current') })

export const usePackages = () => useQuery({ queryKey: qk.packages, queryFn: async () => list(await api.get<RentalPackage[]>('/packages')), staleTime: 60_000 })

export const useProducts = () => useQuery({ queryKey: qk.products, queryFn: async () => list(await api.get<Product[]>('/products')) })

export const useRatePlans = () => useQuery({ queryKey: qk.ratePlans, queryFn: async () => list(await api.get<RatePlan[]>('/rate-plans')), staleTime: 60_000 })

export const useDevices = () => useQuery({ queryKey: qk.devices, queryFn: async () => list(await api.get<Device[]>('/devices')) })

export const useMembers = (search = '') =>
  useQuery({ queryKey: [...qk.members, search], queryFn: async () => list(await api.get<Member[]>('/members', search ? { search } : undefined)) })

/** Paket aktif untuk konsol tertentu ('' = semua konsol), urut durasi. `at` (ms): hanya yang boleh dimulai saat itu. */
export function packagesFor(packages: RentalPackage[], consoleType: string, at?: number) {
  return packages
    .filter((p) => p.is_active && (p.console_type === '' || p.console_type === consoleType) && (at == null || isPackageOpen(p, at)))
    .sort((a, b) => a.duration_minutes - b.duration_minutes)
}
