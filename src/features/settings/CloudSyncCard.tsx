import { useQuery } from '@tanstack/react-query'
import { Cloud } from 'lucide-react'
import { api } from '@/api/client'
import { Pill } from '@/components/ui/badges'
import { SectionCard } from '@/components/ui/card'
import type { SyncStatus } from '@/types/sync'
import { SYNC_KEY, useSyncActions } from './useCloudSync'
import { CloudView, LocalView, SetupView } from './cloudSyncViews'

/**
 * Sinkron hybrid. Di server LOKAL (PC kasir di rental): sambungkan ke cloud
 * dengan kunci dari cloud. Di server CLOUD: buat kunci, lalu pantau data yang
 * dikirim server lokal (mode pantau, read-only).
 */
export function CloudSyncCard() {
  const q = useQuery({ queryKey: SYNC_KEY, queryFn: () => api.get<SyncStatus>('/sync/status'), refetchInterval: 10_000, retry: false })
  const actions = useSyncActions()
  const s = q.data
  const status = !s ? null : s.local.enabled ? (
    <Pill tone={s.local.online ? 'success' : 'warning'} dot>
      {s.local.online ? 'Tersinkron' : 'Menunggu internet'}
    </Pill>
  ) : s.cloud.mirror ? (
    <Pill tone="info" dot>
      Mode pantau
    </Pill>
  ) : null

  return (
    <SectionCard
      title="Sinkron cloud"
      subtitle="Server di rental tetap jalan tanpa internet; datanya dikirim ke cloud supaya bisa dipantau dari mana saja."
      icon={<Cloud />}
      action={status}
    >
      {!s ? (
        <p className="text-[13px] text-sub">{q.isError ? 'Server ini belum mendukung sinkron cloud.' : 'Memuat…'}</p>
      ) : s.local.enabled ? (
        <LocalView local={s.local} actions={actions} />
      ) : s.cloud.linked ? (
        <CloudView cloud={s.cloud} actions={actions} />
      ) : (
        <SetupView actions={actions} />
      )}
    </SectionCard>
  )
}
