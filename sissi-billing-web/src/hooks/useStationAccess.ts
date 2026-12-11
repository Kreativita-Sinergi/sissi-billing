import { useSettings } from '@/api/hooks'
import { stationKind } from '@/lib/stationKind'
import { useAuth } from '@/store/auth'
import type { Settings, Station, StationKind, StationScope, User } from '@/types/api'

/** Stasiun yang boleh diatur akun: pemilik selalu semua. */
export const scopeOf = (user: Pick<User, 'role' | 'station_scope'> | null | undefined): StationScope =>
  !user || user.role === 'owner' ? 'all' : (user.station_scope ?? 'all')

/** Billing PS / PC yang menyala di pengaturan (server lama: keduanya menyala). */
export const enabledKinds = (s: Pick<Settings, 'enable_console' | 'enable_pc'> | null | undefined): Record<StationKind, boolean> => ({
  console: s?.enable_console ?? true,
  pc: s?.enable_pc ?? true,
})

/** Jenis stasiun ini menyala di rental DAN boleh diatur akun ini. */
export const stationAllowed = (st: Pick<Station, 'kind'>, scope: StationScope, enabled: Record<StationKind, boolean>) => {
  const k = stationKind(st)
  return enabled[k] && (scope === 'all' || scope === k)
}

export const SCOPE_LABEL: Record<StationScope, string> = { all: 'PlayStation & PC', console: 'PlayStation saja', pc: 'PC warnet saja' }

/** Penyaring stasiun untuk Monitor, Booking, dan Beranda. */
export function useStationAccess() {
  const scope = useAuth((s) => scopeOf(s.user))
  const enabled = enabledKinds(useSettings().data)
  return { scope, enabled, allows: (st: Pick<Station, 'kind'>) => stationAllowed(st, scope, enabled) }
}
