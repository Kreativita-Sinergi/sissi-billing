import type { Device, DeviceBrief, Station, StationKind } from '@/types/api'

// Satu rental bisa punya stasiun PlayStation (TV + konsol) dan PC warnet.
// Server lama tidak mengirim `kind`: anggap PlayStation / TV.

export const stationKind = (s: Pick<Station, 'kind'>): StationKind => s.kind ?? 'console'
export const isPcStation = (s: Pick<Station, 'kind'>) => stationKind(s) === 'pc'
export const isPcDevice = (d: Pick<Device | DeviceBrief, 'kind'>) => d.kind === 'pc'

/** Kelas stasiun untuk tarif & paket, per jenis. */
export const CLASSES: Record<StationKind, string[]> = {
  console: ['PS5', 'PS4', 'PS3', 'Xbox', 'Nintendo Switch'],
  pc: ['PC Reguler', 'PC VIP', 'PC Streaming'],
}

export const KIND_LABEL: Record<StationKind, string> = { console: 'PlayStation', pc: 'PC warnet' }

/** Nama perangkat klien untuk jenis stasiun: TV atau PC. */
export const deviceNoun = (kind: StationKind) => (kind === 'pc' ? 'PC' : 'TV')

export type KindFilter = 'all' | StationKind

export const matchesKind = (s: Pick<Station, 'kind'>, f: KindFilter) => f === 'all' || stationKind(s) === f

/** Rental campuran (punya PS dan PC) menampilkan pemilih jenis. */
export function kindsOf(stations: Pick<Station, 'kind'>[]) {
  const set = new Set(stations.map(stationKind))
  return { console: set.has('console'), pc: set.has('pc'), mixed: set.size > 1 }
}
