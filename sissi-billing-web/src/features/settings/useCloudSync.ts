import { useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { api, errorMessage } from '@/api/client'
import { confirm } from '@/components/ui/confirm-store'
import { toast } from '@/components/ui/toast'
import type { SyncStatus } from '@/types/sync'

export const SYNC_KEY = ['sync', 'status'] as const

/** Aksi sinkron: toast + perbarui status. */
export function useSyncActions() {
  const qc = useQueryClient()
  const [busy, setBusy] = useState(false)
  const [key, setKey] = useState<string | null>(null)

  const run = async (fn: () => Promise<unknown>, ok: string) => {
    setBusy(true)
    try {
      const out = await fn()
      if (out && typeof out === 'object' && 'local' in out) qc.setQueryData(SYNC_KEY, out as SyncStatus)
      else void qc.invalidateQueries({ queryKey: SYNC_KEY })
      toast.success(ok)
      return true
    } catch (e) {
      toast.error('Gagal', errorMessage(e))
      return false
    } finally {
      setBusy(false)
    }
  }

  const createKey = async (linked: boolean) => {
    if (
      linked &&
      !(await confirm({
        title: 'Buat kunci baru?',
        message: 'Kunci lama langsung tidak berlaku. Server lokal harus disambungkan ulang dengan kunci baru.',
        confirmLabel: 'Buat kunci',
      }))
    )
      return
    setBusy(true)
    try {
      const out = await api.post<{ sync_key: string }>('/sync/key')
      setKey(out.sync_key)
      void qc.invalidateQueries({ queryKey: SYNC_KEY })
    } catch (e) {
      toast.error('Gagal', errorMessage(e))
    } finally {
      setBusy(false)
    }
  }

  return { busy, key, run, createKey }
}

export type SyncActions = ReturnType<typeof useSyncActions>
