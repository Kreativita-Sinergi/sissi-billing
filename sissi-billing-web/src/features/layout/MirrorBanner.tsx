import { Eye } from 'lucide-react'
import { useAuth } from '@/store/auth'

/**
 * Rental di cloud yang menyalin server lokal di rental: hanya bisa dipantau.
 * Semua perubahan (mulai sesi, bayar, ubah tarif, …) dilakukan di kasir rental.
 */
export function MirrorBanner() {
  const mirror = useAuth((s) => s.tenant?.sync_mode === 'mirror')
  if (!mirror) return null
  return (
    <div role="status" className="flex shrink-0 items-center gap-2.5 bg-info px-4 py-2 text-[13px] font-semibold text-white sm:px-7">
      <Eye className="size-4 shrink-0" />
      <span className="min-w-0 flex-1">
        <b className="font-extrabold">Mode pantau.</b> Data disalin dari server di rental secara otomatis; ubah data lewat kasir di rental.
      </span>
    </div>
  )
}
