import { useQuery, useQueryClient } from '@tanstack/react-query'
import { Zap } from 'lucide-react'
import { useState } from 'react'
import { api, errorMessage, list } from '@/api/client'
import { qk } from '@/api/hooks'
import { Button } from '@/components/ui/button'
import { Dialog } from '@/components/ui/dialog'
import { toast } from '@/components/ui/toast'
import { minutes, time } from '@/lib/format'
import { useAuth } from '@/store/auth'
import type { Outage } from '@/types/api'

const range = (o: Outage) => `${time(o.started_at)}–${time(o.ended_at)}`

/**
 * Server sempat mati (mati lampu, PC server dimatikan): server menjeda
 * otomatis sesi yang sedang berjalan. Kasir memilih apakah waktu selama mati
 * diganti atau tetap dihitung. Dialog terbuka sendiri sekali per kejadian.
 */
export function OutageBanner() {
  const mirror = useAuth((s) => s.tenant?.sync_mode === 'mirror')
  const q = useQuery({
    queryKey: qk.outages,
    queryFn: async () => list(await api.get<Outage[] | null>('/outages')),
    refetchInterval: 30_000,
    retry: 1,
    enabled: !mirror,
  })
  const outage = q.data?.[0]
  const [open, setOpen] = useState(false)
  const [seen, setSeen] = useState<string | null>(null)

  // Kejadian baru → buka dialognya sekali (penyesuaian state saat render).
  if (outage && outage.id !== seen) {
    setSeen(outage.id)
    setOpen(true)
  }

  if (mirror || !outage) return null
  const more = (q.data?.length ?? 1) - 1
  return (
    <>
      <div role="alert" className="flex shrink-0 items-center gap-2.5 border-b border-warning/30 bg-warning-light px-4 py-2 text-[13px] font-semibold text-[#7A4E0E] sm:px-7">
        <Zap className="size-4 shrink-0" />
        <span className="min-w-0 flex-1">
          <b className="font-extrabold">Server sempat mati {range(outage)}</b> ({minutes(outage.minutes)}). {outage.held_count} sesi
          dijeda otomatis, putuskan apakah waktunya diganti.{more > 0 ? ` (+${more} kejadian lain)` : ''}
        </span>
        <Button size="sm" variant="dark" onClick={() => setOpen(true)}>
          Putuskan
        </Button>
      </div>
      <OutageDialog key={outage.id} outage={outage} open={open} onOpenChange={setOpen} />
    </>
  )
}

function OutageDialog({ outage, open, onOpenChange }: { outage: Outage; open: boolean; onOpenChange: (o: boolean) => void }) {
  const qc = useQueryClient()
  const [busy, setBusy] = useState<'compensate' | 'charge' | null>(null)
  const held = outage.sessions.filter((s) => s.held)

  const resolve = async (compensate: boolean) => {
    setBusy(compensate ? 'compensate' : 'charge')
    try {
      await api.post(`/outages/${outage.id}/resolve`, { compensate })
      toast.success(compensate ? 'Waktu diganti' : 'Waktu tetap dihitung', compensate ? 'Sesi dilanjutkan tanpa memotong waktu pemain.' : 'Sesi dilanjutkan seperti tidak pernah dijeda.')
      onOpenChange(false)
    } catch (e) {
      toast.error('Gagal', errorMessage(e))
    } finally {
      setBusy(null)
      void qc.invalidateQueries({ queryKey: qk.outages })
    }
  }

  return (
    <Dialog
      open={open}
      onOpenChange={onOpenChange}
      icon={<Zap />}
      tone="danger"
      title="Server sempat mati"
      subtitle={`${range(outage)} · ${minutes(outage.minutes)}. Sesi di bawah dijeda otomatis sejak server mati.`}
      width={560}
      actions={
        <>
          <Button variant="outline" loading={busy === 'charge'} disabled={busy !== null} onClick={() => void resolve(false)}>
            Tetap dihitung
          </Button>
          <Button loading={busy === 'compensate'} disabled={busy !== null} onClick={() => void resolve(true)}>
            Ganti waktu
          </Button>
        </>
      }
    >
      <ul className="divide-y divide-line rounded-xl border border-line">
        {held.map((s) => (
          <li key={s.session_id} className="flex items-center gap-3 px-3.5 py-2.5 text-[13.5px]">
            <span className="min-w-0 flex-1 truncate font-bold">{s.station_name}</span>
            {s.customer_name ? <span className="truncate text-sub">{s.customer_name}</span> : null}
            <span className="shrink-0 rounded-md bg-surface-alt px-2 py-0.5 text-[12px] font-bold text-sub">{s.billing_mode === 'package' ? 'Paket' : 'Argo'}</span>
          </li>
        ))}
      </ul>
      <dl className="mt-4 space-y-2.5 text-[13.5px]">
        <div>
          <dt className="font-extrabold">Ganti waktu (disarankan saat mati lampu)</dt>
          <dd className="text-sub">Waktu sejak server mati sampai sekarang tidak dihitung: sisa paket utuh, argo tidak bertambah.</dd>
        </div>
        <div>
          <dt className="font-extrabold">Tetap dihitung</dt>
          <dd className="text-sub">Pilih bila pemain tetap bisa main selama server mati. Paket yang jatahnya habis langsung berakhir.</dd>
        </div>
      </dl>
      <p className="mt-3 text-[12.5px] text-muted">Sesi juga bisa dilanjutkan satu per satu dari monitor (dihitung sebagai diganti).</p>
    </Dialog>
  )
}
