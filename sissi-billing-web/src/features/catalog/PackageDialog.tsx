import { useQueryClient } from '@tanstack/react-query'
import { Package, Trash2 } from 'lucide-react'
import { useState } from 'react'
import { api, errorMessage } from '@/api/client'
import { qk } from '@/api/hooks'
import { Button } from '@/components/ui/button'
import { confirm } from '@/components/ui/confirm-store'
import { Dialog } from '@/components/ui/dialog'
import { Field, Input, MoneyInput } from '@/components/ui/input'
import { toast } from '@/components/ui/toast'
import { Fmt } from '@/lib/format'
import type { RentalPackage } from '@/types/api'
import { CONSOLE_TYPES, toInt } from './catalog'
import { ChoiceChips, FieldGroup, SwitchRow } from './parts'

interface Props {
  open: boolean
  onClose: () => void
  pkg: RentalPackage | null
}

export function PackageDialog(props: Props) {
  return props.open ? <PackageBody {...props} /> : null
}

function PackageBody({ onClose, pkg }: Props) {
  const qc = useQueryClient()
  const [name, setName] = useState(pkg?.name ?? '')
  const [console_, setConsole] = useState(pkg?.console_type ?? '')
  const [minutes, setMinutes] = useState(String(pkg?.duration_minutes ?? 60))
  const [price, setPrice] = useState(pkg?.price ?? 10000)
  const [active, setActive] = useState(pkg?.is_active ?? true)
  const [saving, setSaving] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const mins = toInt(minutes) ?? 0

  const done = (msg: string) => {
    void qc.invalidateQueries({ queryKey: qk.packages })
    toast.success(msg)
    onClose()
  }

  const save = async () => {
    if (!name.trim()) return setError('Nama paket wajib diisi.')
    if (mins < 1) return setError('Durasi minimal 1 menit.')
    setSaving(true)
    setError(null)
    const body = { name: name.trim(), console_type: console_, duration_minutes: mins, price, is_active: active }
    try {
      if (pkg) await api.put(`/packages/${pkg.id}`, body)
      else await api.post('/packages', body)
      done('Paket disimpan')
    } catch (e) {
      toast.error('Gagal menyimpan', errorMessage(e))
    } finally {
      setSaving(false)
    }
  }

  const remove = async () => {
    if (!pkg) return
    if (!(await confirm({ title: `Hapus paket ${pkg.name}?`, message: 'Sesi yang sudah berjalan dengan paket ini tidak terpengaruh.', confirmLabel: 'Hapus', danger: true }))) return
    setSaving(true)
    try {
      await api.del(`/packages/${pkg.id}`)
      done('Paket dihapus')
    } catch (e) {
      toast.error('Gagal menghapus', errorMessage(e))
    } finally {
      setSaving(false)
    }
  }

  return (
    <Dialog
      open
      onOpenChange={(o) => !o && onClose()}
      title={pkg ? 'Ubah paket' : 'Paket baru'}
      subtitle="Waktu main prabayar dengan harga tetap."
      icon={<Package />}
      closable={!saving}
      actions={
        <>
          {pkg ? (
            <Button variant="danger-soft" onClick={remove} disabled={saving}>
              <Trash2 /> Hapus
            </Button>
          ) : (
            <Button variant="outline" onClick={onClose} disabled={saving}>Batal</Button>
          )}
          <Button onClick={save} loading={saving}>Simpan</Button>
        </>
      }
    >
      <form className="space-y-4 pb-2" onSubmit={(e) => (e.preventDefault(), void save())}>
        <Field label="Nama paket">
          <Input value={name} onChange={(e) => setName(e.target.value)} placeholder="3 Jam Hemat" autoFocus={!pkg} />
        </Field>
        <FieldGroup label="Berlaku untuk">
          <ChoiceChips value={console_} onChange={setConsole} options={[{ value: '', label: 'Semua stasiun' }, ...CONSOLE_TYPES.map((c) => ({ value: c, label: c }))]} />
        </FieldGroup>
        <div className="grid grid-cols-2 gap-3">
          <Field label="Durasi (menit)" hint={mins > 0 ? Fmt.minutes(mins) : undefined}>
            <Input value={minutes} onChange={(e) => setMinutes(e.target.value.replace(/\D/g, ''))} inputMode="numeric" />
          </Field>
          <Field label="Harga" hint={mins > 0 && price > 0 ? `≈ ${Fmt.rupiah(Math.round((price * 60) / mins))}/jam` : undefined}>
            <MoneyInput value={price} onChange={setPrice} placeholder="0" />
          </Field>
        </div>
        <SwitchRow checked={active} onChange={setActive} title="Aktif · tampil di TV dan dialog mulai sesi" />
        {error ? <p className="text-[13px] font-semibold text-danger">{error}</p> : null}
        <button type="submit" className="hidden" />
      </form>
    </Dialog>
  )
}
