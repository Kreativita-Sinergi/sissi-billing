import { create } from 'zustand'

export type MonitorDialog = 'start' | 'extend' | 'order' | 'move' | 'message' | 'checkout' | 'prepay'

interface MonitorUi {
  /** Stasiun yang panel detailnya terbuka. */
  detailId: string | null
  /** packageId: paket yang dibayar di muka (dialog 'prepay'). */
  dialog: { kind: MonitorDialog; stationId: string; packageId?: string } | null
  /** Stasiun yang sedang menunggu respons aksi (cegah klik ganda). */
  busy: Record<string, boolean>
  openDetail: (id: string) => void
  closeDetail: () => void
  open: (kind: MonitorDialog, stationId: string, packageId?: string) => void
  close: () => void
  setBusy: (id: string, on: boolean) => void
}

export const useMonitorUi = create<MonitorUi>()((set) => ({
  detailId: null,
  dialog: null,
  busy: {},
  openDetail: (id) => set({ detailId: id }),
  closeDetail: () => set({ detailId: null }),
  open: (kind, stationId, packageId) => set({ dialog: { kind, stationId, packageId } }),
  close: () => set({ dialog: null }),
  setBusy: (id, on) => set((s) => ({ busy: { ...s.busy, [id]: on } })),
}))
