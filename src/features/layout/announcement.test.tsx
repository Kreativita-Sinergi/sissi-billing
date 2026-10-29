import { QueryClient, QueryClientProvider } from '@tanstack/react-query'
import { fireEvent, render, screen } from '@testing-library/react'
import { beforeEach, describe, expect, it, vi } from 'vitest'
import { ANNOUNCEMENT_DISMISS_KEY } from '@/lib/announcements'

const get = vi.fn()
vi.mock('@/api/client', async (orig) => {
  const mod = await orig<typeof import('@/api/client')>()
  return { ...mod, api: { ...mod.api, get: (...args: unknown[]) => get(...args) } }
})

const { AnnouncementBanner } = await import('./AnnouncementBanner')

const past = new Date(Date.now() - 3_600_000).toISOString()

function renderBanner() {
  const qc = new QueryClient({ defaultOptions: { queries: { retry: false } } })
  return render(
    <QueryClientProvider client={qc}>
      <AnnouncementBanner />
    </QueryClientProvider>,
  )
}

describe('AnnouncementBanner', () => {
  beforeEach(() => {
    localStorage.removeItem(ANNOUNCEMENT_DISMISS_KEY)
    get.mockReset()
    get.mockResolvedValue([
      { id: 'a1', title: 'Pemeliharaan server', body: 'Minggu 02.00', level: 'warning', starts_at: past, ends_at: null },
      { id: 'a2', title: 'Fitur baru', body: '', level: 'info', starts_at: past, ends_at: null },
    ])
  })

  it('menampilkan pengumuman dan mengingat yang ditutup per id', async () => {
    const view = renderBanner()
    expect(await screen.findByText('Pemeliharaan server')).toBeInTheDocument()
    expect(get).toHaveBeenCalledWith('/announcements')
    fireEvent.click(screen.getByRole('button', { name: 'Tutup pengumuman: Pemeliharaan server' }))
    expect(screen.queryByText('Pemeliharaan server')).not.toBeInTheDocument()
    expect(screen.getByText('Fitur baru')).toBeInTheDocument()
    expect(JSON.parse(localStorage.getItem(ANNOUNCEMENT_DISMISS_KEY)!)).toEqual(['a1'])
    view.unmount()
    // Dibuka lagi: yang sudah ditutup tetap tersembunyi.
    renderBanner()
    expect(await screen.findByText('Fitur baru')).toBeInTheDocument()
    expect(screen.queryByText('Pemeliharaan server')).not.toBeInTheDocument()
  })

  it('tidak menampilkan apa pun bila permintaan gagal', async () => {
    get.mockRejectedValue(new Error('offline'))
    const { container } = renderBanner()
    await new Promise((r) => setTimeout(r, 20))
    expect(container).toBeEmptyDOMElement()
  })
})
