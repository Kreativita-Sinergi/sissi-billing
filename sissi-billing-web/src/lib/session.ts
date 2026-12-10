import { queryClient } from '@/lib/queryClient'
import { useAuth } from '@/store/auth'

const STORAGE_KEY = 'sissi.auth'

/**
 * Jaga agar data satu akun tidak "terbawa" ke akun berikutnya:
 * - setiap kali token berganti (masuk, keluar, ganti akun) cache TanStack
 *   Query dibuang, jadi halaman memuat ulang data milik akun yang baru;
 * - semua tab mengikuti sesi yang sama: bila tab lain masuk/keluar, tab ini
 *   membaca ulang sesi dari localStorage, sehingga tab lama yang masih
 *   login sebagai pemilik tidak menimpa sesi admin (atau sebaliknya).
 * Dipanggil sekali saat aplikasi dimulai.
 */
export function installSessionSync() {
  const unsubscribe = useAuth.subscribe((state, prev) => {
    if (state.token !== prev.token) queryClient.clear()
  })
  const onStorage = (e: StorageEvent) => {
    if (e.key === STORAGE_KEY) void useAuth.persist.rehydrate()
  }
  window.addEventListener('storage', onStorage)
  return () => {
    unsubscribe()
    window.removeEventListener('storage', onStorage)
  }
}
