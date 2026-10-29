import { useQuery } from '@tanstack/react-query'
import { resolveContactHref } from '@/lib/contact'
import { apiBase } from '@/lib/server'
import type { ApiEnvelope, PublicConfig } from '@/types/api'

// Pengaturan publik dari Admin Sissi (`GET /public/config`, tanpa login):
// kontak, catatan harga, dan lama trial. Sengaja memakai fetch biasa (tanpa
// token & tanpa interceptor axios) dan boleh gagal: pemanggil memakai nilai
// bawaan bila data tidak ada.

export async function fetchPublicConfig(signal?: AbortSignal): Promise<PublicConfig> {
  // Batas waktu pendek: halaman depan tidak boleh menunggu server lama.
  const ctrl = new AbortController()
  const timer = setTimeout(() => ctrl.abort(), 6000)
  signal?.addEventListener('abort', () => ctrl.abort(), { once: true })
  try {
    const res = await fetch(`${apiBase()}/public/config`, { signal: ctrl.signal, headers: { Accept: 'application/json' } })
    if (!res.ok) throw new Error(`public config ${res.status}`)
    const body = (await res.json()) as ApiEnvelope<PublicConfig>
    if (!body?.status || !body.data) throw new Error('public config kosong')
    return body.data
  } finally {
    clearTimeout(timer)
  }
}

export const usePublicConfig = () =>
  useQuery({
    queryKey: ['public-config'],
    queryFn: ({ signal }) => fetchPublicConfig(signal),
    staleTime: 5 * 60_000,
    gcTime: 30 * 60_000,
    retry: 1,
    refetchOnWindowFocus: false,
  })

/** Tautan "Hubungi kami" (WhatsApp dari server, atau VITE_CONTACT_URL). */
export function useContactHref() {
  return resolveContactHref(usePublicConfig().data)
}
