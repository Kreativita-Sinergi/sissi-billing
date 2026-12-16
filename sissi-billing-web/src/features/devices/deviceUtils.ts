import { useQuery, useQueryClient } from '@tanstack/react-query'
import { useCallback } from 'react'
import { api, errorMessage, list } from '@/api/client'
import { qk } from '@/api/hooks'
import { toast } from '@/components/ui/toast'
import { useRealtime } from '@/store/realtime'
import { confirm } from '@/components/ui/confirm-store'
import type { Device, DeviceCall, PcCommand } from '@/types/api'
import { tvControlLabel } from './tvControl'

export const isPaired = (d: Device) => d.station_id != null

/** Nama input HDMI yang dibuka tombol "Mulai Main" di TV. */
export function hdmiLabel(d: Device) {
  if (d.tv_control?.mode) return tvControlLabel(d)
  const inputs = list(d.hdmi_inputs)
  if (!d.hdmi_input_id) return inputs.length ? `Otomatis (${inputs[0].label})` : 'Otomatis'
  return inputs.find((i) => i.id === d.hdmi_input_id)?.label ?? 'Otomatis'
}

/**
 * Jalankan aksi perangkat: toast sukses/gagal, lalu muat ulang daftar TV dan
 * stasiun (nama TV & status online tampil juga di monitor).
 */
export function useDeviceRun() {
  const qc = useQueryClient()
  return useCallback(
    async (fn: () => Promise<unknown>, success: string, message?: string) => {
      try {
        await fn()
        toast.success(success, message)
        void qc.invalidateQueries({ queryKey: qk.devices })
        void useRealtime.getState().refresh()
        return true
      } catch (e) {
        toast.error('Gagal', errorMessage(e))
        return false
      }
    },
    [qc],
  )
}

/** Ringkasan spesifikasi PC, mis. "Intel i5 · 16 GB · RTX 3060". */
export function specsSummary(d: Device) {
  const s = d.specs
  if (!s) return '-'
  const parts = [s.cpu, s.ram_gb ? `${Math.round(s.ram_gb)} GB` : '', s.gpu].filter(Boolean)
  return parts.length ? parts.join(' · ') : '-'
}

const COMMAND_TEXT: Record<PcCommand, { title: string; message: string; ok: string; danger?: boolean }> = {
  lock: { title: 'Kunci', message: 'Layar PC langsung terkunci. Sesi yang berjalan tetap dihitung.', ok: 'PC dikunci' },
  unlock: { title: 'Buka', message: 'PC terbuka TANPA sesi dan tanpa tagihan — hanya untuk perawatan. Kunci lagi setelah selesai.', ok: 'PC dibuka untuk perawatan' },
  logoff: { title: 'Keluarkan akun', message: 'Semua aplikasi di PC ditutup dan akun Windows keluar.', ok: 'Akun Windows sedang keluar', danger: true },
  restart: { title: 'Restart', message: 'Pekerjaan yang belum disimpan di PC akan hilang.', ok: 'PC sedang dinyalakan ulang', danger: true },
  shutdown: { title: 'Matikan', message: 'PC dimatikan. Nyalakan lagi dengan tombol power.', ok: 'PC sedang dimatikan', danger: true },
}

/** Kirim perintah jarak jauh ke PC warnet (dengan konfirmasi). */
export function usePcCommand(d: Pick<Device, 'id' | 'name'>) {
  const run = useDeviceRun()
  return useCallback(
    async (command: PcCommand) => {
      const t = COMMAND_TEXT[command]
      if (command !== 'lock') {
        const ok = await confirm({ title: `${t.title} ${d.name}?`, message: t.message, confirmLabel: t.title, danger: t.danger })
        if (!ok) return false
      }
      return run(() => api.post(`/devices/${d.id}/command`, { command }), t.ok)
    },
    [d.id, d.name, run],
  )
}

/** Riwayat panggilan TV (semua status). Dimuat ulang saat ada panggilan baru. */
export const useCallHistory = () =>
  useQuery({ queryKey: [...qk.calls, 'history'], queryFn: async () => list(await api.get<DeviceCall[]>('/calls')) })
