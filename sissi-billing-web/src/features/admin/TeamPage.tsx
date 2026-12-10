import { useQueryClient } from '@tanstack/react-query'
import { KeyRound, MoreHorizontal, Plus, ShieldCheck, Trash2, UserCheck, UserPlus, UserX } from 'lucide-react'
import { useState } from 'react'
import { errorMessage } from '@/api/client'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { Card } from '@/components/ui/card'
import { confirm } from '@/components/ui/confirm-store'
import { Dialog } from '@/components/ui/dialog'
import { Field, Input } from '@/components/ui/input'
import { Menu } from '@/components/ui/menu'
import { PageHeader } from '@/components/ui/misc'
import { EmptyState, ErrorState, LoadingState, Spinner } from '@/components/ui/states'
import { toast } from '@/components/ui/toast'
import { useDocumentMeta } from '@/hooks/useDocumentMeta'
import { Fmt } from '@/lib/format'
import { cn } from '@/lib/utils'
import type { TeamMember } from '@/types/api'
import { adminKeys, createTeamMember, deleteTeamMember, resetTeamMemberPassword, setTeamMemberActive, useTeam } from './admin'
import { TempPasswordDialog } from './parts'

type Temp = { title: string; who: string; username: string; password: string } | null

/** Tim Admin Sissi: semua akun aktif di tenant platform adalah admin. */
export default function TeamPage() {
  useDocumentMeta('Tim admin — Admin Sissi')
  const qc = useQueryClient()
  const q = useTeam()
  const [adding, setAdding] = useState(false)
  const [busy, setBusy] = useState<string | null>(null)
  const [temp, setTemp] = useState<Temp>(null)
  const members = q.data ?? []
  const activeCount = members.filter((m) => m.is_active).length

  const act = async (m: TeamMember, fn: () => Promise<void>) => {
    setBusy(m.id)
    try {
      await fn()
      await qc.invalidateQueries({ queryKey: adminKeys.root })
    } catch (e) {
      toast.error('Gagal', errorMessage(e))
    } finally {
      setBusy(null)
    }
  }

  const toggle = async (m: TeamMember) => {
    if (m.is_active && !(await confirm({ title: `Nonaktifkan ${m.name}?`, message: `@${m.username} langsung keluar dan tidak bisa membuka Admin Sissi sampai diaktifkan lagi.`, confirmLabel: 'Nonaktifkan', danger: true }))) return
    void act(m, async () => {
      await setTeamMemberActive(m.id, !m.is_active)
      toast.success(m.is_active ? 'Admin dinonaktifkan' : 'Admin diaktifkan', `@${m.username}`)
    })
  }

  const reset = async (m: TeamMember) => {
    if (!(await confirm({ title: `Reset password ${m.name}?`, message: 'Password lama langsung tidak berlaku. Password sementara hanya ditampilkan sekali dan wajib diganti saat login.', confirmLabel: 'Reset password' }))) return
    void act(m, async () => {
      const res = await resetTeamMemberPassword(m.id)
      setTemp({ title: 'Password sementara dibuat', who: res.user?.name ?? m.name, username: res.user?.username ?? m.username, password: res.password })
    })
  }

  const remove = async (m: TeamMember) => {
    if (!(await confirm({ title: `Hapus admin ${m.name}?`, message: `Akun @${m.username} dihapus dan tidak bisa login lagi. Log aktivitasnya tetap tersimpan.`, confirmLabel: 'Hapus admin', danger: true }))) return
    void act(m, async () => {
      await deleteTeamMember(m.id)
      toast.success('Admin dihapus', `@${m.username}`)
    })
  }

  return (
    <div className="min-w-0">
      <PageHeader
        title="Tim admin"
        subtitle="Akun tim Sissi yang boleh membuka Admin Sissi. Akun baru mendapat password sementara yang wajib diganti saat login pertama."
        actions={
          <Button onClick={() => setAdding(true)}>
            <Plus /> Tambah admin
          </Button>
        }
      />
      <Card className="overflow-hidden">
        {q.isPending ? (
          <LoadingState className="h-[200px]" />
        ) : q.isError ? (
          <ErrorState message={errorMessage(q.error)} onRetry={() => void q.refetch()} />
        ) : members.length === 0 ? (
          <EmptyState icon={<ShieldCheck />} title="Belum ada admin" />
        ) : (
          <ul className="divide-y divide-line">
            {members.map((m) => {
              const lastActive = m.is_active && activeCount <= 1
              const lockReason = m.is_self ? 'Akun Anda sendiri' : lastActive ? 'Admin aktif terakhir' : null
              return (
                <li key={m.id} className="flex items-center gap-3 px-4 py-3">
                  <div className={cn('grid size-9 shrink-0 place-items-center rounded-full bg-charcoal text-[13px] font-extrabold text-white', !m.is_active && 'opacity-50')}>
                    {(m.name || '?').slice(0, 2).toUpperCase()}
                  </div>
                  <div className={cn('min-w-0 flex-1', !m.is_active && 'opacity-60')}>
                    <div className="flex min-w-0 flex-wrap items-center gap-1.5">
                      <p className="truncate text-[14px] font-extrabold">{m.name}</p>
                      {m.is_self ? <Pill tone="primary">Anda</Pill> : null}
                      {!m.is_active ? <Pill tone="danger">Nonaktif</Pill> : null}
                      {m.must_change_password ? <Pill tone="warning">Wajib ganti password</Pill> : null}
                    </div>
                    <p className="truncate text-[12.5px] text-sub">
                      @{m.username} · {m.last_login_at ? `login ${Fmt.ago(m.last_login_at)}` : 'belum login'} · dibuat {Fmt.date(m.created_at)}
                    </p>
                  </div>
                  {busy === m.id ? (
                    <Spinner className="size-4" />
                  ) : m.is_self ? (
                    <span className="hidden shrink-0 text-[12px] text-muted sm:inline">Ganti password lewat ikon kunci di menu</span>
                  ) : (
                    <Menu
                      trigger={
                        <Button variant="outline" size="sm" aria-label={`Aksi untuk ${m.name}`} disabled={!!busy}>
                          <MoreHorizontal /> <span className="hidden sm:inline">Aksi</span>
                        </Button>
                      }
                      items={[
                        { label: 'Reset password', icon: <KeyRound />, onSelect: () => void reset(m) },
                        {
                          label: m.is_active ? (lockReason ? `Nonaktifkan (${lockReason.toLowerCase()})` : 'Nonaktifkan') : 'Aktifkan',
                          icon: m.is_active ? <UserX /> : <UserCheck />,
                          danger: m.is_active,
                          disabled: m.is_active && !!lockReason,
                          onSelect: () => void toggle(m),
                        },
                        { label: lastActive ? 'Hapus (admin aktif terakhir)' : 'Hapus admin', icon: <Trash2 />, danger: true, disabled: lastActive, onSelect: () => void remove(m) },
                      ]}
                    />
                  )}
                </li>
              )
            })}
          </ul>
        )}
      </Card>
      <p className="mt-3 text-[12.5px] text-sub">Semua akun aktif di tim ini adalah Admin Sissi. Anda tidak bisa menonaktifkan atau menghapus akun sendiri, maupun admin aktif terakhir.</p>
      <AddAdminDialog
        open={adding}
        onClose={() => setAdding(false)}
        onCreated={(t) => {
          setAdding(false)
          setTemp(t)
        }}
      />
      <TempPasswordDialog result={temp} onClose={() => setTemp(null)} />
    </div>
  )
}

function AddAdminDialog({ open, onClose, onCreated }: { open: boolean; onClose: () => void; onCreated: (t: NonNullable<Temp>) => void }) {
  return open ? <AddAdminBody onClose={onClose} onCreated={onCreated} /> : null
}

const USERNAME_RE = /^[A-Za-z0-9._@-]{3,50}$/

function AddAdminBody({ onClose, onCreated }: { onClose: () => void; onCreated: (t: NonNullable<Temp>) => void }) {
  const qc = useQueryClient()
  const [name, setName] = useState('')
  const [username, setUsername] = useState('')
  const [error, setError] = useState<string | null>(null)
  const [saving, setSaving] = useState(false)

  const submit = async () => {
    const n = name.trim()
    const u = username.trim()
    if (!n) return setError('Nama wajib diisi')
    if (!USERNAME_RE.test(u)) return setError('Username 3–50 karakter: huruf, angka, titik, _, @, atau -')
    setSaving(true)
    setError(null)
    try {
      const res = await createTeamMember({ name: n, username: u })
      await qc.invalidateQueries({ queryKey: adminKeys.root })
      onCreated({ title: 'Admin baru dibuat', who: res.user?.name ?? n, username: res.user?.username ?? u, password: res.password })
    } catch (e) {
      setError(errorMessage(e))
    } finally {
      setSaving(false)
    }
  }

  return (
    <Dialog
      open
      onOpenChange={(o) => !o && onClose()}
      title="Tambah Admin Sissi"
      subtitle="Server membuat password sementara; admin baru wajib menggantinya saat login pertama."
      icon={<UserPlus />}
      actions={
        <>
          <Button variant="outline" onClick={onClose}>Batal</Button>
          <Button loading={saving} onClick={() => void submit()}>Buat akun</Button>
        </>
      }
    >
      <form className="space-y-3.5 pb-2" onSubmit={(e) => { e.preventDefault(); void submit() }}>
        <Field label="Nama">
          <Input value={name} maxLength={100} placeholder="Mis. Rina (CS)" onChange={(e) => setName(e.target.value)} autoFocus />
        </Field>
        <Field label="Username" hint="Dipakai untuk login. Tidak boleh sama dengan username rental mana pun.">
          <Input value={username} maxLength={50} placeholder="mis. rina-sissi" autoCapitalize="none" autoCorrect="off" spellCheck={false} onChange={(e) => setUsername(e.target.value)} />
        </Field>
        {error ? <p className="text-[13px] font-semibold text-danger">{error}</p> : null}
        <button type="submit" className="hidden" />
      </form>
    </Dialog>
  )
}
