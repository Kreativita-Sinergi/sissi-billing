import { AlarmClockOff, ArrowRight, BadgeDollarSign, Building2, CalendarClock, ChevronRight, Clock3, PauseCircle, ReceiptText, RefreshCw, ShieldCheck, Tv, UserPlus, Wallet } from 'lucide-react'
import type { ReactNode } from 'react'
import { Link, useNavigate } from 'react-router-dom'
import { useQueryClient } from '@tanstack/react-query'
import { errorMessage } from '@/api/client'
import { Button } from '@/components/ui/button'
import { Card, SectionCard } from '@/components/ui/card'
import { PageHeader } from '@/components/ui/misc'
import { EmptyState, ErrorState, LoadingState } from '@/components/ui/states'
import { KpiCard } from '@/features/dashboard/KpiCard'
import { useDocumentMeta } from '@/hooks/useDocumentMeta'
import { Fmt } from '@/lib/format'
import { daysUntil } from '@/lib/tenant'
import type { AdminTenant } from '@/types/api'
import { adminKeys, useAdminDashboard } from './admin'
import { Kpi, StatusPill } from './parts'
import { SignupChart } from './SignupChart'

/** Beranda Admin Sissi: ringkasan semua rental, pendaftar baru, dan yang akan habis. */
export default function AdminDashboardPage() {
  useDocumentMeta('Beranda admin — Admin Sissi')
  const qc = useQueryClient()
  const q = useAdminDashboard()
  const d = q.data

  return (
    <div className="min-w-0">
      <PageHeader
        title="Beranda admin"
        subtitle="Ringkasan semua rental Sissi Billing: status langganan, aktivitas, dan pendapatan."
        actions={
          <>
            <Button variant="outline" onClick={() => void qc.invalidateQueries({ queryKey: adminKeys.dashboard })} loading={q.isFetching && !q.isPending}>
              {q.isFetching && !q.isPending ? null : <RefreshCw />} Muat ulang
            </Button>
            <Button asChild>
              <Link to="/admin/rental">
                <Building2 /> Semua rental
              </Link>
            </Button>
          </>
        }
      />

      {q.isPending ? (
        <LoadingState className="h-[320px]" />
      ) : q.isError && !d ? (
        <Card>
          <ErrorState message={errorMessage(q.error)} onRetry={() => void q.refetch()} />
        </Card>
      ) : d ? (
        <>
          <div className="grid grid-cols-2 gap-3 sm:grid-cols-3 min-[1680px]:grid-cols-6">
            <Kpi label="Total rental" value={Fmt.number(d.summary.total)} icon={<Building2 />} tone="bg-peach text-primary" />
            <Kpi label="Trial berjalan" value={Fmt.number(d.summary.trial)} icon={<Clock3 />} tone="bg-info-light text-info" />
            <Kpi
              label="Trial / langganan habis"
              value={Fmt.number(d.summary.trial_expired + d.summary.subscription_expired)}
              hint={`${d.summary.trial_expired} trial · ${d.summary.subscription_expired} langganan`}
              icon={<AlarmClockOff />}
              tone="bg-warning-light text-warning-dark"
            />
            <Kpi
              label="Aktif berlangganan"
              value={Fmt.number(d.summary.subscribed)}
              hint={d.summary.active > d.summary.subscribed ? `+${d.summary.active - d.summary.subscribed} aktif tanpa batas` : 'langganan berlaku'}
              icon={<ShieldCheck />}
              tone="bg-success-light text-success"
            />
            <Kpi label="Nonaktif" value={Fmt.number(d.summary.suspended)} icon={<PauseCircle />} tone="bg-danger-light text-danger" />
            <Kpi label="TV online" value={Fmt.number(d.devices_online)} hint="semua rental" icon={<Tv />} tone="bg-mint text-teal" />
          </div>

          <div className="mt-3 grid gap-3 sm:grid-cols-3">
            <KpiCard
              index={0}
              highlight
              label="Pendapatan langganan bulan ini"
              value={Fmt.rupiah(d.subscription_month.amount)}
              icon={<BadgeDollarSign />}
              caption={`${d.subscription_month.payments} pembayaran tercatat`}
            />
            <KpiCard index={1} label="Transaksi semua rental hari ini" value={Fmt.rupiah(d.today.revenue)} icon={<ReceiptText />} tone="info" caption={`${Fmt.number(d.today.transactions)} transaksi lunas`} />
            <KpiCard index={2} label="Transaksi 30 hari" value={Fmt.rupiah(d.last_30d.revenue)} icon={<Wallet />} tone="purple" caption={`${Fmt.number(d.last_30d.transactions)} transaksi lunas`} />
          </div>

          <div className="mt-4 grid gap-4 xl:grid-cols-[minmax(0,1.6fr)_minmax(0,1fr)]">
            <SectionCard
              title="Pendaftar 30 hari terakhir"
              subtitle={`${Fmt.number(d.signups.reduce((a, p) => a + p.count, 0))} rental baru · hari ini ${d.signups.at(-1)?.count ?? 0}`}
              icon={<UserPlus />}
              className="min-w-0"
            >
              <SignupChart points={d.signups} />
            </SectionCard>
            <SectionCard
              title="Akan habis ≤ 7 hari"
              subtitle="Trial atau langganan yang segera berakhir"
              icon={<CalendarClock />}
              className="min-w-0"
              action={
                <Link to="/admin/rental?status=expiring" className="shrink-0 text-[13px] font-bold text-primary-dark hover:underline">
                  Lihat semua
                </Link>
              }
              bodyClassName="-mx-2"
            >
              {d.expiring.length === 0 ? (
                <EmptyState icon={<CalendarClock />} title="Tidak ada yang akan habis" message="Semua trial & langganan masih lebih dari 7 hari." className="py-8" />
              ) : (
                <ul className="divide-y divide-line">
                  {d.expiring.map((t) => (
                    <TenantLine key={t.id} tenant={t} right={<EndsIn tenant={t} />} />
                  ))}
                </ul>
              )}
            </SectionCard>
          </div>

          <SectionCard
            title="Pendaftar terbaru"
            subtitle="Rental yang baru mendaftar sendiri"
            icon={<Building2 />}
            className="mt-4 min-w-0"
            action={
              <Link to="/admin/rental" className="inline-flex shrink-0 items-center gap-1 text-[13px] font-bold text-primary-dark hover:underline">
                Semua rental <ArrowRight className="size-3.5" />
              </Link>
            }
            bodyClassName="-mx-2"
          >
            {d.recent.length === 0 ? (
              <EmptyState icon={<Building2 />} title="Belum ada rental" message="Rental yang mendaftar akan muncul di sini." className="py-8" />
            ) : (
              <ul className="grid divide-y divide-line lg:grid-cols-2 lg:divide-y-0">
                {d.recent.map((t) => (
                  <TenantLine key={t.id} tenant={t} right={<span className="text-[12px] text-sub">{Fmt.ago(t.created_at)}</span>} />
                ))}
              </ul>
            )}
          </SectionCard>
        </>
      ) : null}
    </div>
  )
}

function EndsIn({ tenant: t }: { tenant: AdminTenant }) {
  const end = t.ends_at ?? (t.status === 'trial' ? t.trial_ends_at : t.paid_until)
  const days = daysUntil(end)
  return (
    <div className="text-right">
      <p className="tabular text-[13px] font-extrabold text-warning-dark">{days == null ? '-' : days === 0 ? 'Hari ini' : `${days} hari lagi`}</p>
      <p className="hidden text-[11.5px] text-sub sm:block">{t.access === 'trial' ? 'Trial' : 'Langganan'}{end ? ` · ${Fmt.date(end)}` : ''}</p>
    </div>
  )
}

function TenantLine({ tenant: t, right }: { tenant: AdminTenant; right: ReactNode }) {
  const navigate = useNavigate()
  return (
    <li>
      <button type="button" onClick={() => navigate(`/admin/rental/${t.id}`)} className="flex w-full items-center gap-2 rounded-xl px-2 py-2.5 text-left transition-colors hover:bg-surface-alt/70 sm:gap-3">
        <div className="grid size-9 shrink-0 place-items-center rounded-xl bg-peach text-[13px] font-extrabold text-primary-dark">{(t.name || '?').charAt(0).toUpperCase()}</div>
        <div className="min-w-0 flex-1">
          <p className="truncate text-[14px] font-extrabold">{t.name}</p>
          <div className="flex min-w-0 items-center gap-1.5">
            <StatusPill tenant={t} className="shrink-0" />
            <span className="truncate text-[12px] text-sub">{t.owner.name || t.owner.username}</span>
          </div>
        </div>
        <div className="shrink-0">{right}</div>
        <ChevronRight className="hidden size-4 shrink-0 text-muted sm:block" />
      </button>
    </li>
  )
}
