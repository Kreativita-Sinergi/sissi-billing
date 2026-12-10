import { KeyRound } from 'lucide-react'
import { useState } from 'react'
import { api, errorMessage } from '@/api/client'
import { Button } from '@/components/ui/button'
import { Dialog } from '@/components/ui/dialog'
import { Field, Input } from '@/components/ui/input'
import { toast } from '@/components/ui/toast'
import { useAuth } from '@/store/auth'

/** Ganti password. `forced` = setelah login dengan password bawaan (tidak bisa ditutup). */
export function ChangePasswordDialog(props: { open: boolean; onOpenChange: (o: boolean) => void; forced?: boolean }) {
  return props.open ? <ChangePasswordBody onOpenChange={props.onOpenChange} forced={props.forced} /> : null
}

function ChangePasswordBody({ onOpenChange, forced = false }: { onOpenChange: (o: boolean) => void; forced?: boolean }) {
  const open = true
  const clearMustChange = useAuth((s) => s.clearMustChange)
  const signOut = useAuth((s) => s.signOut)
  const [oldPw, setOldPw] = useState('')
  const [newPw, setNewPw] = useState('')
  const [confirmPw, setConfirmPw] = useState('')
  const [error, setError] = useState<string | null>(null)
  const [loading, setLoading] = useState(false)

  const submit = async () => {
    if (newPw.length < 6) return setError('Password baru minimal 6 karakter')
    if (newPw !== confirmPw) return setError('Konfirmasi password tidak sama')
    setLoading(true)
    setError(null)
    try {
      await api.post('/auth/change-password', { old_password: oldPw, new_password: newPw })
      clearMustChange()
      toast.success('Password diganti', 'Pakai password baru saat login berikutnya.')
      onOpenChange(false)
    } catch (e) {
      setError(errorMessage(e))
    } finally {
      setLoading(false)
    }
  }

  return (
    <Dialog
      open={open}
      onOpenChange={onOpenChange}
      closable={!forced}
      title={forced ? 'Ganti password dulu' : 'Ganti password'}
      subtitle={forced ? 'Password bawaan atau sementara (dari tim Sissi) harus diganti dengan password Anda sendiri' : undefined}
      icon={<KeyRound />}
      tone={forced ? 'danger' : 'primary'}
      width={460}
      actions={
        <>
          {forced ? (
            <Button variant="outline" onClick={signOut}>Keluar</Button>
          ) : (
            <Button variant="outline" onClick={() => onOpenChange(false)}>Batal</Button>
          )}
          <Button loading={loading} onClick={submit}>Simpan password</Button>
        </>
      }
    >
      <form className="space-y-4 pb-2" onSubmit={(e) => (e.preventDefault(), void submit())}>
        <Field label="Password lama">
          <Input type="password" autoComplete="current-password" value={oldPw} onChange={(e) => setOldPw(e.target.value)} autoFocus />
        </Field>
        <Field label="Password baru" hint="Minimal 6 karakter, jangan 123456 / admin123">
          <Input type="password" autoComplete="new-password" value={newPw} onChange={(e) => setNewPw(e.target.value)} />
        </Field>
        <Field label="Ulangi password baru">
          <Input type="password" autoComplete="new-password" value={confirmPw} onChange={(e) => setConfirmPw(e.target.value)} />
        </Field>
        {error ? <p className="text-[13px] font-semibold text-danger">{error}</p> : null}
        <button type="submit" className="hidden" />
      </form>
    </Dialog>
  )
}
