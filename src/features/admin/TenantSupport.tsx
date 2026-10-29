import { useQueryClient } from '@tanstack/react-query'
import { Crown, Gamepad2, KeyRound, MoreHorizontal, StickyNote, Trash2, Tv, UserCheck, UserX } from 'lucide-react'
import { useState } from 'react'
import { Link } from 'react-router-dom'
import { errorMessage } from '@/api/client'
import { Pill, type Tone } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { confirm } from '@/components/ui/confirm-store'
import { Textarea } from '@/components/ui/input'
import { Menu } from '@/components/ui/menu'
import { ErrorState, Spinner } from '@/components/ui/states'
import { toast } from '@/components/ui/toast'
import { Fmt } from '@/lib/format'
import { cn } from '@/lib/utils'
import type { AdminDevice, AdminStation, AdminTenantDetail, AuditEntry, User } from '@/types/api'
import { addTenantNote, adminKeys, auditActionLabel, auditDetailText, deleteTenantNote, resetTenantUserPassword, setTenantUserActive, useAuditLog, useTenantNotes } from './admin'
import { TempPasswordDialog } from './parts'

// Bagian "bantuan pemilik" di rincian rental.

type Temp = { title: string; who: string; username: string; password: string } | null

/** Akun rental dengan reset password & aktif/nonaktifkan. */
export function TenantUsers({ tenant: t }: { tenant: AdminTenantDetail }) {
  const qc = useQueryClient()
  const users = t.users ?? []
  const [busy, setBusy] = useState<string | null>(null)
  const [temp, setTemp] = useState<Temp>(null)

  const reset = async (u: User) => {
    const ok = await confirm({
      title: `Reset password ${u.name}?`,
      message: `Password lama @${u.username} langsung tidak berlaku. Server membuat password sementara yang hanya ditampilkan sekali; saat login berikutnya ${u.name} wajib menggantinya.`,
      confirmLabel: 'Reset password',
    })
    if (!ok) return
    setBusy(u.id)
    try {
      const res = await resetTenantUserPassword(t.id, u.id)
      setTemp({ title: 'Password sementara dibuat', who: `${res.user?.name ?? u.name} · ${t.name}`, username: res.user?.username ?? u.username, password: res.password })
      await qc.invalidateQueries({ queryKey: adminKeys.root })
    } catch (e) {
      toast.error('Gagal reset password', errorMessage(e))
    } finally {
      setBusy(null)
    }
  }

  const toggle = async (u: User) => {
    const next = !u.is_active
    if (!next) {
      const ok = await confirm({
        title: `Nonaktifkan akun ${u.name}?`,
        message: `@${u.username} langsung keluar dan tidak bisa login sampai diaktifkan lagi. Data tidak dihapus.`,
        confirmLabel: 'Nonaktifkan akun',
        danger: true,
      })
      if (!ok) return
    }
    setBusy(u.id)
    try {
      await setTenantUserActive(t.id, u.id, next)
      toast.success(next ? 'Akun diaktifkan' : 'Akun dinonaktifkan', `@${u.username}`)
      await qc.invalidateQueries({ queryKey: adminKeys.root })
    } catch (e) {
      toast.error('Gagal menyimpan', errorMessage(e))
    } finally {
      setBusy(null)
    }
  }

  return (
    <>
      <ul className="divide-y divide-line rounded-xl border border-line">
        {users.map((u) => (
          <li key={u.id} className="flex items-center gap-3 px-3 py-2.5">
            <div className={cn('grid size-8 shrink-0 place-items-center rounded-full bg-charcoal text-[12px] font-extrabold text-white', !u.is_active && 'opacity-50')}>{(u.name || '?').charAt(0).toUpperCase()}</div>
            <div className={cn('min-w-0 flex-1', !u.is_active && 'opacity-60')}>
              <div className="flex min-w-0 flex-wrap items-center gap-1.5">
                <p className="truncate text-[13.5px] font-bold">{u.name}</p>
                {u.role === 'owner' ? <Pill tone="primary" icon={<Crown />}>Pemilik</Pill> : <Pill tone="dark">Kasir</Pill>}
                {!u.is_active ? <Pill tone="danger">Nonaktif</Pill> : null}
                {u.must_change_password ? <Pill tone="warning">Wajib ganti password</Pill> : null}
              </div>
              <p className="truncate text-[12px] text-sub">
                @{u.username} · {u.last_login_at ? `login ${Fmt.ago(u.last_login_at)}` : 'belum login'}
              </p>
            </div>
            {busy === u.id ? (
              <Spinner className="size-4" />
            ) : (
              <>
                <div className="hidden shrink-0 gap-1.5 sm:flex">
                  <Button variant="outline" size="sm" disabled={!!busy} onClick={() => void reset(u)}>
                    <KeyRound /> Reset password
                  </Button>
                  <Button variant={u.is_active ? 'danger-soft' : 'soft'} size="sm" disabled={!!busy} onClick={() => void toggle(u)}>
                    {u.is_active ? <UserX /> : <UserCheck />} {u.is_active ? 'Nonaktifkan' : 'Aktifkan'}
                  </Button>
                </div>
                <div className="sm:hidden">
                  <Menu
                    trigger={
                      <Button variant="ghost" size="icon-sm" aria-label={`Aksi untuk ${u.name}`}>
                        <MoreHorizontal />
                      </Button>
                    }
                    items={[
                      { label: 'Reset password', icon: <KeyRound />, onSelect: () => void reset(u), disabled: !!busy },
                      { label: u.is_active ? 'Nonaktifkan akun' : 'Aktifkan akun', icon: u.is_active ? <UserX /> : <UserCheck />, danger: u.is_active, onSelect: () => void toggle(u), disabled: !!busy },
                    ]}
                  />
                </div>
              </>
            )}
          </li>
        ))}
        {users.length === 0 ? <li className="px-3 py-3 text-[13px] text-sub">Belum ada akun.</li> : null}
      </ul>
      <TempPasswordDialog result={temp} onClose={() => setTemp(null)} />
    </>
  )
}

const STATION_STATUS: Record<AdminStation['status'], { label: string; tone: Tone }> = {
  idle: { label: 'Kosong', tone: 'neutral' },
  running: { label: 'Main', tone: 'success' },
  paused: { label: 'Jeda', tone: 'info' },
  ended: { label: 'Waktu habis', tone: 'warning' },
  maintenance: { label: 'Perawatan', tone: 'dark' },
}

/** Stasiun & TV rental (hanya dilihat). */
export function TenantEquipment({ tenant: t }: { tenant: AdminTenantDetail }) {
  const stations = t.stations ?? []
  const devices = t.devices ?? []
  return (
    <div className="grid gap-3 lg:grid-cols-2">
      <div className="min-w-0 rounded-xl border border-line">
        <p className="flex items-center gap-1.5 border-b border-line px-3 py-2 text-[13px] font-extrabold">
          <Gamepad2 className="size-4 text-primary" /> Stasiun ({stations.length})
        </p>
        <ul className="divide-y divide-line">
          {stations.map((s) => (
            <StationRow key={s.id} station={s} />
          ))}
          {stations.length === 0 ? <li className="px-3 py-3 text-[13px] text-sub">Belum ada stasiun.</li> : null}
        </ul>
      </div>
      <div className="min-w-0 rounded-xl border border-line">
        <p className="flex items-center gap-1.5 border-b border-line px-3 py-2 text-[13px] font-extrabold">
          <Tv className="size-4 text-primary" /> TV terpasang ({devices.length})
        </p>
        <ul className="divide-y divide-line">
          {devices.map((d) => (
            <DeviceRow key={d.id} device={d} />
          ))}
          {devices.length === 0 ? <li className="px-3 py-3 text-[13px] text-sub">Belum ada TV yang dipasangkan.</li> : null}
        </ul>
      </div>
    </div>
  )
}

function StationRow({ station: s }: { station: AdminStation }) {
  const st = STATION_STATUS[s.status] ?? { label: s.status, tone: 'neutral' as Tone }
  return (
    <li className="flex items-center gap-2 px-3 py-2">
      <div className="min-w-0 flex-1">
        <p className="truncate text-[13.5px] font-bold">{s.name}</p>
        <p className="truncate text-[12px] text-sub">{[s.code, s.console_type].filter(Boolean).join(' · ')}</p>
      </div>
      <Pill tone={st.tone} dot={s.status === 'running'}>{st.label}</Pill>
    </li>
  )
}

function DeviceRow({ device: d }: { device: AdminDevice }) {
  return (
    <li className="flex items-center gap-2 px-3 py-2">
      <div className="min-w-0 flex-1">
        <p className="truncate text-[13.5px] font-bold">{d.name || 'TV tanpa nama'}</p>
        <p className="truncate text-[12px] text-sub">
          {[d.station_name, d.model, d.app_version ? `v${d.app_version}` : ''].filter(Boolean).join(' · ') || '-'}
        </p>
      </div>
      <div className="shrink-0 text-right">
        <Pill tone={d.online ? 'success' : 'neutral'} dot={d.online}>{d.online ? 'Online' : 'Offline'}</Pill>
        {!d.online ? <p className="mt-0.5 text-[11px] text-muted">{d.last_seen_at ? Fmt.ago(d.last_seen_at) : 'belum pernah'}</p> : null}
      </div>
    </li>
  )
}

/** Catatan internal tim Sissi untuk rental ini (tidak terlihat oleh rental). */
export function TenantNotes({ tenantId }: { tenantId: string }) {
  const qc = useQueryClient()
  const q = useTenantNotes(tenantId)
  const [body, setBody] = useState('')
  const [saving, setSaving] = useState(false)
  const [deleting, setDeleting] = useState<string | null>(null)
  const notes = q.data ?? []

  const add = async () => {
    const v = body.trim()
    if (!v) return
    setSaving(true)
    try {
      await addTenantNote(tenantId, v)
      setBody('')
      await qc.invalidateQueries({ queryKey: adminKeys.notes(tenantId) })
      void qc.invalidateQueries({ queryKey: adminKeys.auditAll })
    } catch (e) {
      toast.error('Gagal menyimpan catatan', errorMessage(e))
    } finally {
      setSaving(false)
    }
  }

  const remove = async (id: string) => {
    if (!(await confirm({ title: 'Hapus catatan ini?', confirmLabel: 'Hapus', danger: true }))) return
    setDeleting(id)
    try {
      await deleteTenantNote(tenantId, id)
      await qc.invalidateQueries({ queryKey: adminKeys.notes(tenantId) })
      void qc.invalidateQueries({ queryKey: adminKeys.auditAll })
    } catch (e) {
      toast.error('Gagal menghapus', errorMessage(e))
    } finally {
      setDeleting(null)
    }
  }

  return (
    <div>
      <Textarea
        value={body}
        maxLength={2000}
        rows={3}
        placeholder="Mis. sudah ditelepon, minta demo TV hari Sabtu…"
        onChange={(e) => setBody(e.target.value)}
        onKeyDown={(e) => {
          if (e.key === 'Enter' && (e.metaKey || e.ctrlKey)) void add()
        }}
        aria-label="Catatan baru"
      />
      <div className="mt-2 flex items-center justify-between gap-2">
        <span className="text-[11.5px] text-muted">Hanya terlihat oleh tim Sissi.</span>
        <Button size="sm" loading={saving} disabled={!body.trim()} onClick={() => void add()}>
          <StickyNote /> Tambah catatan
        </Button>
      </div>
      <div className="mt-3">
        {q.isPending ? (
          <div className="grid h-12 place-items-center"><Spinner /></div>
        ) : q.isError ? (
          <ErrorState message={errorMessage(q.error)} onRetry={() => void q.refetch()} className="py-4" />
        ) : notes.length === 0 ? (
          <p className="text-[13px] text-sub">Belum ada catatan.</p>
        ) : (
          <ul className="space-y-2">
            {notes.map((n) => (
              <li key={n.id} className="group rounded-xl bg-warning-light/50 px-3 py-2.5">
                <p className="text-[13.5px] break-words whitespace-pre-wrap">{n.body}</p>
                <div className="mt-1 flex items-center gap-2">
                  <p className="min-w-0 flex-1 truncate text-[11.5px] text-sub">{n.author || '-'} · {Fmt.dateTime(n.created_at)}</p>
                  <Button variant="ghost" size="icon-sm" className="size-7" aria-label="Hapus catatan" loading={deleting === n.id} onClick={() => void remove(n.id)}>
                    {deleting === n.id ? null : <Trash2 />}
                  </Button>
                </div>
              </li>
            ))}
          </ul>
        )}
      </div>
    </div>
  )
}

/** 10 log terbaru untuk rental ini. */
export function TenantRecentLog({ tenantId }: { tenantId: string }) {
  const q = useAuditLog({ tenant_id: tenantId, limit: 10, page: 1 })
  const items = q.data?.items ?? []
  return (
    <div>
      {q.isPending ? (
        <div className="grid h-12 place-items-center"><Spinner /></div>
      ) : q.isError ? (
        <ErrorState message={errorMessage(q.error)} onRetry={() => void q.refetch()} className="py-4" />
      ) : items.length === 0 ? (
        <p className="text-[13px] text-sub">Belum ada tindakan admin untuk rental ini.</p>
      ) : (
        <ol className="space-y-2.5">
          {items.map((e) => (
            <AuditLine key={e.id} entry={e} />
          ))}
        </ol>
      )}
      <Link to={`/admin/log?tenant_id=${tenantId}`} className="mt-3 inline-block text-[13px] font-bold text-primary-dark hover:underline">
        Lihat semua log rental ini
      </Link>
    </div>
  )
}

function AuditLine({ entry: e }: { entry: AuditEntry }) {
  const detail = auditDetailText(e.detail)
  return (
    <li className="flex gap-2.5">
      <span className="mt-1.5 size-2 shrink-0 rounded-full bg-primary" />
      <div className="min-w-0">
        <p className="text-[13px] font-bold">{auditActionLabel(e.action)}{e.target ? <span className="font-semibold text-sub"> · {e.target}</span> : null}</p>
        {detail ? <p className="text-[12px] break-words text-sub">{detail}</p> : null}
        <p className="text-[11.5px] text-muted">{e.actor_name || '-'} · {Fmt.dateTime(e.created_at)}</p>
      </div>
    </li>
  )
}
