import { useQueryClient } from '@tanstack/react-query'
import { AlarmClockOff, Building2, ChevronRight, Clock3, Gamepad2, PauseCircle, RefreshCw, Search, ShieldCheck, Tv, Wallet } from 'lucide-react'
import { motion } from 'motion/react'
import { useEffect, useRef, useState } from 'react'
import { useNavigate, useSearchParams } from 'react-router-dom'
import { errorMessage } from '@/api/client'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { Card } from '@/components/ui/card'
import { Input } from '@/components/ui/input'
import { Chip, PageHeader } from '@/components/ui/misc'
import { EmptyState, ErrorState, LoadingState, Spinner } from '@/components/ui/states'
import { useDocumentMeta } from '@/hooks/useDocumentMeta'
import { Fmt } from '@/lib/format'
import { cn } from '@/lib/utils'
import type { AdminTenant, AdminTenantFilter } from '@/types/api'
import { adminKeys, isStatusFilter, STATUS_FILTERS, useAdminTenants } from './admin'
import { Kpi, StatusPill, WaButton } from './parts'

export default function AdminTenantsPage() {
  useDocumentMeta('Rental terdaftar — Admin Sissi')
  const qc = useQueryClient()
  const navigate = useNavigate()
  const [params, setParams] = useSearchParams()
  const raw = params.get('status')
  const status: AdminTenantFilter = isStatusFilter(raw) ? raw : ''
  const setStatus = (v: AdminTenantFilter) => setParams(v ? { status: v } : {}, { replace: true })
  const [searchText, setSearchText] = useState('')
  const [search, setSearch] = useState('')
  const open = (id: string) => navigate(`/admin/rental/${id}`)
  const debounce = useRef<ReturnType<typeof setTimeout>>(undefined)
  useEffect(() => () => clearTimeout(debounce.current), [])

  const onSearch = (v: string) => {
    setSearchText(v)
    clearTimeout(debounce.current)
    debounce.current = setTimeout(() => setSearch(v.trim()), 300)
  }

  const q = useAdminTenants(search, status)
  const data = q.data
  const s = data?.summary

  return (
    <div className="min-w-0">
      <PageHeader
        title="Rental terdaftar"
        subtitle="Semua rental yang memakai Sissi Billing. Klik rental untuk mencatat pembayaran, memperpanjang trial, membantu pemilik, atau menonaktifkan."
        actions={
          <Button variant="outline" onClick={() => void qc.invalidateQueries({ queryKey: adminKeys.all })} loading={q.isFetching && !q.isPending}>
            {q.isFetching && !q.isPending ? null : <RefreshCw />} Muat ulang
          </Button>
        }
      />

      <div className="grid grid-cols-2 gap-3 sm:grid-cols-3 xl:grid-cols-5">
        <Kpi label="Total rental" value={num(s?.total)} icon={<Building2 />} tone="bg-peach text-primary" className="col-span-2 sm:col-span-1" />
        <Kpi label="Trial berjalan" value={num(s?.trial)} icon={<Clock3 />} tone="bg-info-light text-info" />
        <Kpi label="Trial / langganan habis" value={num(s ? s.trial_expired + (s.subscription_expired ?? 0) : undefined)} icon={<AlarmClockOff />} tone="bg-warning-light text-warning-dark" />
        <Kpi label="Aktif" value={num(s?.active)} hint={s?.subscribed != null ? `${Fmt.number(s.subscribed)} berlangganan` : undefined} icon={<ShieldCheck />} tone="bg-success-light text-success" />
        <Kpi label="Nonaktif" value={num(s?.suspended)} icon={<PauseCircle />} tone="bg-danger-light text-danger" />
      </div>

      <div className="mt-4 flex flex-col gap-3 min-[1500px]:flex-row min-[1500px]:items-center">
        <div className="min-w-0 max-w-[520px] min-[1500px]:max-w-[420px] min-[1500px]:flex-1">
          <Input icon={<Search />} placeholder="Cari nama rental, pemilik, email, atau HP…" value={searchText} onChange={(e) => onSearch(e.target.value)} aria-label="Cari rental" />
        </div>
        <div className="flex flex-wrap gap-2" role="group" aria-label="Filter status">
          {STATUS_FILTERS.map((f) => (
            <Chip key={f.value || 'all'} selected={status === f.value} onClick={() => setStatus(f.value)}>
              {f.label}
              {s && f.summaryKey && s[f.summaryKey] != null ? (
                <span className={cn('tabular rounded-full px-1.5 text-[11.5px]', status === f.value ? 'bg-white/20' : 'bg-surface-alt text-sub')}>{s[f.summaryKey]}</span>
              ) : null}
            </Chip>
          ))}
        </div>
      </div>

      <Card className="mt-4 overflow-hidden">
        {q.isPending ? (
          <LoadingState className="h-[260px]" />
        ) : q.isError && !data ? (
          <ErrorState message={errorMessage(q.error)} onRetry={() => void q.refetch()} />
        ) : !data || data.items.length === 0 ? (
          <EmptyState
            icon={<Building2 />}
            title={search || status ? 'Tidak ada rental yang cocok' : 'Belum ada rental terdaftar'}
            message={search || status ? 'Coba kata kunci lain atau ubah filter status.' : 'Rental yang mendaftar lewat halaman daftar akan muncul di sini.'}
          />
        ) : (
          <div className={cn('transition-opacity', q.isPlaceholderData && 'opacity-60')}>
            {/* Layar lebar: tabel (boleh digulir ke samping di dalam kartu). */}
            <div className="thin-scroll hidden overflow-x-auto md:block">
              <table className="w-full min-w-[980px] text-[14px]">
                <thead>
                  <tr className="bg-peach text-left text-[12.5px] font-extrabold text-sub">
                    <th className="py-3.5 pl-[18px]">Rental</th>
                    <th className="py-3.5">Pemilik & kontak</th>
                    <th className="w-[190px] py-3.5">Status</th>
                    <th className="w-[110px] py-3.5">Stasiun · TV</th>
                    <th className="w-[175px] py-3.5">Aktivitas terakhir</th>
                    <th className="w-[140px] py-3.5 text-right">Pendapatan 30 hari</th>
                    <th className="w-[44px] py-3.5 pr-[18px]" aria-label="Buka" />
                  </tr>
                </thead>
                <tbody>
                  {data.items.map((t, i) => (
                    <TenantRow key={t.id} tenant={t} delay={i} onOpen={() => open(t.id)} />
                  ))}
                </tbody>
              </table>
            </div>
            {/* Layar sempit: kartu. */}
            <ul className="divide-y divide-line md:hidden">
              {data.items.map((t) => (
                <TenantCard key={t.id} tenant={t} onOpen={() => open(t.id)} />
              ))}
            </ul>
            <div className="flex items-center justify-end gap-2 border-t border-line px-[18px] py-3 text-[13px] text-sub">
              {q.isFetching ? <Spinner className="mr-auto size-4" /> : null}
              {Fmt.number(data.items.length)} dari {Fmt.number(data.summary.total)} rental
            </div>
          </div>
        )}
      </Card>
    </div>
  )
}

const num = (v: number | undefined) => (v == null ? '–' : Fmt.number(v))

function lastActivity(t: AdminTenant) {
  const a = t.activity.last_session_at
  const b = t.activity.last_login_at
  if (a && (!b || a >= b)) return { at: a, what: 'sesi main' }
  if (b) return { at: b, what: 'login' }
  return null
}

function TenantRow({ tenant: t, delay, onOpen }: { tenant: AdminTenant; delay: number; onOpen: () => void }) {
  const last = lastActivity(t)
  return (
    <motion.tr
      initial={{ opacity: 0 }}
      animate={{ opacity: 1 }}
      transition={{ delay: Math.min(delay, 20) * 0.018, duration: 0.2 }}
      onClick={onOpen}
      tabIndex={0}
      onKeyDown={(e) => e.key === 'Enter' && onOpen()}
      className={cn('cursor-pointer border-t border-line align-top transition-colors hover:bg-surface-alt/70 focus-visible:bg-surface-alt', t.status === 'suspended' && 'bg-danger-light/30')}
    >
      <td className="py-3 pr-3 pl-[18px]">
        <div className="flex items-center gap-1.5">
          <p className="truncate font-extrabold">{t.name}</p>
          {t.is_own ? <Pill tone="dark">Rental Anda</Pill> : null}
        </div>
        <p className="text-[12px] text-sub">Daftar {Fmt.date(t.created_at)}</p>
      </td>
      <td className="max-w-[260px] py-3 pr-3">
        <p className="truncate font-semibold">{t.owner.name || '-'}</p>
        <p className="truncate text-[12.5px] text-sub">{t.owner.username}</p>
        <WaButton tenant={t} />
      </td>
      <td className="py-3 pr-3">
        <StatusPill tenant={t} />
        {t.plan && (t.access === 'active' || t.access === 'subscription_expired') ? <p className="mt-1 text-[12px] text-sub">Paket {t.plan}</p> : null}
        {t.trial_ends_at && t.status === 'trial' ? <p className="mt-1 text-[12px] text-sub">s.d. {Fmt.date(t.trial_ends_at)}</p> : null}
      </td>
      <td className="tabular py-3 pr-3">
        <span className="inline-flex items-center gap-1 font-bold"><Gamepad2 className="size-3.5 text-sub" />{t.counts.stations}</span>
        <span className="mx-1.5 text-muted">·</span>
        <span className="inline-flex items-center gap-1 font-bold"><Tv className="size-3.5 text-sub" />{t.counts.devices}</span>
        <p className="text-[12px] text-sub">{t.counts.users} akun</p>
      </td>
      <td className="py-3 pr-3">
        {last ? (
          <>
            <p className="font-semibold">{Fmt.ago(last.at)}</p>
            <p className="text-[12px] text-sub">{last.what} · {t.activity.sessions_30d} sesi/30 hr</p>
          </>
        ) : (
          <p className="text-sub">Belum ada</p>
        )}
      </td>
      <td className="tabular py-3 pr-3 text-right font-extrabold">{Fmt.rupiah(t.activity.revenue_30d)}</td>
      <td className="py-3 pr-[18px] text-muted"><ChevronRight className="size-4" /></td>
    </motion.tr>
  )
}

function TenantCard({ tenant: t, onOpen }: { tenant: AdminTenant; onOpen: () => void }) {
  const last = lastActivity(t)
  return (
    <li>
      <div
        role="button"
        tabIndex={0}
        onClick={onOpen}
        onKeyDown={(e) => e.key === 'Enter' && onOpen()}
        className={cn('block w-full cursor-pointer p-4 text-left transition-colors hover:bg-surface-alt/70', t.status === 'suspended' && 'bg-danger-light/30')}
      >
        <div className="flex items-start gap-2">
          <div className="min-w-0 flex-1">
            <p className="truncate text-[15px] font-extrabold">{t.name}</p>
            <p className="truncate text-[12.5px] text-sub">{t.owner.name || '-'} · {t.owner.username}</p>
          </div>
          <StatusPill tenant={t} />
        </div>
        <div className="mt-2 flex flex-wrap items-center gap-x-3 gap-y-1 text-[12.5px] text-sub">
          <WaButton tenant={t} />
          <span className="inline-flex items-center gap-1"><Gamepad2 className="size-3.5" />{t.counts.stations} stasiun</span>
          <span className="inline-flex items-center gap-1"><Tv className="size-3.5" />{t.counts.devices} TV</span>
        </div>
        <div className="mt-1.5 flex flex-wrap items-center gap-x-3 gap-y-1 text-[12.5px] text-sub">
          <span className="inline-flex items-center gap-1"><Clock3 className="size-3.5" />{last ? `${Fmt.ago(last.at)} (${last.what})` : 'Belum ada aktivitas'}</span>
          <span className="inline-flex items-center gap-1 font-bold text-ink"><Wallet className="size-3.5 text-sub" />{Fmt.rupiahCompact(t.activity.revenue_30d)}/30 hr</span>
          <span>Daftar {Fmt.date(t.created_at)}</span>
        </div>
      </div>
    </li>
  )
}
