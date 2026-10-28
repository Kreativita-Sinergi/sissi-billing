import { useQuery } from '@tanstack/react-query'
import { api } from '@/api/client'
import { qk } from '@/api/hooks'
import type { Member, MemberDetail, MemberLedger } from '@/types/api'

export const ledgerTypeLabel = (t: MemberLedger['type']) => ({ topup: 'Isi ulang', payment: 'Bayar', refund: 'Refund' })[t as string] ?? 'Koreksi'

/** Nominal cepat isi ulang: [dibayar, bonus]. Sama dengan kasir Flutter. */
export const TOPUP_PRESETS: [number, number][] = [
  [50000, 0],
  [100000, 10000],
  [200000, 25000],
  [300000, 50000],
]

export type MemberSort = 'name' | 'balance' | 'spent' | 'recent'

export const SORTS: [MemberSort, string][] = [
  ['name', 'Nama'],
  ['balance', 'Saldo terbesar'],
  ['spent', 'Belanja terbanyak'],
  ['recent', 'Terakhir datang'],
]

export function filterMembers(all: Member[], search: string, sort: MemberSort) {
  const q = search.trim().toLowerCase()
  const lastVisit = (m: Member) => (m.last_visit ? Date.parse(m.last_visit) : 0)
  return all
    .filter((m) => !q || m.name.toLowerCase().includes(q) || m.code.toLowerCase().includes(q) || m.phone.includes(q))
    .sort((a, b) => {
      switch (sort) {
        case 'balance':
          return b.balance - a.balance
        case 'spent':
          return b.total_spent - a.total_spent
        case 'recent':
          return lastVisit(b) - lastVisit(a)
        default:
          return a.name.toLowerCase().localeCompare(b.name.toLowerCase())
      }
    })
}

export const initials = (name: string) => (name.trim() ? name.trim()[0].toUpperCase() : '?')

export const useMemberDetail = (id: string) => useQuery({ queryKey: qk.member(id), queryFn: () => api.get<MemberDetail>(`/members/${id}`) })
