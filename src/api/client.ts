import axios, { AxiosError, type AxiosRequestConfig } from 'axios'
import type { ApiEnvelope } from '@/types/api'
import { apiBase } from '@/lib/server'
import { useAuth } from '@/store/auth'

/** Galat API dengan pesan yang siap ditampilkan ke kasir. */
export class ApiError extends Error {
  readonly status: number
  readonly isNetwork: boolean
  constructor(message: string, status = 0, isNetwork = false) {
    super(message)
    this.status = status
    this.isNetwork = isNetwork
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
  (err: AxiosError<{ message?: string; error?: { details?: string } }>) => {
    if (!err.response) {
      throw new ApiError('Server tidak terjangkau. Periksa koneksi ke server billing.', 0, true)
    }
    const status = err.response.status
    // Token kedaluwarsa / dicabut: kembali ke login.
    if (status === 401 && !err.config?.url?.includes('/auth/login')) useAuth.getState().signOut()
    const body = err.response.data
    const message = body?.message || body?.error?.details || `Permintaan gagal (${status})`
    throw new ApiError(message, status)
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
