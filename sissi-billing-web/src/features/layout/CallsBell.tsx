import * as Popover from '@radix-ui/react-popover'
import { useQueryClient } from '@tanstack/react-query'
import { Bell, BellOff } from 'lucide-react'
import { AnimatePresence, motion } from 'motion/react'
import { useState } from 'react'
import { api, errorMessage } from '@/api/client'
import { qk } from '@/api/hooks'
import { Button } from '@/components/ui/button'
import { toast } from '@/components/ui/toast'
import { Fmt } from '@/lib/format'
import { callKindLabel } from '@/lib/labels'
import { cn } from '@/lib/utils'
import { useRealtime } from '@/store/realtime'
import type { DeviceCall } from '@/types/api'

/** Lonceng panggilan dari TV: setujui pesanan/tambah waktu atau tandai selesai. */
export function CallsBell() {
  const calls = useRealtime((s) => s.openCalls)
  const removeCall = useRealtime((s) => s.removeCall)
  const qc = useQueryClient()
  const [busy, setBusy] = useState<string | null>(null)

  const act = async (call: DeviceCall, approve: boolean) => {
    setBusy(call.id)
    try {
      await api.post(`/calls/${call.id}/${approve ? 'approve' : 'done'}`)
      removeCall(call.id)
      void qc.invalidateQueries({ queryKey: qk.calls })
      if (approve) toast.success(call.kind === 'extend' ? `Waktu ${call.station_name} ditambah` : `Pesanan ${call.station_name} masuk tagihan`, 'TV sudah diberi tahu.')
      else toast.success(`Panggilan ${call.station_name} selesai`, 'TV sudah diberi tahu kasir sedang menuju.')
    } catch (e) {
      toast.error(approve ? 'Gagal menyetujui' : 'Gagal', errorMessage(e))
    } finally {
      setBusy(null)
    }
  }

  return (
    <Popover.Root>
      <Popover.Trigger asChild>
        <button className={cn('relative grid size-10 place-items-center rounded-xl transition-colors', calls.length ? 'bg-primary-light text-primary-dark' : 'bg-surface-alt text-sub hover:text-ink')} aria-label="Panggilan dari TV">
          <Bell className={cn('size-5', calls.length && 'animate-[wiggle_1.2s_ease-in-out_infinite]')} />
          <AnimatePresence>
            {calls.length ? (
              <motion.span initial={{ scale: 0 }} animate={{ scale: 1 }} exit={{ scale: 0 }} className="absolute -top-1 -right-1 grid h-5 min-w-5 place-items-center rounded-full bg-danger px-1 text-[11px] font-extrabold text-white ring-2 ring-white">
                {calls.length}
              </motion.span>
            ) : null}
          </AnimatePresence>
        </button>
      </Popover.Trigger>
      <Popover.Portal>
        <Popover.Content align="end" sideOffset={10} className="z-50 w-[360px] rounded-2xl border border-line bg-white p-3 shadow-[var(--shadow-pop)]">
          <p className="px-1 pb-2 text-[15px] font-extrabold">Panggilan dari TV</p>
          {calls.length === 0 ? (
            <div className="flex flex-col items-center gap-2 py-8 text-sub">
              <BellOff className="size-6" />
              <span className="text-[13px] font-semibold">Tidak ada panggilan.</span>
            </div>
          ) : (
            // Daftar tidak "melompat" saat satu item hilang: tinggi tiap baris dijaga lewat layout animation.
            <motion.div layout className="thin-scroll max-h-[420px] space-y-2 overflow-y-auto">
              <AnimatePresence initial={false}>
                {calls.map((c) => (
                  <motion.div key={c.id} layout initial={{ opacity: 0, y: -6 }} animate={{ opacity: 1, y: 0 }} exit={{ opacity: 0, x: 24 }} className="flex items-center gap-3 rounded-xl bg-peach p-3">
                    <div className="min-w-0 flex-1">
                      <p className="text-[13px] font-extrabold">
                        {c.station_name} · {callKindLabel(c.kind)}
                      </p>
                      <p className="line-clamp-2 text-[12.5px] text-sub">{c.message || callKindLabel(c.kind)}</p>
                      <p className="mt-0.5 text-[11.5px] text-muted">{Fmt.ago(c.created_at)}</p>
                    </div>
                    <div className="flex shrink-0 flex-col items-end gap-1">
                      {c.actionable ? (
                        <Button size="sm" loading={busy === c.id} onClick={() => act(c, true)}>
                          Setujui
                        </Button>
                      ) : null}
                      <Button size="sm" variant="ghost" className="text-primary-dark" disabled={busy === c.id} onClick={() => act(c, false)}>
                        {c.actionable ? 'Tutup saja' : 'Selesai'}
                      </Button>
                    </div>
                  </motion.div>
                ))}
              </AnimatePresence>
            </motion.div>
          )}
        </Popover.Content>
      </Popover.Portal>
    </Popover.Root>
  )
}
