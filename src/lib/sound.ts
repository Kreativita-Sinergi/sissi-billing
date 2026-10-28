// Bunyi notifikasi kasir (sama dengan aplikasi Flutter): panggilan TV, sisa
// waktu, waktu habis, pembayaran. Bisa dimatikan di Pengaturan → PC kasir ini.

export type AppSound = 'call' | 'warning' | 'timeup' | 'success'

const KEY = 'sissi.sound_enabled'
const cache = new Map<AppSound, HTMLAudioElement>()

export function soundEnabled() {
  try {
    return localStorage.getItem(KEY) !== '0'
  } catch {
    return true
  }
}

export function setSoundEnabled(on: boolean) {
  try {
    localStorage.setItem(KEY, on ? '1' : '0')
  } catch {
    // abaikan
  }
}

export function playSound(sound: AppSound, force = false) {
  if (!force && !soundEnabled()) return
  let audio = cache.get(sound)
  if (!audio) {
    audio = new Audio(`/${sound}.wav`)
    cache.set(sound, audio)
  }
  audio.currentTime = 0
  // Browser menolak autoplay sebelum ada interaksi; cukup diam saja.
  audio.play().catch(() => {})
}
