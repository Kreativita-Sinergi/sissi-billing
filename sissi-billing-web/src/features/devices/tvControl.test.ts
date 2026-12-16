import { describe, expect, it } from 'vitest'
import { controlPayload, controlProblem, supportsTvControl } from './tvControl'

describe('kontrol TV', () => {
  it('mengenali versi aplikasi yang mendukung', () => {
    expect(['1.2.0', '1.2.0+3', '1.10.0', '2.0.0'].every(supportsTvControl)).toBe(true)
    expect(['', '1.1.9', '1.0.0', 'dev'].some(supportsTvControl)).toBe(false)
  })

  it('membuang langkah kosong dan hanya mengirim token yang diubah', () => {
    const c = { mode: 'http' as const, commands: { ps: [{ url: 'http://a/' }, { url: ' ' }], on: [{ url: '' }] } }
    expect(controlPayload(c, null).commands).toEqual({ ps: [{ url: 'http://a/' }] })
    expect(controlPayload(c, null)).not.toHaveProperty('token')
    expect(controlPayload(c, '')).toHaveProperty('token', '')
  })

  it('memberi tahu isian yang kurang', () => {
    expect(controlProblem({ mode: '', commands: {} })).toBeNull()
    expect(controlProblem({ mode: 'manual', commands: {} })).toBeNull()
    expect(controlProblem({ mode: 'broadlink', commands: {} })).toContain('alamat IP')
    expect(controlProblem({ mode: 'cec', ps_port: 1, stb_port: 1, commands: {} })).toContain('berbeda')
    expect(controlProblem({ mode: 'broadlink', host: '1.2.3.4', commands: { ps: [{ code: 'A' }], billing: [{ code: 'B' }] } })).toBeNull()
  })
})
