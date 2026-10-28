import { useQuery } from '@tanstack/react-query'
import { AlertOctagon, Clock3, X } from 'lucide-react'
import { useState } from 'react'
import { api } from '@/api/client'
import { useNow } from '@/hooks/useNow'
import { contactHref } from '@/lib/contact'
import { dismissTrialToday, localDayKey, trialDaysLeft, trialDismissedToday, trialLabel } from '@/lib/tenant'
import { cn } from '@/lib/utils'
import { useAuth } from '@/store/auth'
import type { MeResponse, Tenant, User } from '@/types/api'

/** Segarkan profil & rental (sisa masa coba, status) setiap aplikasi dibuka. */
function useMeSync() {
  useQuery({
    queryKey: ['auth', 'me'],
    queryFn: async () => {
      const me = await api.get<MeResponse>('/auth/me')
      const user: User = 'user' in me ? me.user : me
      const tenant: Tenant | null | undefined = me.tenant
      const st = useAuth.getState()
      if (user?.id) st.updateUser(user)
      // `undefined` = server lama tanpa tenant: biarkan yang tersimpan.
      if (tenant !== undefined) st.setTenant(tenant)
      return me
    },
    staleTime: 5 * 60_000,
    refetchInterval: 30 * 60_000,
  })
}

/** Pita tipis di atas halaman: masa coba (bisa ditutup per hari) atau rental ditangguhkan. */
export function TenantBanner() {
  useMeSync()
  const tenant = useAuth((s) => s.tenant)
  const suspendedMessage = useAuth((s) => s.suspendedMessage)
  const now = useNow(60_000)
  const today = localDayKey(new Date(now))
  // Hari saat banner ditutup; ganti hari → muncul lagi.
  const [dismissedOn, setDismissedOn] = useState<string | null>(() => (trialDismissedToday() ? localDayKey() : null))

  const contact = contactHref()

  // Tenant platform (Admin Sissi) bukan rental: tanpa masa coba / penangguhan.
  if (tenant?.is_platform) return null

  if (tenant?.status === 'suspended' || suspendedMessage) {
    return (
      <div role="alert" className="flex shrink-0 items-center gap-2.5 bg-danger px-4 py-2 sm:px-7 text-[13px] font-semibold text-white">
        <AlertOctagon className="size-4 shrink-0" />
        <span className="min-w-0 flex-1">
          {suspendedMessage && /ditangguhkan/i.test(suspendedMessage) ? (
            <b className="font-extrabold">{suspendedMessage}</b>
          ) : (
            <>
              <b className="font-extrabold">Akun rental ditangguhkan.</b> {suspendedMessage || 'Beberapa fitur tidak bisa dipakai sampai langganan diaktifkan.'}
            </>
          )}
        </span>
        {contact ? (
          <a href={contact} target="_blank" rel="noreferrer" className="shrink-0 rounded-lg bg-white/15 px-2.5 py-1 font-extrabold hover:bg-white/25">
            Hubungi kami
          </a>
        ) : null}
      </div>
    )
  }

  if (tenant?.status !== 'trial' || dismissedOn === today) return null
  const days = trialDaysLeft(tenant, now)
  const urgent = days != null && days <= 3

  return (
    <div
      role="status"
      className={cn(
        'flex shrink-0 items-center gap-2.5 px-4 py-2 sm:px-7 text-[13px] font-semibold',
        urgent ? 'bg-danger text-white' : 'border-b border-primary-soft bg-peach text-primary-dark',
      )}
    >
      <Clock3 className="size-4 shrink-0" />
      <span className="min-w-0 flex-1 truncate">
        <b className="font-extrabold">{trialLabel(days)}</b>
        <span className={cn('ml-1.5', urgent ? 'text-white/90' : 'text-primary-dark/80')}>
          {urgent ? '· Hubungi kami supaya rental tetap berjalan tanpa jeda.' : '· Semua fitur terbuka. Hubungi kami untuk harga langganan.'}
        </span>
      </span>
      {contact ? (
        <a href={contact} target="_blank" rel="noreferrer" className={cn('shrink-0 rounded-lg px-2.5 py-1 font-extrabold', urgent ? 'bg-white/15 hover:bg-white/25' : 'bg-white hover:bg-primary-light')}>
          Hubungi kami
        </a>
      ) : null}
      <button
        type="button"
        onClick={() => {
          dismissTrialToday()
          setDismissedOn(today)
        }}
        className={cn('shrink-0 rounded-md p-1', urgent ? 'hover:bg-white/15' : 'hover:bg-primary-soft')}
        aria-label="Tutup pengingat masa coba untuk hari ini"
      >
        <X className="size-4" />
      </button>
    </div>
  )
}
