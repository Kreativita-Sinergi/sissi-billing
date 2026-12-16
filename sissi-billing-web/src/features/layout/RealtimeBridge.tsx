import { useQueryClient } from '@tanstack/react-query'
import { useEffect } from 'react'
import { qk } from '@/api/hooks'
import { toast } from '@/components/ui/toast'
import { callText } from '@/lib/labels'
import { playSound } from '@/lib/sound'
import { useAuth, useIsPlatformOnly } from '@/store/auth'
import { useRealtime } from '@/store/realtime'

/**
 * Satu koneksi WebSocket selama kasir login. Kejadian dari server diubah jadi
 * toast + bunyi, dan data halaman lain dimuat ulang (TanStack Query). Sesi
 * khusus Admin Sissi (bukan rental) tidak menyambung.
 */
export function RealtimeBridge() {
  const token = useAuth((s) => s.token)
  const platformOnly = useIsPlatformOnly()
  const qc = useQueryClient()

  useEffect(() => {
    if (!token || platformOnly) return
    useRealtime.getState().connect(token)
    return () => useRealtime.getState().disconnect()
  }, [token, platformOnly])

  useEffect(
    () =>
      useRealtime.getState().subscribe((e) => {
        switch (e.type) {
          case 'session.warning':
            playSound('warning')
            toast.warning(`${e.stationName} sisa ${e.minutesLeft} menit`, 'Tawarkan tambah waktu ke pemain.')
            break
          case 'session.timeup':
            playSound('timeup')
            toast.error(`Waktu ${e.stationName} habis`, 'Layar TV sudah terkunci. Tagihan siap dibayar.')
            break
          case 'call.created':
            playSound('call')
            toast.call(`${e.call.station_name} memanggil`, callText(e.call))
            void qc.invalidateQueries({ queryKey: qk.calls })
            break
          case 'call.updated':
            void qc.invalidateQueries({ queryKey: qk.calls })
            break
          case 'transaction.created':
            void qc.invalidateQueries({ queryKey: qk.transactions })
            void qc.invalidateQueries({ queryKey: qk.dashboard })
            void qc.invalidateQueries({ queryKey: ['shift'] })
            void qc.invalidateQueries({ queryKey: qk.products })
            void qc.invalidateQueries({ queryKey: qk.members })
            break
          case 'shift.updated':
            void qc.invalidateQueries({ queryKey: ['shift'] })
            void qc.invalidateQueries({ queryKey: qk.shifts })
            break
          case 'booking.updated':
            void qc.invalidateQueries({ queryKey: qk.bookings })
            break
          case 'member.updated':
            void qc.invalidateQueries({ queryKey: qk.members })
            break
          case 'device.updated':
            void qc.invalidateQueries({ queryKey: qk.devices })
            break
          case 'device.tv_control_failed':
            playSound('warning')
            toast.warning(`${e.deviceName}: TV perlu dipindah manual`, e.message)
            break
          case 'outage.detected':
            playSound('warning')
            toast.warning('Server sempat mati', 'Sesi yang berjalan dijeda. Putuskan apakah waktunya diganti.')
            void qc.invalidateQueries({ queryKey: qk.outages })
            break
          case 'outage.resolved':
            void qc.invalidateQueries({ queryKey: qk.outages })
            break
        }
      }),
    [qc],
  )
  return null
}
