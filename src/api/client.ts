import axios, { AxiosError, type AxiosRequestConfig } from 'axios'
import type { ApiEnvelope } from '@/types/api'
import { apiBase } from '@/lib/server'
import { isSuspendedError } from '@/lib/tenant'
import { toast } from '@/components/ui/toast'
import { useAuth } from '@/store/auth'

/** Galat API dengan pesan yang siap ditampilkan ke kasir. */
export class ApiError extends Error {
  readonly status: number
  readonly isNetwork: boolean
  /** `error.code` dari server (mis. FORBIDDEN, VALIDATION_ERROR). */
  readonly code: string | undefined
  constructor(message: string, status = 0, isNetwork = false, code?: string) {
    super(message)
    this.status = status
    this.isNetwork = isNetwork
    this.code = code
  }
}

export const http = axios.create({ timeout: 20000 })

http.interceptors.request.use((config) => {
  // Panggilan di luar /api/v1 (mis. /health) mengirim baseURL sendiri.
  if (config.baseURL === undefined) config.baseURL = apiBase()
  const token = useAuth.getState().token
  if (token) config.headers.Authorization = `Bearer ${token}`
  return config
})

http.interceptors.response.use(
  (res) => res,
  (err: AxiosError<{ message?: string; error?: { code?: string; details?: string } }>) => {
    if (!err.response) {
      throw new ApiError('Server tidak terjangkau. Periksa koneksi ke server billing.', 0, true)
    }
    const status = err.response.status
    const url = err.config?.url ?? ''
    const publicAuth = url.includes('/auth/login') || url.includes('/auth/register')
    // Token kedaluwarsa / dicabut: kembali ke login.
    if (status === 401 && !publicAuth) useAuth.getState().signOut()
    const body = err.response.data
    const message = body?.message || body?.error?.details || `Permintaan gagal (${status})`
    const code = body?.error?.code
    // Rental ditangguhkan: tampilkan sekali dengan jelas, bukan galat kecil per tombol.
    if (!publicAuth && isSuspendedError(status, code, message)) {
      useAuth.getState().markSuspended(message)
      toast.error('Akun rental ditangguhkan', message, { id: 'tenant-suspended', durationMs: 12000 })
    }
    // Trial/langganan habis dan pemblokiran menyala (402): tandai rental supaya
    // banner langsung tampil, dan beri tahu sekali saja.
    if (status === 402 && (code === 'TRIAL_EXPIRED' || code === 'SUBSCRIPTION_EXPIRED')) {
      const st = useAuth.getState()
      if (st.tenant) st.setTenant({ ...st.tenant, access: code === 'TRIAL_EXPIRED' ? 'trial_expired' : 'subscription_expired' })
      toast.error(code === 'TRIAL_EXPIRED' ? 'Masa coba berakhir' : 'Langganan habis', message, { id: 'tenant-expired', durationMs: 10000 })
    }
    // Rental di cloud yang menyalin server lokal: hanya bisa dipantau.
    if (code === 'MIRROR_READ_ONLY') {
      const st = useAuth.getState()
      if (st.tenant && st.tenant.sync_mode !== 'mirror') st.setTenant({ ...st.tenant, sync_mode: 'mirror' })
      toast.error('Mode pantau', message, { id: 'mirror-read-only', durationMs: 8000 })
    }
    throw new ApiError(message, status, false, code)
  },
)

async function unwrap<T>(p: Promise<{ data: ApiEnvelope<T> }>): Promise<T> {
  const { data } = await p
  if (!data.status) throw new ApiError(data.message || 'Permintaan gagal')
  return data.data
}

export const api = {
  get: <T>(url: string, params?: AxiosRequestConfig['params']) => unwrap<T>(http.get(url, { params })),
  post: <T>(url: string, body?: unknown) => unwrap<T>(http.post(url, body ?? {})),
  put: <T>(url: string, body?: unknown) => unwrap<T>(http.put(url, body ?? {})),
  patch: <T>(url: string, body?: unknown) => unwrap<T>(http.patch(url, body ?? {})),
  del: <T = unknown>(url: string) => unwrap<T>(http.delete(url)),
  /** Seluruh amplop (untuk `pagination` / `summary`). */
  raw: async <T>(url: string, params?: AxiosRequestConfig['params']) => (await http.get<ApiEnvelope<T>>(url, { params })).data,
}

/** Daftar dari Go bisa `null` bila kosong. */
export const list = <T>(v: T[] | null | undefined): T[] => v ?? []

export function errorMessage(e: unknown) {
  if (e instanceof ApiError) return e.message
  if (e instanceof Error) return e.message
  return 'Terjadi kesalahan'
}
