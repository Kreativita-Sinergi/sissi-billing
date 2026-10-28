import { create } from 'zustand'
import { persist } from 'zustand/middleware'
import type { User } from '@/types/api'

interface AuthState {
  token: string | null
  user: User | null
  /** Login terakhir memakai password bawaan/lemah → wajib ganti. */
  mustChangePassword: boolean
  signIn: (token: string, user: User, mustChangePassword: boolean) => void
  updateUser: (user: User) => void
  clearMustChange: () => void
  signOut: () => void
}

export const useAuth = create<AuthState>()(
  persist(
    (set) => ({
      token: null,
      user: null,
      mustChangePassword: false,
      signIn: (token, user, mustChangePassword) => set({ token, user, mustChangePassword }),
      updateUser: (user) => set({ user }),
      clearMustChange: () => set({ mustChangePassword: false }),
      signOut: () => set({ token: null, user: null, mustChangePassword: false }),
    }),
    { name: 'sissi.auth' },
  ),
)

export const useIsOwner = () => useAuth((s) => s.user?.role === 'owner')
