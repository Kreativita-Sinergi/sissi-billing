import { describe, expect, it } from 'vitest'
import { isPlatformOnly } from '@/store/auth'
import { afterLoginPath, NAV, navVisible, PLATFORM_HOME } from './nav'

const paths = (isOwner: boolean, isPlatformAdmin: boolean, platformOnly = false) =>
  NAV.filter((n) => navVisible(n, isOwner, isPlatformAdmin, platformOnly)).map((n) => n.path)

describe('sesi khusus Admin Sissi', () => {
  it('hanya admin platform di tenant platform', () => {
    expect(isPlatformOnly({ is_platform_admin: true }, { is_platform: true })).toBe(true)
    // Admin di rental (server lama) atau pemilik rental biasa: menu rental biasa.
    expect(isPlatformOnly({ is_platform_admin: true }, { is_platform: false })).toBe(false)
    expect(isPlatformOnly({ is_platform_admin: true }, null)).toBe(false)
    expect(isPlatformOnly({ is_platform_admin: false }, { is_platform: true })).toBe(false)
    expect(isPlatformOnly(null, { is_platform: true })).toBe(false)
  })

  it('menu: hanya Admin Sissi', () => {
    expect(paths(true, true, true)).toEqual(['/admin'])
    // Pemilik rental: semua menu rental, tanpa Admin Sissi.
    const owner = paths(true, false)
    expect(owner).toContain('/')
    expect(owner).toContain('/laporan')
    expect(owner).not.toContain('/admin')
    // Admin yang masih di rental: menu rental + Admin Sissi.
    expect(paths(true, true)).toEqual([...owner, '/admin'])
    expect(paths(false, false)).not.toContain('/laporan')
  })

  it('setelah login: admin selalu ke /admin', () => {
    expect(PLATFORM_HOME).toBe('/admin')
    for (const ke of [null, '', '/', '/monitor', '/pengaturan', '/administrasi', '//evil.example.com', 'https://evil.example.com']) {
      expect(afterLoginPath(ke, true)).toBe('/admin')
    }
    expect(afterLoginPath('/admin', true)).toBe('/admin')
    expect(afterLoginPath('/admin?status=trial', true)).toBe('/admin?status=trial')
    // Rental: kembali ke halaman semula, jalur luar diabaikan.
    expect(afterLoginPath('/monitor', false)).toBe('/monitor')
    expect(afterLoginPath('/admin', false)).toBe('/admin')
    expect(afterLoginPath('//evil.example.com', false)).toBe('/')
    expect(afterLoginPath(null, false)).toBe('/')
  })
})
