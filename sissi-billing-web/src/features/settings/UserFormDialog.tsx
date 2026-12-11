import { useQueryClient } from '@tanstack/react-query'
import { Crown, Gamepad2, Layers, Monitor, ReceiptText, UserRound } from 'lucide-react'
import { useState } from 'react'
import { api, errorMessage } from '@/api/client'
import { qk } from '@/api/hooks'
import { Button } from '@/components/ui/button'
import { confirm } from '@/components/ui/confirm-store'
import { Dialog } from '@/components/ui/dialog'
import { Field, Input } from '@/components/ui/input'
import { Segmented, Switch } from '@/components/ui/misc'
import { toast } from '@/components/ui/toast'
import { useAuth } from '@/store/auth'
import type { Role, StationScope, User } from '@/types/api'

interface Props {
  open: boolean
  onOpenChange: (o: boolean) => void
  /** null = pengguna baru. */
  user: User | null
}

export function UserFormDialog(props: Props) {
  return props.open ? <UserFormBody {...props} /> : null
}

function UserFormBody({ onOpenChange, user }: Props) {
  const qc = useQueryClient()
  const me = useAuth((s) => s.user)
  const updateMe = useAuth((s) => s.updateUser)
  const editing = !!user
  const isMe = !!user && user.id === me?.id
  const [name, setName] = useState(user?.name ?? '')
  const [username, setUsername] = useState(user?.username ?? '')
  const [password, setPassword] = useState('')
  const [role, setRole] = useState<Role>(user?.role ?? 'kasir')
  const [active, setActive] = useState(user?.is_active ?? true)
  const [scope, setScope] = useState<StationScope>(user?.station_scope ?? 'all')
  const [error, setError] = useState<string | null>(null)
  const [saving, setSaving] = useState(false)
  const [deleting, setDeleting] = useState(false)

  const save = async () => {
    if (!name.trim() || !username.trim()) return setError('Nama dan username wajib diisi')
    if ((!editing || password) && password.length < 6) return setError('Password minimal 6 karakter')
    setSaving(true)
    setError(null)
    try {
      const body = { name: name.trim(), username: username.trim(), password, role, is_active: active, station_scope: role === 'owner' ? 'all' : scope }
      const saved = editing ? await api.put<User>(`/users/${user.id}`, body) : await api.post<User>('/users', body)
      if (isMe && saved) updateMe({ ...me, ...saved })
      void qc.invalidateQueries({ queryKey: qk.users })
      toast.success('Pengguna disimpan')
      onOpenChange(false)
    } catch (e) {
      setError(errorMessage(e))
    } finally {
      setSaving(false)
    }
  }

  const remove = async () => {
    if (!user) return
    if (!(await confirm({ title: 'Hapus pengguna?', message: `${user.name} tidak bisa login lagi.`, danger: true, confirmLabel: 'Hapus' }))) return
    setDeleting(true)
    try {
      await api.del(`/users/${user.id}`)
      void qc.invalidateQueries({ queryKey: qk.users })
      toast.success('Pengguna dihapus')
      onOpenChange(false)
    } catch (e) {
      toast.error('Gagal', errorMessage(e))
    } finally {
      setDeleting(false)
    }
  }

  return (
    <Dialog
      open
      onOpenChange={onOpenChange}
      title={editing ? `Ubah ${user.name}` : 'Pengguna baru'}
      icon={<UserRound />}
      width={480}
      actions={
        <>
          {editing && !isMe ? (
            <Button variant="danger-soft" loading={deleting} onClick={remove}>
              Hapus
            </Button>
          ) : (
            <Button variant="outline" onClick={() => onOpenChange(false)}>
              Batal
            </Button>
          )}
          <Button loading={saving} onClick={save}>
            Simpan
          </Button>
        </>
      }
    >
      {/* Bukan <form>: tombol Segmented bawaan tidak bertipe "button" sehingga akan ikut submit. */}
      <div className="space-y-4 pb-2" onKeyDown={(e) => e.key === 'Enter' && e.target instanceof HTMLInputElement && (e.preventDefault(), void save())}>
        <Field label="Nama">
          <Input value={name} onChange={(e) => setName(e.target.value)} autoFocus />
        </Field>
        <Field label="Username">
          <Input value={username} onChange={(e) => setUsername(e.target.value.replace(/\s/g, '').toLowerCase())} autoComplete="off" />
        </Field>
        <Field label={editing ? 'Password baru' : 'Password'} hint={editing ? 'Kosongkan bila tidak diganti. Minimal 6 karakter.' : 'Minimal 6 karakter.'}>
          <Input type="password" value={password} onChange={(e) => setPassword(e.target.value)} autoComplete="new-password" />
        </Field>
        <div>
          <span className="mb-1.5 block text-[13px] font-bold text-ink">Peran</span>
          <Segmented<Role>
            value={role}
            onChange={(v) => !isMe && setRole(v)}
            className={isMe ? 'pointer-events-none opacity-60' : undefined}
            options={[
              { value: 'kasir', label: 'Kasir', icon: <ReceiptText /> },
              { value: 'owner', label: 'Pemilik', icon: <Crown /> },
            ]}
          />
          <p className="mt-1 text-[12.5px] text-muted">
            {isMe ? 'Peran akun Anda sendiri tidak bisa diubah.' : role === 'owner' ? 'Bisa melihat laporan dan mengubah data master.' : 'Mengurus sesi main dan pembayaran.'}
          </p>
        </div>
        {role === 'kasir' ? (
          <div>
            <span className="mb-1.5 block text-[13px] font-bold text-ink">Boleh mengatur</span>
            <Segmented<StationScope>
              value={scope}
              onChange={setScope}
              options={[
                { value: 'all', label: 'PS & PC', icon: <Layers /> },
                { value: 'console', label: 'PlayStation', icon: <Gamepad2 /> },
                { value: 'pc', label: 'PC warnet', icon: <Monitor /> },
              ]}
            />
            <p className="mt-1 text-[12.5px] text-muted">
              {scope === 'all'
                ? 'Kasir ini mengurus stasiun PlayStation dan PC warnet.'
                : scope === 'console'
                  ? 'Kasir ini hanya melihat dan mengatur stasiun PlayStation.'
                  : 'Kasir ini hanya melihat dan mengatur PC warnet.'}
            </p>
          </div>
        ) : null}
        {!isMe ? (
          <label className="flex cursor-pointer items-center gap-3 rounded-xl bg-surface-alt p-3">
            <div className="min-w-0 flex-1">
              <p className="text-[14px] font-bold">Aktif</p>
              <p className="text-[12.5px] text-sub">Pengguna nonaktif tidak bisa login.</p>
            </div>
            <Switch checked={active} onCheckedChange={setActive} />
          </label>
        ) : null}
        {error ? <p className="text-[13px] font-semibold text-danger">{error}</p> : null}
      </div>
    </Dialog>
  )
}
