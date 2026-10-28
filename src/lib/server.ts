// Alamat server API: VITE_API_URL saat build (web di Vercel:
// https://apibilling.sissi.id), atau origin halaman bila kosong (web
// disajikan server Go itu sendiri, mis. di PC rental).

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

// Dulu alamat server bisa diganti di layar login dan disimpan di browser.
// Sekarang kasir sepenuhnya online, jadi selalu memakai alamat bawaan build;
// sisa pilihan lama dibuang supaya tidak menyangkut ke server yang salah.
try {
  localStorage.removeItem(KEY)
} catch {
  // abaikan
}

/** '' = origin halaman ini (web disajikan server Go / proxy dev Vite). */
export const getServerUrl = (): string => BUILD_DEFAULT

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
