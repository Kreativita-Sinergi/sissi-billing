import { create } from 'zustand'
import { persist } from 'zustand/middleware'
import type { Tenant, User } from '@/types/api'

interface AuthState {
  token: string | null
  user: User | null
  /** Rental milik akun ini (null pada server lama tanpa multi-tenant). */
  tenant: Tenant | null
  /** Pesan dari server bila rental ditangguhkan (403). Tidak disimpan. */
  suspendedMessage: string | null
  /** Login terakhir memakai password bawaan/lemah → wajib ganti. */
  mustChangePassword: boolean
  signIn: (token: string, user: User, mustChangePassword: boolean, tenant?: Tenant | null) => void
  updateUser: (user: User) => void
  setTenant: (tenant: Tenant | null) => void
  markSuspended: (message: string) => void
  clearMustChange: () => void
  signOut: () => void
}

export const useAuth = create<AuthState>()(
  persist(
    (set) => ({
      token: null,
      user: null,
      tenant: null,
      suspendedMessage: null,
      mustChangePassword: false,
      signIn: (token, user, mustChangePassword, tenant = null) => set({ token, user, mustChangePassword, tenant, suspendedMessage: null }),
      updateUser: (user) => set({ user }),
      setTenant: (tenant) => set((s) => ({ tenant, suspendedMessage: tenant?.status === 'suspended' ? s.suspendedMessage : null })),
      markSuspended: (message) => set((s) => ({ suspendedMessage: message, tenant: s.tenant ? { ...s.tenant, status: 'suspended' } : s.tenant })),
      clearMustChange: () => set({ mustChangePassword: false }),
      signOut: () => set({ token: null, user: null, tenant: null, suspendedMessage: null, mustChangePassword: false }),
    }),
    {
      name: 'sissi.auth',
      partialize: (s) => ({ token: s.token, user: s.user, tenant: s.tenant, mustChangePassword: s.mustChangePassword }),
    },
  ),
)

export const useIsOwner = () => useAuth((s) => s.user?.role === 'owner')

/** Akun tim Sissi: boleh membuka halaman Admin Sissi (/admin). */
export const useIsPlatformAdmin = () => useAuth((s) => !!s.user?.is_platform_admin)

/**
 * Sesi "khusus admin": akun Admin Sissi di tenant platform (bukan rental).
 * Hanya halaman Admin Sissi yang tampil; tanpa shift, panggilan TV, trial,
 * onboarding, maupun WebSocket monitor. Admin Sissi yang (di server lama)
 * masih berada di rental tetap melihat menu rental seperti biasa.
 */
export const isPlatformOnly = (user: Pick<User, 'is_platform_admin'> | null | undefined, tenant: Pick<Tenant, 'is_platform'> | null | undefined) =>
  !!user?.is_platform_admin && !!tenant?.is_platform

export const useIsPlatformOnly = () => useAuth((s) => isPlatformOnly(s.user, s.tenant))
