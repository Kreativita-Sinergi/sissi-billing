import { ArrowLeft, BadgeDollarSign, Gamepad2, History, LifeBuoy, Mail, MessageCircle, ReceiptText, Settings2, StickyNote, Tv, UsersRound, Wallet } from 'lucide-react'
import type { ReactNode } from 'react'
import { Link, useParams } from 'react-router-dom'
import { ApiError, errorMessage } from '@/api/client'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { Card, SectionCard } from '@/components/ui/card'
import { EmptyState, ErrorState, LoadingState } from '@/components/ui/states'
import { useDocumentMeta } from '@/hooks/useDocumentMeta'
import { Fmt } from '@/lib/format'
import { cn } from '@/lib/utils'
import type { AdminTenantDetail } from '@/types/api'
import { useAdminTenant, waLink } from './admin'
import { StatusPill } from './parts'
import { TenantActions } from './TenantActions'
import { TenantSubscription } from './TenantSubscription'
import { TenantEquipment, TenantNotes, TenantRecentLog, TenantUsers } from './TenantSupport'

/** Rincian satu rental: langganan, tindakan, bantuan pemilik, catatan, dan log. */
export default function AdminTenantPage() {
  const { id = '' } = useParams()
  const q = useAdminTenant(id)
  const t = q.data
  useDocumentMeta(`${t?.name ?? 'Rincian rental'} — Admin Sissi`)

  return (
    <div className="min-w-0">
      <Link to="/admin/rental" className="mb-3 inline-flex items-center gap-1.5 rounded-lg text-[13.5px] font-bold text-sub hover:text-ink">
        <ArrowLeft className="size-4" /> Semua rental
      </Link>
      {q.isPending ? (
        <LoadingState className="h-[320px]" />
      ) : q.isError && !t ? (
        <Card>
          {q.error instanceof ApiError && q.error.status === 404 ? (
            <EmptyState title="Rental tidak ditemukan" message="Rental ini tidak ada atau bukan rental pelanggan." />
          ) : (
            <ErrorState message={errorMessage(q.error)} onRetry={() => void q.refetch()} />
          )}
        </Card>
      ) : t ? (
        <TenantView tenant={t} />
      ) : null}
    </div>
  )
}

function Stat({ icon, label, value }: { icon: ReactNode; label: string; value: ReactNode }) {
  return (
    <div className="flex min-w-0 items-center gap-2.5 rounded-xl bg-surface-alt px-3 py-2.5">
      <span className="text-sub [&_svg]:size-4">{icon}</span>
      <div className="min-w-0">
        <p className="truncate text-[12px] font-semibold text-sub">{label}</p>
        <p className="tabular truncate text-[14.5px] font-extrabold">{value}</p>
      </div>
    </div>
  )
}

function TenantView({ tenant: t }: { tenant: AdminTenantDetail }) {
  const wa = waLink(t.owner.phone, t.owner.name, t.name)
  const usersCount = t.users?.length ?? 0
  return (
    <>
      <div className="mb-5 flex flex-col gap-3 lg:flex-row lg:items-end">
        <div className="min-w-0 flex-1">
          <h1 className="truncate text-[24px] font-extrabold tracking-tight sm:text-[26px]">{t.name}</h1>
          <div className="mt-1.5 flex flex-wrap items-center gap-x-2 gap-y-1 text-[13px] text-sub">
            <StatusPill tenant={t} />
            {t.is_own ? <Pill tone="dark">Rental Anda</Pill> : null}
            <span>Daftar {Fmt.dateTime(t.created_at)}</span>
            {t.status === 'trial' && t.trial_ends_at ? (
              <span className={cn(t.access === 'trial_expired' && 'font-semibold text-warning-dark')}>
                · {t.access === 'trial_expired' ? 'trial berakhir' : 'trial sampai'} {Fmt.date(t.trial_ends_at)}
              </span>
            ) : null}
          </div>
          <p className="mt-1 truncate text-[13px] text-sub">
            Pemilik <b className="text-ink">{t.owner.name || '-'}</b> · {t.owner.username}
            {t.owner.phone ? ` · ${t.owner.phone}` : ''}
          </p>
        </div>
        <div className="flex flex-wrap gap-2">
          {t.owner.username.includes('@') ? (
            <Button asChild variant="outline" size="sm">
              <a href={`mailto:${t.owner.username}`}>
                <Mail /> Email
              </a>
            </Button>
          ) : null}
          {wa ? (
            <Button asChild variant="success" size="sm">
              <a href={wa} target="_blank" rel="noreferrer">
                <MessageCircle /> Chat WhatsApp
              </a>
            </Button>
          ) : null}
        </div>
      </div>

      <div className="grid grid-cols-2 gap-2 sm:grid-cols-3 xl:grid-cols-6">
        <Stat icon={<Gamepad2 />} label="Stasiun" value={t.counts.stations} />
        <Stat icon={<Tv />} label="TV terpasang" value={`${t.counts.devices} · ${(t.devices ?? []).filter((d) => d.online).length} online`} />
        <Stat icon={<UsersRound />} label="Akun" value={t.counts.users} />
        <Stat icon={<ReceiptText />} label="Sesi 30 hari" value={Fmt.number(t.activity.sessions_30d)} />
        <Stat icon={<Wallet />} label="Pendapatan 30 hari" value={Fmt.rupiah(t.activity.revenue_30d)} />
        <Stat icon={<Wallet />} label="Hari ini" value={`${t.today.transactions} trx · ${Fmt.rupiahCompact(t.today.revenue)}`} />
      </div>
      <p className="mt-2 text-[12.5px] text-sub">
        Sesi terakhir: {t.activity.last_session_at ? Fmt.ago(t.activity.last_session_at) : 'belum ada'} · Login terakhir:{' '}
        {t.activity.last_login_at ? Fmt.ago(t.activity.last_login_at) : 'belum ada'}
      </p>

      <div className="mt-5 grid gap-4 xl:grid-cols-[minmax(0,1.55fr)_minmax(0,1fr)]">
        <div className="min-w-0 space-y-4">
          <SectionCard title="Langganan" subtitle="Catat pembayaran untuk memperpanjang masa berlangganan" icon={<BadgeDollarSign />}>
            <TenantSubscription tenant={t} />
          </SectionCard>
          <SectionCard title={`Pengguna (${usersCount})`} subtitle="Bantu pemilik: reset password atau aktif/nonaktifkan akun" icon={<LifeBuoy />}>
            <TenantUsers tenant={t} />
          </SectionCard>
          <SectionCard title="Stasiun & TV" subtitle="Hanya dilihat — diatur pemilik dari aplikasinya" icon={<Tv />}>
            <TenantEquipment tenant={t} />
          </SectionCard>
          <SectionCard title="Status rental" subtitle="Trial, nama, dan penonaktifan" icon={<Settings2 />}>
            <TenantActions tenant={t} />
          </SectionCard>
        </div>
        <div className="min-w-0 space-y-4">
          <SectionCard title="Catatan internal" subtitle="Terbaru di atas" icon={<StickyNote />}>
            <TenantNotes tenantId={t.id} />
          </SectionCard>
          <SectionCard title="Log terbaru" subtitle="Tindakan Admin Sissi untuk rental ini" icon={<History />}>
            <TenantRecentLog tenantId={t.id} />
          </SectionCard>
        </div>
      </div>
    </>
  )
}
