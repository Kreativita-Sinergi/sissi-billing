import { describe, expect, it } from 'vitest'
import { queryClient } from './queryClient'
import { installSessionSync } from './session'
import { useAuth } from '@/store/auth'
import type { User } from '@/types/api'

const user = (id: string): User => ({ id, name: id, username: id, role: 'owner', is_active: true, last_login_at: null, created_at: '' })

describe('session sync', () => {
  it('clears cached data when the account changes', () => {
    const stop = installSessionSync()
    useAuth.getState().signIn('token-pemilik', user('pemilik'), false, null)
    queryClient.setQueryData(['settings'], { business_name: 'Rental Pemilik' })
    useAuth.getState().signOut()
    expect(queryClient.getQueryData(['settings'])).toBeUndefined()

    useAuth.getState().signIn('token-admin', user('admin'), false, null)
    queryClient.setQueryData(['dashboard'], { revenue_today: 1 })
    useAuth.getState().signIn('token-lain', user('lain'), false, null)
    expect(queryClient.getQueryData(['dashboard'])).toBeUndefined()
    stop()
  })
})
