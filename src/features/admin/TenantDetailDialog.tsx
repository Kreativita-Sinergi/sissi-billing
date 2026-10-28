import { useQueryClient } from '@tanstack/react-query'
import { Ban, Building2, CalendarPlus, CheckCircle2, Crown, Gamepad2, Mail, MessageCircle, Pencil, ReceiptText, Tv, UsersRound, Wallet } from 'lucide-react'
import { useState, type ReactNode } from 'react'
import { errorMessage } from '@/api/client'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { confirm } from '@/components/ui/confirm-store'
import { Dialog } from '@/components/ui/dialog'
import { Input } from '@/components/ui/input'
import { Chip } from '@/components/ui/misc'
import { ErrorState, LoadingState } from '@/components/ui/states'
import { toast } from '@/components/ui/toast'
import { Fmt } from '@/lib/format'
import { cn } from '@/lib/utils'
import type { AdminTenantDetail, AdminTenantUpdate } from '@/types/api'
import { adminKeys, endOfDayIso, isoToDateInput, tenantStatus, updateTenant, useAdminTenant, waLink } from './admin'

const EXTEND_DAYS = [7, 14, 30]

/** Rincian satu rental + tindakan Admin Sissi. Dirender hanya saat dibuka (state awal bersih tiap kali). */
export function TenantDetailDialog({ id, onClose }: { id: string | null; onClose: () => void }) {
  return id ? <DetailBody id={id} onClose={onClose} /> : null
}

function DetailBody({ id, onClose }: { id: string; onClose: () => void }) {
  const q = useAdminTenant(id)
  const t = q.data
  return (
    <Dialog
      open
      onOpenChange={(o) => !o && onClose()}
      title={t?.name ?? 'Rincian rental'}
      subtitle={
        t ? (
          <span className="flex flex-wrap items-center gap-x-2 gap-y-1">
            <Pill tone={tenantStatus(t).tone}>{tenantStatus(t).label}</Pill>
            {t.is_own ? <Pill tone="dark">Rental Anda</Pill> : null}
            <span>Daftar {Fmt.dateTime(t.created_at)}</span>
          </span>
        ) : undefined
      }
      icon={<Building2 />}
      width={720}
      actions={
        <Button variant="outline" onClick={onClose}>
          Tutup
        </Button>
      }
    >
      {q.isPending ? (
        <LoadingState className="h-[260px]" />
      ) : q.isError && !t ? (
        <ErrorState message={errorMessage(q.error)} onRetry={() => void q.refetch()} />
      ) : t ? (
        <DetailContent tenant={t} />
      ) : null}
    </Dialog>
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

function Section({ title, children, className }: { title: string; children: ReactNode; className?: string }) {
  return (
    <section className={cn('mt-5', className)}>
      <h4 className="mb-2 text-[12px] font-extrabold tracking-[0.06em] text-muted uppercase">{title}</h4>
      {children}
    </section>
  )
}

function DetailContent({ tenant: t }: { tenant: AdminTenantDetail }) {
  const qc = useQueryClient()
  const [busy, setBusy] = useState<string | null>(null)
  // null = belum diubah (pakai nilai dari server), jadi tidak perlu menyalin data ke state lewat effect.
  const [nameDraft, setNameDraft] = useState<string | null>(null)
  const [dateDraft, setDateDraft] = useState<string | null>(null)
  const name = nameDraft ?? t.name
  const date = dateDraft ?? isoToDateInput(t.trial_ends_at)
  const wa = waLink(t.owner.phone, t.owner.name, t.name)
  const users = t.users ?? []

  const run = async (key: string, body: AdminTenantUpdate, done: (name: string, trialEnd: string | null) => [string, string?]) => {
    setBusy(key)
    try {
      const res = await updateTenant(t.id, body)
      const [title, message] = done(res.name, res.trial_ends_at)
      toast.success(title, message)
      setNameDraft(null)
      setDateDraft(null)
      await qc.invalidateQueries({ queryKey: adminKeys.all })
    } catch (e) {
      toast.error('Gagal menyimpan', errorMessage(e))
    } finally {
      setBusy(null)
    }
  }

  const activate = () => run('activate', { status: 'active' }, (n) => ['Rental diaktifkan', `${n} sekarang berstatus aktif (berlangganan).`])

  const extend = (days: number) =>
    run(`extend-${days}`, { status: 'trial', extend_trial_days: days }, (n, end) => ['Trial diperpanjang', `${n}: +${days} hari${end ? `, sampai ${Fmt.date(end)}` : ''}.`])

  const setTrialDate = () => {
    const iso = endOfDayIso(date)
    if (!iso) return toast.error('Tanggal tidak valid', 'Pilih tanggal akhir masa trial.')
    void run('date', { status: 'trial', trial_ends_at: iso }, (n, end) => ['Tanggal trial disimpan', `${n}: trial sampai ${end ? Fmt.date(end) : '-'}.`])
  }

  const rename = () => {
    const v = name.trim()
    if (!v) return toast.error('Nama rental wajib diisi')
    if (v === t.name) return
    void run('rename', { name: v }, (n) => ['Nama rental diganti', n])
  }

  const suspend = async () => {
    const ok = await confirm({
      title: `Nonaktifkan ${t.name}?`,
      message: 'Semua akun rental ini langsung keluar dan tidak bisa login, TV-nya berhenti tersambung. Data tidak dihapus dan rental bisa diaktifkan lagi kapan saja.',
      confirmLabel: 'Nonaktifkan',
      danger: true,
    })
    if (ok) void run('suspend', { status: 'suspended' }, (n) => ['Rental dinonaktifkan', `${n} tidak bisa memakai Sissi Billing sampai diaktifkan lagi.`])
  }

  const today = isoToDateInput(new Date().toISOString())

  return (
    <div className="pb-2">
      {t.trial_ends_at && t.status !== 'active' ? (
        <p className={cn('mb-3 text-[13px] font-semibold', t.trial_expired ? 'text-[#B7791F]' : 'text-sub')}>
          {t.trial_expired ? 'Trial berakhir' : 'Trial sampai'} {Fmt.dateTime(t.trial_ends_at)}
          {t.status === 'suspended' ? ' · rental sedang nonaktif' : ''}
        </p>
      ) : null}

      <div className="grid grid-cols-2 gap-2 sm:grid-cols-3">
        <Stat icon={<Gamepad2 />} label="Stasiun" value={t.counts.stations} />
        <Stat icon={<Tv />} label="TV terpasang" value={t.counts.devices} />
        <Stat icon={<UsersRound />} label="Akun" value={t.counts.users} />
        <Stat icon={<ReceiptText />} label="Sesi 30 hari" value={Fmt.number(t.activity.sessions_30d)} />
        <Stat icon={<Wallet />} label="Pendapatan 30 hari" value={Fmt.rupiah(t.activity.revenue_30d)} />
        <Stat icon={<Wallet />} label="Hari ini" value={`${t.today.transactions} trx · ${Fmt.rupiahCompact(t.today.revenue)}`} />
      </div>
      <p className="mt-2 text-[12.5px] text-sub">
        Sesi terakhir: {t.activity.last_session_at ? Fmt.ago(t.activity.last_session_at) : 'belum ada'} · Login terakhir:{' '}
        {t.activity.last_login_at ? Fmt.ago(t.activity.last_login_at) : 'belum ada'}
      </p>

      <Section title="Pemilik">
        <div className="flex flex-col gap-3 rounded-xl border border-line p-3 sm:flex-row sm:items-center">
          <div className="min-w-0 flex-1">
            <p className="truncate text-[14.5px] font-extrabold">{t.owner.name || '-'}</p>
            <p className="truncate text-[13px] text-sub">{t.owner.username}</p>
            {t.owner.phone ? <p className="text-[13px] text-sub">{t.owner.phone}</p> : null}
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
      </Section>

      <Section title={`Pengguna (${users.length})`}>
        <ul className="divide-y divide-line rounded-xl border border-line">
          {users.map((u) => (
            <li key={u.id} className={cn('flex items-center gap-3 px-3 py-2.5', !u.is_active && 'opacity-60')}>
              <div className="grid size-8 shrink-0 place-items-center rounded-full bg-charcoal text-[12px] font-extrabold text-white">{(u.name || '?').charAt(0).toUpperCase()}</div>
              <div className="min-w-0 flex-1">
                <p className="truncate text-[13.5px] font-bold">{u.name}</p>
                <p className="truncate text-[12px] text-sub">@{u.username}</p>
              </div>
              <div className="flex shrink-0 flex-col items-end gap-1 sm:flex-row sm:items-center sm:gap-2">
                <div className="flex gap-1">
                  {u.role === 'owner' ? <Pill tone="primary" icon={<Crown />}>Pemilik</Pill> : <Pill tone="dark">Kasir</Pill>}
                  {!u.is_active ? <Pill tone="danger">Nonaktif</Pill> : null}
                </div>
                <span className="text-[11.5px] text-muted">{u.last_login_at ? `Login ${Fmt.ago(u.last_login_at)}` : 'Belum login'}</span>
              </div>
            </li>
          ))}
          {users.length === 0 ? <li className="px-3 py-3 text-[13px] text-sub">Belum ada akun.</li> : null}
        </ul>
      </Section>

      <Section title="Tindakan">
        <div className="space-y-3">
          {t.status !== 'active' ? (
            <div className="flex flex-col gap-2 rounded-xl border border-success/30 bg-success-light/50 p-3 sm:flex-row sm:items-center">
              <div className="min-w-0 flex-1">
                <p className="text-[14px] font-extrabold">Aktifkan langganan</p>
                <p className="text-[12.5px] text-sub">Status jadi aktif, tidak lagi dibatasi masa trial.</p>
              </div>
              <Button variant="success" loading={busy === 'activate'} disabled={!!busy} onClick={() => void activate()}>
                <CheckCircle2 /> Aktifkan
              </Button>
            </div>
          ) : null}

          {t.status !== 'active' ? (
            <div className="rounded-xl border border-line p-3">
              <p className="flex items-center gap-1.5 text-[14px] font-extrabold">
                <CalendarPlus className="size-4 text-primary" /> Perpanjang trial
              </p>
              <p className="text-[12.5px] text-sub">
                {t.status === 'suspended' ? 'Rental nonaktif akan aktif lagi sebagai trial. ' : ''}
                Dihitung dari akhir trial bila masih berjalan, dari hari ini bila sudah habis.
              </p>
              <div className="mt-2.5 flex flex-wrap items-center gap-2">
                {EXTEND_DAYS.map((d) => (
                  <Chip key={d} disabled={!!busy} onClick={() => void extend(d)}>
                    {busy === `extend-${d}` ? '…' : `+${d} hari`}
                  </Chip>
                ))}
              </div>
              <div className="mt-2.5 flex flex-wrap items-center gap-2">
                <Input type="date" className="h-9 w-[170px] text-[13.5px]" min={today} value={date} onChange={(e) => setDateDraft(e.target.value)} aria-label="Tanggal akhir trial" />
                <Button variant="soft" size="sm" loading={busy === 'date'} disabled={!!busy || !date} onClick={setTrialDate}>
                  Atur tanggal
                </Button>
              </div>
            </div>
          ) : null}

          <div className="rounded-xl border border-line p-3">
            <p className="flex items-center gap-1.5 text-[14px] font-extrabold">
              <Pencil className="size-4 text-primary" /> Ganti nama rental
            </p>
            <div className="mt-2 flex flex-col gap-2 sm:flex-row">
              <div className="min-w-0 flex-1">
                <Input className="h-9 text-[13.5px]" value={name} maxLength={100} onChange={(e) => setNameDraft(e.target.value)} onKeyDown={(e) => e.key === 'Enter' && rename()} aria-label="Nama rental" />
              </div>
              <Button variant="outline" size="sm" className="h-9" loading={busy === 'rename'} disabled={!!busy || !name.trim() || name.trim() === t.name} onClick={rename}>
                Simpan nama
              </Button>
            </div>
          </div>

          {t.status !== 'suspended' ? (
            <div className="flex flex-col gap-2 rounded-xl border border-danger/25 bg-danger-light/40 p-3 sm:flex-row sm:items-center">
              <div className="min-w-0 flex-1">
                <p className="text-[14px] font-extrabold text-danger">Nonaktifkan rental</p>
                <p className="text-[12.5px] text-sub">
                  {t.is_own ? 'Tidak bisa menonaktifkan rental Anda sendiri.' : 'Akun & TV rental ini langsung berhenti. Data tetap tersimpan.'}
                </p>
              </div>
              <Button variant="danger" loading={busy === 'suspend'} disabled={!!busy || t.is_own} onClick={() => void suspend()}>
                <Ban /> Nonaktifkan
              </Button>
            </div>
          ) : null}
        </div>
      </Section>
    </div>
  )
}
