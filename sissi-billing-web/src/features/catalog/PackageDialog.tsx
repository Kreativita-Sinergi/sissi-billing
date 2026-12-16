import { useQueryClient } from '@tanstack/react-query'
import { Minus, Package, Plus, Trash2 } from 'lucide-react'
import { useState } from 'react'
import { api, errorMessage } from '@/api/client'
import { qk, useProducts } from '@/api/hooks'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { confirm } from '@/components/ui/confirm-store'
import { Dialog } from '@/components/ui/dialog'
import { Field, Input, MoneyInput } from '@/components/ui/input'
import { toast } from '@/components/ui/toast'
import { Fmt } from '@/lib/format'
import { hasWindow, packageWindowLabel } from '@/lib/packageWindow'
import { cn } from '@/lib/utils'
import type { RentalPackage } from '@/types/api'
import { CONSOLE_TYPES, DAY_NAMES, toInt } from './catalog'
import { ChoiceChips, FieldGroup, SelectBox, SwitchRow, TimeInput } from './parts'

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
  const products = (useProducts().data ?? []).filter((p) => p.is_active)
  const [name, setName] = useState(pkg?.name ?? '')
  const [console_, setConsole] = useState(pkg?.console_type ?? '')
  const [minutes, setMinutes] = useState(String(pkg?.duration_minutes ?? 60))
  const [price, setPrice] = useState(pkg?.price ?? 10000)
  const [active, setActive] = useState(pkg?.is_active ?? true)
  const [limited, setLimited] = useState(pkg ? hasWindow(pkg) : false)
  const [days, setDays] = useState<number[]>(pkg && hasWindow(pkg) ? pkg.available_days! : [1, 2, 3, 4, 5])
  const [from, setFrom] = useState(pkg && hasWindow(pkg) ? (pkg.available_start ?? 0) : 510)
  const [until, setUntil] = useState(pkg && hasWindow(pkg) ? (pkg.available_end ?? 0) : 690)
  const [comboItems, setComboItems] = useState<{ product_id: string; qty: number }[]>(
    () => (pkg?.items ?? []).map((it) => ({ product_id: it.product_id, qty: it.qty })),
  )
  const [pickProd, setPickProd] = useState('')
  const [saving, setSaving] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const mins = toInt(minutes) ?? 0

  const addComboItem = () => {
    const pid = pickProd || products[0]?.id
    if (!pid) return
    setComboItems((prev) => {
      const idx = prev.findIndex((x) => x.product_id === pid)
      if (idx >= 0) return prev.map((x, i) => (i === idx ? { ...x, qty: x.qty + 1 } : x))
      return [...prev, { product_id: pid, qty: 1 }]
    })
  }

  const done = (msg: string) => {
    void qc.invalidateQueries({ queryKey: qk.packages })
    toast.success(msg)
    onClose()
  }

  const save = async () => {
    if (!name.trim()) return setError('Nama paket wajib diisi.')
    if (mins < 1) return setError('Durasi minimal 1 menit.')
    if (limited && days.length === 0) return setError('Pilih minimal satu hari berlaku.')
    if (limited && from === until && from !== 0) return setError('Jam mulai dan selesai paket tidak boleh sama.')
    setSaving(true)
    setError(null)
    const body = {
      name: name.trim(),
      console_type: console_,
      duration_minutes: mins,
      price,
      is_active: active,
      items: comboItems.filter((it) => it.qty > 0),
      available_days: limited ? [...days].sort((a, b) => a - b) : [],
      available_start: limited ? from : 0,
      available_end: limited ? until : 0,
    }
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
        <div className="space-y-2.5 rounded-2xl border border-line bg-surface-alt/60 p-3.5">
          <div className="flex items-center justify-between gap-2">
            <div>
              <p className="text-[13.5px] font-bold">Item F&B Kombo (opsional)</p>
              <p className="text-[12px] text-sub">Otomatis masuk pesanan Rp0 & potong stok saat sesi paket dimulai.</p>
            </div>
            {comboItems.length > 0 ? <Pill tone="purple">Kombo</Pill> : null}
          </div>
          {products.length > 0 ? (
            <div className="flex gap-2">
              <SelectBox value={pickProd || products[0]?.id || ''} onChange={(e) => setPickProd(e.target.value)} className="flex-1">
                {products.map((p) => (
                  <option key={p.id} value={p.id}>
                    {p.name} · {Fmt.rupiah(p.price)}
                  </option>
                ))}
              </SelectBox>
              <Button type="button" variant="outline" onClick={addComboItem}>
                <Plus /> Tambah
              </Button>
            </div>
          ) : (
            <p className="text-[12px] text-muted">Tambahkan produk aktif di menu Produk F&B terlebih dahulu untuk membuat Paket Kombo.</p>
          )}
          {comboItems.length > 0 ? (
            <div className="space-y-1.5 pt-1">
              {comboItems.map((it) => {
                const prod = products.find((p) => p.id === it.product_id) ?? pkg?.items?.find((p) => p.product_id === it.product_id)
                const label = prod && 'name' in prod ? prod.name : prod?.product_name ?? 'Produk'
                return (
                  <div key={it.product_id} className="flex items-center gap-2 rounded-xl border border-line bg-white px-3 py-2 text-[13px]">
                    <span className="min-w-0 flex-1 truncate font-semibold">{label}</span>
                    <button
                      type="button"
                      onClick={() =>
                        setComboItems((prev) =>
                          prev.map((x) => (x.product_id === it.product_id ? { ...x, qty: x.qty - 1 } : x)).filter((x) => x.qty > 0),
                        )
                      }
                      className="grid size-6 place-items-center rounded-full border border-line text-sub hover:border-primary"
                    >
                      <Minus className="size-3.5" />
                    </button>
                    <span className="tabular w-6 text-center font-bold">{it.qty}</span>
                    <button
                      type="button"
                      onClick={() =>
                        setComboItems((prev) => prev.map((x) => (x.product_id === it.product_id ? { ...x, qty: x.qty + 1 } : x)))
                      }
                      className="grid size-6 place-items-center rounded-full border border-line text-sub hover:border-primary"
                    >
                      <Plus className="size-3.5" />
                    </button>
                    <button
                      type="button"
                      onClick={() => setComboItems((prev) => prev.filter((x) => x.product_id !== it.product_id))}
                      className="p-1 text-muted hover:text-danger"
                    >
                      <Trash2 className="size-4" />
                    </button>
                  </div>
                )
              })}
            </div>
          ) : null}
        </div>
        <div className="rounded-2xl border border-line px-3.5 py-1.5">
          <SwitchRow checked={limited} onChange={setLimited} title="Hanya pada hari & jam tertentu" subtitle="Mis. paket pagi Senin–Jumat 08.30–11.30. Mati = berlaku kapan saja." />
          {limited ? (
            <div className="space-y-3 pt-1 pb-2.5">
              <div className="flex flex-wrap gap-1.5">
                {DAY_NAMES.map((d, i) => {
                  const on = days.includes(i + 1)
                  return (
                    <button
                      key={d}
                      type="button"
                      aria-pressed={on}
                      onClick={() => setDays((cur) => (on ? cur.filter((x) => x !== i + 1) : [...cur, i + 1]))}
                      className={cn('h-9 w-12 rounded-lg border text-[13px] font-bold transition-all', on ? 'border-primary bg-peach text-primary-dark' : 'border-line-strong bg-white text-sub hover:border-primary')}
                    >
                      {d}
                    </button>
                  )
                })}
              </div>
              <div className="grid grid-cols-2 gap-3">
                <Field label="Mulai main dari jam">
                  <TimeInput value={from} onChange={setFrom} />
                </Field>
                <Field label="Sampai jam" hint={from === 0 && until === 0 ? 'Sepanjang hari' : until < from ? 'Melewati tengah malam' : undefined}>
                  <TimeInput value={until} onChange={setUntil} />
                </Field>
              </div>
              {days.length > 0 ? (
                <p className="rounded-xl bg-peach px-3.5 py-2.5 text-[12.5px] leading-relaxed font-semibold text-primary-dark">
                  {packageWindowLabel({ available_days: days, available_start: from, available_end: until })}. Yang dibatasi jam <b>mulai</b>; waktu mainnya tetap penuh walau melewati jam ini.
                </p>
              ) : null}
            </div>
          ) : null}
        </div>
        <SwitchRow checked={active} onChange={setActive} title="Aktif · tampil di TV dan dialog mulai sesi" />
        {error ? <p className="text-[13px] font-semibold text-danger">{error}</p> : null}
        <button type="submit" className="hidden" />
      </form>
    </Dialog>
  )
}
