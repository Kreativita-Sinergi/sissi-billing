import { QueryClient, QueryClientProvider } from '@tanstack/react-query'
import { render, screen, waitFor } from '@testing-library/react'
import { describe, expect, it, vi } from 'vitest'
import { api } from '@/api/client'
import { BranchesCard } from './BranchesCard'

describe('BranchesCard', () => {
  it('renders multi-branch occupancy and revenue comparison', async () => {
    vi.spyOn(api, 'get').mockResolvedValueOnce({
      group_name: 'Sissi Group',
      total_branches: 2,
      stations_total: 18,
      stations_busy: 11,
      sessions_today: 36,
      revenue_today: 1370000,
      revenue_30d: 29700000,
      server_time: new Date().toISOString(),
      branches: [
        {
          tenant_id: 't1',
          name: 'Cabang Pusat',
          slug: 'cabang-pusat',
          status: 'active',
          is_current: true,
          stations_total: 10,
          stations_busy: 7,
          stations_ended: 0,
          occupancy_percent: 70,
          sessions_today: 22,
          revenue_today: 850000,
          transactions_today: 20,
          revenue_30d: 18500000,
          sessions_30d: 540,
        },
        {
          tenant_id: 't2',
          name: 'Cabang Timur',
          slug: 'cabang-timur',
          status: 'active',
          is_current: false,
          stations_total: 8,
          stations_busy: 4,
          stations_ended: 0,
          occupancy_percent: 50,
          sessions_today: 14,
          revenue_today: 520000,
          transactions_today: 13,
          revenue_30d: 11200000,
          sessions_30d: 310,
        },
      ],
    })

    const qc = new QueryClient({ defaultOptions: { queries: { retry: false } } })
    render(
      <QueryClientProvider client={qc}>
        <BranchesCard />
      </QueryClientProvider>,
    )

    await waitFor(() => {
      expect(screen.getByText('Multi-Cabang · Sissi Group')).toBeInTheDocument()
    })
    expect(screen.getByText('Cabang Pusat')).toBeInTheDocument()
    expect(screen.getByText('Cabang Timur')).toBeInTheDocument()
    expect(screen.getByText('Total 2 Cabang')).toBeInTheDocument()
    expect(screen.getByRole('button', { name: /Tautkan Cabang/i })).toBeInTheDocument()
  })
})
