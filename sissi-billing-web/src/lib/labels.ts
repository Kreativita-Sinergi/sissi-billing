import type { CallKind, DeviceCall, StationStatus } from '@/types/api'
import type { Tone } from '@/components/ui/badges'

export const callKindLabel = (k: CallKind | string) =>
  ({ help: 'Minta bantuan', order: 'Pesan makanan', extend: 'Tambah waktu', other: 'Lainnya' })[k as CallKind] ?? k

/** Pesan dari TV sering sudah diawali jenisnya ("Tambah waktu: 1 Jam"). */
export function callText(c: DeviceCall) {
  const kind = callKindLabel(c.kind)
  if (!c.message) return kind
  return c.message.toLowerCase().startsWith(kind.toLowerCase()) ? c.message : `${kind}: ${c.message}`
}

export const statusLabel: Record<StationStatus, string> = {
  idle: 'Kosong',
  running: 'Sedang Main',
  paused: 'Dijeda',
  ended: 'Waktu Habis',
  maintenance: 'Perawatan',
}

export const statusTone: Record<StationStatus, Tone> = {
  idle: 'primary',
  running: 'success',
  paused: 'warning',
  ended: 'danger',
  maintenance: 'neutral',
}
