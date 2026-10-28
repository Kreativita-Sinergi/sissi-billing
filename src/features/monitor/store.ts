import { create } from 'zustand'

export type MonitorDialog = 'start' | 'extend' | 'order' | 'move' | 'message' | 'checkout'

interface MonitorUi {
  /** Stasiun yang panel detailnya terbuka. */
  detailId: string | null
  dialog: { kind: MonitorDialog; stationId: string } | null
  /** Stasiun yang sedang menunggu respons aksi (cegah klik ganda). */
  busy: Record<string, boolean>
  openDetail: (id: string) => void
  closeDetail: () => void
  open: (kind: MonitorDialog, stationId: string) => void
  close: () => void
  setBusy: (id: string, on: boolean) => void
}

export const useMonitorUi = create<MonitorUi>()((set) => ({
  detailId: null,
  dialog: null,
  busy: {},
  openDetail: (id) => set({ detailId: id }),
  closeDetail: () => set({ detailId: null }),
  open: (kind, stationId) => set({ dialog: { kind, stationId } }),
  close: () => set({ dialog: null }),
  setBusy: (id, on) => set((s) => ({ busy: { ...s.busy, [id]: on } })),
}))
