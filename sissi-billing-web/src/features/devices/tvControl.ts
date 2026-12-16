import type { Device, TvCommandName, TvControl, TvControlMode, TvStep } from '@/types/api'

export const TV_COMMANDS: { key: TvCommandName; label: string; hint: string; power?: boolean }[] = [
  { key: 'ps', label: 'Pindah ke PlayStation', hint: 'Dikirim saat sesi mulai' },
  { key: 'billing', label: 'Kembali ke billing', hint: 'Dikirim saat waktu habis atau sesi dihentikan' },
  { key: 'on', label: 'Nyalakan TV', hint: 'Opsional', power: true },
  { key: 'off', label: 'Matikan TV', hint: 'Opsional', power: true },
]

export const TV_MODES: { value: TvControlMode; title: string; text: string }[] = [
  { value: '', title: 'Android TV langsung', text: 'Sissi terpasang di TV-nya sendiri dan PS dicolok ke TV itu.' },
  { value: 'broadlink', title: 'Alat IR Broadlink', text: 'Sissi di STB / TV box. Tombol remote direkam dari sini. Paling mudah.' },
  { value: 'http', title: 'Perintah HTTP', text: 'Tasmota IR, ESPHome, Home Assistant, pengendali CEC, atau HDMI switch.' },
  { value: 'cec', title: 'HDMI-CEC dari STB', text: 'Tanpa alat tambahan, tapi hanya jalan di STB yang ter-root. Eksperimental.' },
  { value: 'manual', title: 'Manual dengan remote', text: 'Layar dipindah sendiri oleh kasir atau pemain.' },
]

/** Versi aplikasi TV pertama yang mengerti kontrol TV eksternal. */
const MIN_APP = [1, 2, 0]

export function supportsTvControl(appVersion: string) {
  const v = appVersion.split('+')[0].split('.').map(Number)
  if (v.length < 2 || v.some(Number.isNaN)) return false
  for (let i = 0; i < 3; i++) {
    const diff = (v[i] ?? 0) - MIN_APP[i]
    if (diff) return diff > 0
  }
  return true
}

export const usesAppInputs = (mode: TvControlMode) => mode === ''

export function tvControlLabel(d: Device) {
  return TV_MODES.find((m) => m.value === (d.tv_control?.mode ?? ''))?.title ?? ''
}

export const emptyControl: TvControl = { mode: '', commands: {} }

/** Isi permintaan: token hanya dikirim bila diubah, langkah HTTP kosong dibuang. */
export function controlPayload(c: TvControl, token: string | null) {
  const commands = Object.fromEntries(
    Object.entries(c.commands ?? {})
      .map(([k, steps]) => [k, steps.filter((s) => (c.mode === 'http' ? s.url?.trim() : s.code))] as const)
      .filter(([, steps]) => steps.length),
  )
  return {
    mode: c.mode,
    host: c.host?.trim() ?? '',
    ps_port: c.ps_port ?? 0,
    stb_port: c.stb_port ?? 0,
    power_toggle: c.power_toggle ?? false,
    wake_delay_sec: c.wake_delay_sec ?? 8,
    commands,
    ...(token != null ? { token: token.trim() } : {}),
  }
}

/** Yang kurang sebelum pengaturan berguna; null = lengkap. */
export function controlProblem(c: TvControl): string | null {
  if (c.mode === 'broadlink' && !c.host?.trim()) return 'Isi alamat IP alat IR, atau tekan Cari alat.'
  if (c.mode === 'cec' && (!c.ps_port || !c.stb_port || c.ps_port === c.stb_port)) return 'Pilih port HDMI PlayStation dan STB yang berbeda.'
  if (c.mode === 'broadlink' || c.mode === 'http') {
    const p = controlPayload(c, null).commands as Record<string, TvStep[]>
    if (!p.ps || !p.billing) return 'Atur perintah “Pindah ke PlayStation” dan “Kembali ke billing” dulu.'
  }
  return null
}
