import { QueryClient, QueryClientProvider } from '@tanstack/react-query'
import { render, screen } from '@testing-library/react'
import type { ReactNode } from 'react'
import { MemoryRouter, Route, Routes } from 'react-router-dom'
import { describe, expect, it, vi } from 'vitest'

// Uji asap: halaman Admin Sissi merender data contoh tanpa galat.

const now = Date.now()
const iso = (ms: number) => new Date(ms).toISOString()
const tenant = {
  id: 't1', name: 'Rental Budi', status: 'active', trial_ends_at: iso(now - 86400000), days_left: null, trial_expired: false,
  paid_until: iso(now + 3 * 86400000), plan: 'Bulanan', access: 'active', ends_at: iso(now + 3 * 86400000), is_own: false,
  created_at: iso(now - 20 * 86400000), updated_at: iso(now),
  owner: { name: 'Budi', username: 'budi@example.com', phone: '081234567890' },
  counts: { stations: 1, devices: 1, users: 1 },
  activity: { last_session_at: null, last_login_at: iso(now), sessions_30d: 3, revenue_30d: 24000 },
}
const summary = { total: 2, trial: 1, trial_expired: 0, active: 1, subscribed: 1, subscription_expired: 0, suspended: 0 }
const data: Record<string, unknown> = {
  '/admin/dashboard': {
    summary, devices_online: 2, today: { transactions: 1, revenue: 8000 }, last_30d: { transactions: 9, revenue: 90000 },
    subscription_month: { payments: 1, amount: 150000 },
    signups: Array.from({ length: 30 }, (_, i) => ({ date: `2026-10-${String(i + 1).padStart(2, '0')}`, count: i % 3 })),
    expiring: [tenant], recent: [tenant],
  },
  '/admin/tenants/t1': {
    ...tenant, today: { transactions: 1, revenue: 8000 },
    users: [{ id: 'u1', name: 'Budi', username: 'budi@example.com', role: 'owner', is_active: true, last_login_at: null, created_at: iso(now), must_change_password: true }],
    stations: [{ id: 's1', code: 'B01', name: 'PS Budi', console_type: 'PS4', status: 'running', is_active: true }],
    devices: [{ id: 'd1', name: 'TV 1', model: 'Mi Box', app_version: '1.2.0', online: false, last_seen_at: iso(now - 600000), station_name: 'PS Budi' }],
  },
  '/admin/tenants/t1/payments': [
    { id: 'p1', tenant_id: 't1', amount: 150000, months: 1, plan: 'Bulanan', method: 'transfer', paid_at: iso(now), note: 'ref 123', period_start: iso(now), period_end: iso(now + 30 * 86400000), recorded_by: 'Admin Sissi', created_at: iso(now) },
  ],
  '/admin/tenants/t1/notes': [{ id: 'n1', tenant_id: 't1', body: 'Sudah ditelepon', author: 'Admin Sissi', created_at: iso(now) }],
}

vi.mock('@/api/client', async (orig) => {
  const mod = await orig<typeof import('@/api/client')>()
  const get = async (url: string) => {
    if (url in data) return data[url]
    throw new mod.ApiError('tidak ada', 404)
  }
  return {
    ...mod,
    api: { ...mod.api, get },
    http: { ...mod.http, get: async () => ({ data: { status: true, message: '', data: [{ id: 'l1', actor_id: 'a', actor_name: 'Admin Sissi', action: 'payment.create', tenant_id: 't1', tenant_name: 'Rental Budi', target: 'Bulanan', detail: { amount: 150000, months: 1 }, created_at: iso(now) }], pagination: { page: 1, limit: 10, total: 1, total_pages: 1 } } }) },
  }
})

const { default: AdminDashboardPage } = await import('./AdminDashboardPage')
const { default: AdminTenantPage } = await import('./AdminTenantPage')

function renderAt(path: string, el: ReactNode, pattern: string) {
  const qc = new QueryClient({ defaultOptions: { queries: { retry: false } } })
  return render(
    <QueryClientProvider client={qc}>
      <MemoryRouter initialEntries={[path]}>
        <Routes>
          <Route path={pattern} element={el} />
        </Routes>
      </MemoryRouter>
    </QueryClientProvider>,
  )
}

describe('halaman Admin Sissi', () => {
  it('beranda admin', async () => {
    renderAt('/admin', <AdminDashboardPage />, '/admin')
    expect(await screen.findByText('Pendapatan langganan bulan ini')).toBeInTheDocument()
    expect(screen.getByText('Rp150.000')).toBeInTheDocument()
    expect(screen.getAllByText('Rental Budi').length).toBeGreaterThan(0)
    expect(screen.getByText('3 hari lagi')).toBeInTheDocument()
  })

  it('rincian rental', async () => {
    renderAt('/admin/rental/t1', <AdminTenantPage />, '/admin/rental/:id')
    expect(await screen.findByRole('heading', { name: 'Rental Budi' })).toBeInTheDocument()
    expect(screen.getByText('Wajib ganti password')).toBeInTheDocument()
    expect(screen.getByText('PS Budi')).toBeInTheDocument()
    expect(await screen.findByText('Sudah ditelepon')).toBeInTheDocument()
    expect(await screen.findByText('ref 123', { exact: false })).toBeInTheDocument()
    expect(await screen.findByText('Catat pembayaran langganan')).toBeInTheDocument()
  })
})
