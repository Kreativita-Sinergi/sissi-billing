import { useQueryClient } from '@tanstack/react-query'
import { BellRing } from 'lucide-react'
import { useEffect, useRef, useState } from 'react'
import { api, errorMessage } from '@/api/client'
import { qk } from '@/api/hooks'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { SectionCard } from '@/components/ui/card'
import { toast } from '@/components/ui/toast'
import { Fmt } from '@/lib/format'
import { callKindLabel } from '@/lib/labels'
import { cn } from '@/lib/utils'
import { useRealtime } from '@/store/realtime'
import type { DeviceCall } from '@/types/api'
import { useCallHistory } from './deviceUtils'

/** Riwayat panggilan dari TV: panggil kasir, pesan makanan, minta tambah waktu. */
export function CallsHistory() {
  const calls = useCallHistory().data ?? []
  const removeCall = useRealtime((s) => s.removeCall)
  const qc = useQueryClient()
  const [busy, setBusy] = useState<string | null>(null)

  // Panggilan yang ditangani dari PC kasir lain hanya mengubah daftar panggilan
  // terbuka di store realtime; ikut muat ulang riwayatnya.
  const openCalls = useRealtime((s) => s.openCalls)
  const first = useRef(true)
  useEffect(() => {
    if (first.current) {
      first.current = false
      return
    }
    void qc.invalidateQueries({ queryKey: [...qk.calls, 'history'] })
  }, [openCalls, qc])

  const act = async (c: DeviceCall, approve: boolean) => {
    setBusy(c.id)
    try {
      await api.post(`/calls/${c.id}/${approve ? 'approve' : 'done'}`)
      removeCall(c.id)
      void qc.invalidateQueries({ queryKey: qk.calls })
      toast.success(approve ? `Permintaan ${c.station_name} disetujui` : `Panggilan ${c.station_name} selesai`, 'TV sudah diberi tahu.')
    } catch (e) {
      toast.error(approve ? 'Gagal menyetujui' : 'Gagal', errorMessage(e))
    } finally {
      setBusy(null)
    }
  }

  return (
    <SectionCard title="Riwayat panggilan TV" subtitle="Panggil kasir, pesan makanan, dan minta tambah waktu dari pemain" icon={<BellRing />}>
      {calls.length === 0 ? (
        <p className="text-[13.5px] text-sub">Belum ada panggilan.</p>
      ) : (
        <div>
          {calls.slice(0, 15).map((c) => {
            const open = c.status === 'open'
            return (
              <div key={c.id} className={cn('flex items-center gap-3 border-b border-line py-2 last:border-b-0', open && '-mx-2 rounded-xl border-b-0 bg-peach/70 px-2')}>
                <Pill tone={open ? 'primary' : 'success'} dot={open} className="w-[76px] justify-center">
                  {open ? 'Baru' : 'Selesai'}
                </Pill>
                <span className="w-[110px] shrink-0 truncate text-[13.5px] font-extrabold">{c.station_name}</span>
                <span className="w-[130px] shrink-0 truncate text-[13.5px]">{callKindLabel(c.kind)}</span>
                <span className="min-w-0 flex-1 truncate text-[13.5px] text-sub">{c.message}</span>
                {open && c.actionable ? (
                  <Button size="sm" loading={busy === c.id} onClick={() => act(c, true)}>
                    Setujui
                  </Button>
                ) : null}
                {open ? (
                  <Button size="sm" variant="ghost" className="text-primary-dark" disabled={busy === c.id} onClick={() => act(c, false)}>
                    {c.actionable ? 'Tutup saja' : 'Selesai'}
                  </Button>
                ) : null}
                <span className="shrink-0 text-right text-[12.5px] text-muted">{c.handled_by ? `${Fmt.ago(c.created_at)} · ${c.handled_by}` : Fmt.ago(c.created_at)}</span>
              </div>
            )
          })}
        </div>
      )}
    </SectionCard>
  )
}
