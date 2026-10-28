// Alamat server API. Urutannya: pilihan di layar login (localStorage) →
// VITE_API_URL saat build (web di Vercel: https://apibilling.sissi.id) →
// origin halaman (web disajikan server Go itu sendiri, mis. di PC rental).

const KEY = 'sissi.server_url'

/** `192.168.1.5` → `http://192.168.1.5:8080`; `billing.sissi.id` → `https://billing.sissi.id`. */
export function normalizeServerUrl(input: string): string {
  let url = input.trim().replace(/\/+$/, '')
  if (!url) return ''
  if (!url.includes('://')) {
    const host = url.split(':')[0]
    const local = /^\d{1,3}(\.\d{1,3}){3}$/.test(host) || host === 'localhost'
    url = `${local ? 'http' : 'https'}://${url}`
  }
  try {
    const u = new URL(url)
    if (!u.hostname) return ''
    if (u.protocol === 'http:' && !u.port) return `http://${u.hostname}:8080`
    return u.port ? `${u.protocol}//${u.hostname}:${u.port}` : `${u.protocol}//${u.hostname}`
  } catch {
    return ''
  }
}

const BUILD_DEFAULT = normalizeServerUrl(import.meta.env.VITE_API_URL ?? '')

/** '' = origin halaman ini (atau proxy dev Vite). */
export function getServerUrl(): string {
  try {
    return localStorage.getItem(KEY) ?? BUILD_DEFAULT
  } catch {
    return BUILD_DEFAULT
  }
}

export function setServerUrl(url: string) {
  // Kosong / sama dengan bawaan = kembali ke bawaan (tidak disimpan).
  const normalized = normalizeServerUrl(url) || BUILD_DEFAULT
  const isDefault = normalized === BUILD_DEFAULT || (!BUILD_DEFAULT && normalized === window.location.origin)
  try {
    if (isDefault) localStorage.removeItem(KEY)
    else localStorage.setItem(KEY, normalized)
  } catch {
    // mode privat: pakai bawaan
  }
  return isDefault ? BUILD_DEFAULT : normalized
}

/** Alamat yang ditampilkan ke pengguna. */
export const displayServer = () => getServerUrl() || window.location.origin

export function apiBase() {
  return `${getServerUrl()}/api/v1`
}

export function wsUrl(path: string, token: string) {
  const base = getServerUrl() || window.location.origin
  const u = new URL(`${base}/api/v1${path}`)
  u.protocol = u.protocol === 'https:' ? 'wss:' : 'ws:'
  u.searchParams.set('token', token)
  return u.toString()
}
