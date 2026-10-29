import { describe, expect, it } from 'vitest'
import { isPlatformOnly } from '@/store/auth'
import { afterLoginPath, NAV, navFor, navVisible, PLATFORM_HOME } from './nav'

const SISSI = ['/admin', '/admin/rental', '/admin/pengumuman', '/admin/tim', '/admin/log', '/admin/pengaturan']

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
    expect(paths(true, true, true)).toEqual(SISSI)
    // Pemilik rental: semua menu rental, tanpa Admin Sissi.
    const owner = paths(true, false)
    expect(owner).toContain('/')
    expect(owner).toContain('/laporan')
    expect(owner).not.toContain('/admin')
    // Admin yang masih di rental: menu rental + Admin Sissi.
    expect(paths(true, true)).toEqual([...owner, ...SISSI])
    expect(paths(false, false)).not.toContain('/laporan')
  })

  it('menu aktif untuk alamat admin', () => {
    expect(navFor('/admin')?.label).toBe('Beranda admin')
    expect(navFor('/admin/rental')?.path).toBe('/admin/rental')
    expect(navFor('/admin/rental/7b8c')?.path).toBe('/admin/rental')
    expect(navFor('/admin/log')?.path).toBe('/admin/log')
    expect(navFor('/administrasi')).toBeUndefined()
    expect(navFor('/')?.label).toBe('Beranda')
    expect(navFor('/monitor')?.path).toBe('/monitor')
  })

  it('setelah login: admin selalu ke /admin', () => {
    expect(PLATFORM_HOME).toBe('/admin')
    for (const ke of [null, '', '/', '/monitor', '/pengaturan', '/administrasi', '//evil.example.com', 'https://evil.example.com']) {
      expect(afterLoginPath(ke, true)).toBe('/admin')
    }
    expect(afterLoginPath('/admin', true)).toBe('/admin')
    expect(afterLoginPath('/admin?status=trial', true)).toBe('/admin?status=trial')
    expect(afterLoginPath('/admin/rental/abc', true)).toBe('/admin/rental/abc')
    // Rental: kembali ke halaman semula, jalur luar diabaikan.
    expect(afterLoginPath('/monitor', false)).toBe('/monitor')
    expect(afterLoginPath('/admin', false)).toBe('/admin')
    expect(afterLoginPath('//evil.example.com', false)).toBe('/')
    expect(afterLoginPath(null, false)).toBe('/')
  })
})
