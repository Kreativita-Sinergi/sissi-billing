import { useQuery, useQueryClient } from '@tanstack/react-query'
import { useCallback } from 'react'
import { api, errorMessage, list } from '@/api/client'
import { qk } from '@/api/hooks'
import { toast } from '@/components/ui/toast'
import { useRealtime } from '@/store/realtime'
import type { Device, DeviceCall } from '@/types/api'

export const isPaired = (d: Device) => d.station_id != null

/** Nama input HDMI yang dibuka tombol "Mulai Main" di TV. */
export function hdmiLabel(d: Device) {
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

/** Riwayat panggilan TV (semua status). Dimuat ulang saat ada panggilan baru. */
export const useCallHistory = () =>
  useQuery({ queryKey: [...qk.calls, 'history'], queryFn: async () => list(await api.get<DeviceCall[]>('/calls')) })
