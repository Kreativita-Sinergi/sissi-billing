import { useQueryClient } from '@tanstack/react-query'
import { CalendarDays, Moon, Percent, Sun, Trash2 } from 'lucide-react'
import { useState } from 'react'
import { api, errorMessage } from '@/api/client'
import { qk } from '@/api/hooks'
import { Button } from '@/components/ui/button'
import { confirm } from '@/components/ui/confirm-store'
import { Dialog } from '@/components/ui/dialog'
import { Field, Input, MoneyInput } from '@/components/ui/input'
import { toast } from '@/components/ui/toast'
import { Fmt } from '@/lib/format'
import { cn } from '@/lib/utils'
import { useRealtime } from '@/store/realtime'
import type { RatePlan, RateRule } from '@/types/api'
import { DAY_NAMES, hhmm, parseHhmm, round500 } from './catalog'
import { FieldGroup, SwitchRow } from './parts'

interface Props {
  open: boolean
  onClose: () => void
  plan: RatePlan | null
  rule: RateRule | null
}

/** Aturan tarif per jam: happy hour siang, tarif malam, promo akhir pekan. */
export function RateRuleDialog(props: Props) {
  return props.open && props.plan ? <RateRuleBody {...props} plan={props.plan} /> : null
}

const PRESETS = [
  { label: 'Happy hour siang (Sen–Jum 10–15)', icon: <Sun className="text-warning" />, name: 'Happy Hour', days: [1, 2, 3, 4, 5], start: 600, end: 900, factor: 0.7 },
  { label: 'Tarif malam (22–02)', icon: <Moon className="text-purple" />, name: 'Tarif Malam', days: [1, 2, 3, 4, 5, 6, 7], start: 1320, end: 120, factor: 1.25 },
  { label: 'Akhir pekan', icon: <CalendarDays className="text-info" />, name: 'Akhir Pekan', days: [6, 7], start: 600, end: 1439, factor: 1.15 },
]

function RateRuleBody({ onClose, plan, rule }: Props & { plan: RatePlan }) {
  const qc = useQueryClient()
  const base = plan.price_per_hour
  const [name, setName] = useState(rule?.name ?? 'Happy Hour')
  const [price, setPrice] = useState(rule?.price_per_hour ?? round500(base * 0.7))
  const [days, setDays] = useState<number[]>(rule?.days ?? [1, 2, 3, 4, 5])
  const [start, setStart] = useState(rule?.start_minute ?? 600)
  const [end, setEnd] = useState(rule?.end_minute ?? 900)
  const [active, setActive] = useState(rule?.is_active ?? true)
  const [saving, setSaving] = useState(false)

  const diff = base === 0 ? 0 : Math.round(((price - base) * 100) / base)
  const crosses = end <= start

  const preset = (p: (typeof PRESETS)[number]) => {
    setName(p.name)
    setDays(p.days)
    setStart(p.start)
    setEnd(p.end)
    setPrice(round500(base * p.factor))
  }

  const toggleDay = (d: number) => setDays((cur) => (cur.includes(d) ? cur.filter((x) => x !== d) : [...cur, d]))

  const done = (msg: string, sub?: string) => {
    void qc.invalidateQueries({ queryKey: qk.ratePlans })
    void useRealtime.getState().refresh()
    toast.success(msg, sub)
    onClose()
  }

  const save = async () => {
    if (days.length === 0) return toast.error('Pilih hari', 'Minimal satu hari.')
    if (!name.trim()) return toast.error('Nama wajib diisi', 'Nama tampil di monitor & TV.')
    setSaving(true)
    const body = { name: name.trim(), days: [...days].sort((a, b) => a - b), start_minute: start, end_minute: end, price_per_hour: price, is_active: active }
    try {
      if (rule) await api.put(`/rate-rules/${rule.id}`, body)
      else await api.post(`/rate-plans/${plan.id}/rules`, body)
      done(`Aturan "${name.trim()}" disimpan`, 'Harga di monitor & TV langsung menyesuaikan.')
    } catch (e) {
      toast.error('Gagal menyimpan', errorMessage(e))
    } finally {
      setSaving(false)
    }
  }

  const remove = async () => {
    if (!rule) return
    if (!(await confirm({ title: `Hapus ${rule.name}?`, message: `${plan.name} kembali ke harga normal pada jam tersebut.`, confirmLabel: 'Hapus', danger: true }))) return
    setSaving(true)
    try {
      await api.del(`/rate-rules/${rule.id}`)
      done('Aturan dihapus')
    } catch (e) {
      toast.error('Gagal', errorMessage(e))
    } finally {
      setSaving(false)
    }
  }

  return (
    <Dialog
      open
      onOpenChange={(o) => !o && onClose()}
      title={rule ? `Ubah ${rule.name}` : 'Tarif khusus baru'}
      subtitle={`${plan.name} · harga normal ${Fmt.rupiah(base)}/jam`}
      icon={<Percent />}
      tone="info"
      width={560}
      closable={!saving}
      actions={
        <>
          {rule ? (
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
        {!rule ? (
          <div>
            <p className="mb-2 text-[13px] font-bold">Cepat</p>
            <div className="flex flex-wrap gap-2">
              {PRESETS.map((p) => (
                <button key={p.name} type="button" onClick={() => preset(p)} className="inline-flex items-center gap-1.5 rounded-full border border-line-strong bg-white px-3 py-1.5 text-[12.5px] font-bold hover:border-primary [&_svg]:size-[15px]">
                  {p.icon}
                  {p.label}
                </button>
              ))}
            </div>
          </div>
        ) : null}
        <Field label="Nama (tampil di monitor & TV)">
          <Input value={name} onChange={(e) => setName(e.target.value)} />
        </Field>
        <FieldGroup label="Hari">
          <div className="flex flex-wrap gap-1.5">
            {DAY_NAMES.map((d, i) => {
              const on = days.includes(i + 1)
              return (
                <button key={d} type="button" onClick={() => toggleDay(i + 1)} className={cn('h-9 w-12 rounded-lg border text-[13px] font-bold transition-all', on ? 'border-purple bg-lilac text-purple' : 'border-line-strong bg-white text-sub hover:border-purple')}>
                  {d}
                </button>
              )
            })}
          </div>
        </FieldGroup>
        <div className="grid grid-cols-3 gap-3">
          <Field label="Mulai">
            <TimeInput value={start} onChange={setStart} />
          </Field>
          <Field label="Sampai" hint={crosses ? 'Melewati tengah malam' : undefined}>
            <TimeInput value={end} onChange={setEnd} />
          </Field>
          <Field label="Harga per jam">
            <MoneyInput value={price} onChange={setPrice} placeholder="0" />
          </Field>
        </div>
        <p className="rounded-xl bg-lilac px-4 py-3 text-[12.5px] leading-relaxed font-bold text-purple">
          {diff === 0
            ? 'Sama dengan harga normal.'
            : `${diff < 0 ? `Lebih murah ${-diff}%` : `Lebih mahal ${diff}%`} dari harga normal. Argo ditagih per menit sesuai jam main; sesi yang melewati jam ini otomatis kembali ke harga normal.`}
        </p>
        <SwitchRow checked={active} onChange={setActive} title="Aktif" />
        <button type="submit" className="hidden" />
      </form>
    </Dialog>
  )
}

function TimeInput({ value, onChange }: { value: number; onChange: (v: number) => void }) {
  return (
    <Input type="time" step={60} value={hhmm(value)} onChange={(e) => e.target.value && onChange(parseHhmm(e.target.value))} className="tabular font-bold [&::-webkit-calendar-picker-indicator]:cursor-pointer [&::-webkit-calendar-picker-indicator]:opacity-60" />
  )
}
