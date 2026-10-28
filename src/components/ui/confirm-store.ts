import { create } from 'zustand'

export interface ConfirmOptions {
  title: string
  message?: string
  confirmLabel?: string
  danger?: boolean
}

interface ConfirmState {
  current: (ConfirmOptions & { resolve: (ok: boolean) => void }) | null
}

export const useConfirmStore = create<ConfirmState>(() => ({ current: null }))

/** `if (await confirm({...}))` — dialog konfirmasi berbasis promise (dirender oleh ConfirmHost). */
export function confirm(options: ConfirmOptions) {
  return new Promise<boolean>((resolve) => useConfirmStore.setState({ current: { ...options, resolve } }))
}
