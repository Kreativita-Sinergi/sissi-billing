import { useQueryClient } from '@tanstack/react-query'
import { Calculator, Trash2, Wallet } from 'lucide-react'
import { useState } from 'react'
import { api, errorMessage } from '@/api/client'
import { qk } from '@/api/hooks'
import { Button } from '@/components/ui/button'
import { confirm } from '@/components/ui/confirm-store'
import { Dialog } from '@/components/ui/dialog'
import { Field, Input, MoneyInput } from '@/components/ui/input'
import { toast } from '@/components/ui/toast'
import { Fmt } from '@/lib/format'
import { useRealtime } from '@/store/realtime'
import type { RatePlan } from '@/types/api'
import { CONSOLE_TYPES, simulateBill, toInt } from './catalog'
import { ChoiceChips, FieldGroup, SwitchRow } from './parts'

interface Props {
  open: boolean
  onClose: () => void
  plan: RatePlan | null
}

export function RatePlanDialog(props: Props) {
  return props.open ? <RatePlanBody {...props} /> : null
}

function RatePlanBody({ onClose, plan }: Props) {
  const qc = useQueryClient()
  const [name, setName] = useState(plan?.name ?? '')
  const [console_, setConsole] = useState(plan?.console_type ?? 'PS4')
  const [price, setPrice] = useState(plan?.price_per_hour ?? 8000)
  const [min, setMin] = useState(String(plan?.min_minutes ?? 30))
  const [round, setRound] = useState(String(plan?.rounding_minutes ?? 5))
  const [active, setActive] = useState(plan?.is_active ?? true)
  const [saving, setSaving] = useState(false)
  const [error, setError] = useState<string | null>(null)

  const minM = toInt(min) ?? 0
  const roundM = Math.min(60, Math.max(1, toInt(round) ?? 1))

  const done = (msg: string) => {
    void qc.invalidateQueries({ queryKey: qk.ratePlans })
    // Harga per jam di monitor ikut berubah.
    void useRealtime.getState().refresh()
    toast.success(msg)
    onClose()
  }

  const save = async () => {
    if (!name.trim()) return setError('Nama tarif wajib diisi.')
    setSaving(true)
    setError(null)
    const body = { name: name.trim(), console_type: console_, price_per_hour: price, min_minutes: minM, rounding_minutes: roundM, is_active: active }
    try {
      if (plan) await api.put(`/rate-plans/${plan.id}`, body)
      else await api.post('/rate-plans', body)
      done('Tarif disimpan')
    } catch (e) {
      toast.error('Gagal menyimpan', errorMessage(e))
    } finally {
      setSaving(false)
    }
  }

  const remove = async () => {
    if (!plan) return
    const ok = await confirm({
      title: `Hapus tarif ${plan.name}?`,
      message: plan.station_count > 0 ? `Tarif ini masih dipakai ${plan.station_count} stasiun. Pindahkan stasiunnya ke tarif lain dulu.` : 'Tarif khusus di dalamnya ikut terhapus.',
      confirmLabel: 'Hapus',
      danger: true,
    })
    if (!ok) return
    setSaving(true)
    try {
      await api.del(`/rate-plans/${plan.id}`)
      done('Tarif dihapus')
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
      title={plan ? 'Ubah tarif' : 'Tarif baru'}
      subtitle={plan ? `${plan.name} · dipakai ${plan.station_count} stasiun` : 'Harga argo per jam untuk satu jenis konsol.'}
      icon={<Wallet />}
      closable={!saving}
      actions={
        <>
          {plan ? (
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
        <Field label="Nama tarif">
          <Input value={name} onChange={(e) => setName(e.target.value)} placeholder="Reguler PS4" autoFocus={!plan} />
        </Field>
        <FieldGroup label="Konsol">
          <ChoiceChips value={console_} onChange={setConsole} options={CONSOLE_TYPES.map((c) => ({ value: c, label: c }))} />
        </FieldGroup>
        <div className="grid grid-cols-3 gap-3">
          <Field label="Harga per jam">
            <MoneyInput value={price} onChange={setPrice} placeholder="0" />
          </Field>
          <Field label="Minimal (menit)">
            <Input value={min} onChange={(e) => setMin(e.target.value.replace(/\D/g, ''))} inputMode="numeric" />
          </Field>
          <Field label="Bulatkan per (menit)">
            <Input value={round} onChange={(e) => setRound(e.target.value.replace(/\D/g, ''))} inputMode="numeric" />
          </Field>
        </div>
        <div className="rounded-xl bg-peach p-4">
          <p className="mb-2 flex items-center gap-2 text-[13.5px] font-extrabold text-primary-dark">
            <Calculator className="size-4" /> Simulasi tagihan argo
          </p>
          <div className="grid grid-cols-2 gap-x-6 gap-y-1">
            {[10, 47, 60, 95].map((m) => (
              <div key={m} className="flex justify-between text-[13px]">
                <span className="text-sub">Main {m} menit</span>
                <span className="tabular font-extrabold">{Fmt.rupiah(simulateBill(price, minM, roundM, m))}</span>
              </div>
            ))}
          </div>
        </div>
        <SwitchRow checked={active} onChange={setActive} title="Aktif" />
        {error ? <p className="text-[13px] font-semibold text-danger">{error}</p> : null}
        <button type="submit" className="hidden" />
      </form>
    </Dialog>
  )
}
