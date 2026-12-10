import { useQueryClient } from '@tanstack/react-query'
import { Save, Store } from 'lucide-react'
import { useState } from 'react'
import { api, errorMessage } from '@/api/client'
import { qk } from '@/api/hooks'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { SectionCard } from '@/components/ui/card'
import { Field, Input, Textarea } from '@/components/ui/input'
import { toast } from '@/components/ui/toast'
import type { Settings } from '@/types/api'

/** Slider menit dengan angka di kanan (padanan Slider + label di Flutter). */
function MinuteSlider({ value, min, max, step = 1, onChange, disabled }: { value: number; min: number; max: number; step?: number; onChange: (v: number) => void; disabled?: boolean }) {
  const pct = ((value - min) * 100) / (max - min)
  return (
    <div className="flex items-center gap-4">
      <input
        type="range"
        min={min}
        max={max}
        step={step}
        value={value}
        disabled={disabled}
        onChange={(e) => onChange(Number(e.target.value))}
        style={{ background: `linear-gradient(to right, #F1702C ${pct}%, #EAE6E1 ${pct}%)` }}
        className="h-1.5 flex-1 cursor-pointer appearance-none rounded-full accent-primary disabled:cursor-default disabled:opacity-60 [&::-webkit-slider-thumb]:size-[18px] [&::-webkit-slider-thumb]:appearance-none [&::-webkit-slider-thumb]:rounded-full [&::-webkit-slider-thumb]:border-[3px] [&::-webkit-slider-thumb]:border-white [&::-webkit-slider-thumb]:bg-primary [&::-webkit-slider-thumb]:shadow-[0_1px_4px_rgb(41_46_49/0.35)]"
      />
      <span className="tabular w-[70px] shrink-0 text-[14px] font-extrabold">{value} mnt</span>
    </div>
  )
}

/** Profil & operasional rental. Hanya pemilik yang bisa menyimpan. */
export function SettingsForm({ setting, enabled }: { setting: Settings; enabled: boolean }) {
  const qc = useQueryClient()
  const [name, setName] = useState(setting.business_name)
  const [address, setAddress] = useState(setting.address)
  const [phone, setPhone] = useState(setting.phone)
  const [footer, setFooter] = useState(setting.receipt_footer)
  const [idle, setIdle] = useState(setting.idle_message)
  const [tax, setTax] = useState(setting.tax_percent === 0 ? '' : String(setting.tax_percent).replace('.', ','))
  const [warn, setWarn] = useState(setting.warn_before_minutes)
  const [hold, setHold] = useState(Math.min(60, Math.max(5, setting.booking_hold_minutes || 15)))
  const [grace, setGrace] = useState(setting.pc_offline_grace_minutes ?? 10)
  const [saving, setSaving] = useState(false)

  const taxValue = Number(tax.replace(',', '.')) || 0
  const body = {
    business_name: name.trim(),
    address: address.trim(),
    phone: phone.trim(),
    warn_before_minutes: warn,
    tax_percent: taxValue,
    receipt_footer: footer.trim(),
    idle_message: idle.trim(),
    booking_hold_minutes: hold,
    pc_offline_grace_minutes: grace,
  }
  const dirty =
    body.business_name !== setting.business_name ||
    body.address !== setting.address ||
    body.phone !== setting.phone ||
    warn !== setting.warn_before_minutes ||
    taxValue !== setting.tax_percent ||
    body.receipt_footer !== setting.receipt_footer ||
    body.idle_message !== setting.idle_message ||
    hold !== setting.booking_hold_minutes ||
    grace !== (setting.pc_offline_grace_minutes ?? 10)

  const save = async () => {
    if (!body.business_name) return toast.error('Gagal', 'Nama rental wajib diisi')
    setSaving(true)
    try {
      const s = await api.put<Settings>('/settings', body)
      qc.setQueryData(qk.settings, s)
      toast.success('Pengaturan disimpan', 'TV dan PC ikut diperbarui otomatis.')
    } catch (e) {
      toast.error('Gagal', errorMessage(e))
    } finally {
      setSaving(false)
    }
  }

  return (
    <SectionCard
      title="Profil & operasional rental"
      subtitle={enabled ? undefined : 'Hanya pemilik yang bisa mengubah'}
      icon={<Store />}
      action={enabled && dirty ? <Pill tone="warning" dot>Belum disimpan</Pill> : null}
    >
      <fieldset disabled={!enabled} className="space-y-4">
        <Field label="Nama rental" hint="Tampil di sidebar, struk, dan layar TV">
          <Input value={name} onChange={(e) => setName(e.target.value)} />
        </Field>
        <div className="grid grid-cols-3 gap-3">
          <Field label="Alamat" className="col-span-2">
            <Input value={address} onChange={(e) => setAddress(e.target.value)} />
          </Field>
          <Field label="Telepon">
            <Input value={phone} inputMode="tel" onChange={(e) => setPhone(e.target.value)} />
          </Field>
        </div>
        <Field label="Peringatan sebelum waktu habis" hint={warn === 0 ? 'Peringatan dimatikan' : `TV dan monitor memberi tahu ${warn} menit sebelum paket habis`}>
          <MinuteSlider value={warn} min={0} max={30} onChange={setWarn} disabled={!enabled} />
        </Field>
        <Field label="Masa tunggu booking" hint={`Booking dilepas otomatis bila pemesan belum datang ${hold} menit setelah jam mulai`}>
          <MinuteSlider value={hold} min={5} max={60} step={5} onChange={setHold} disabled={!enabled} />
        </Field>
        <Field
          label="PC warnet tetap terbuka saat offline"
          hint={
            grace === 0
              ? 'PC argo langsung terkunci begitu koneksi ke server putus'
              : `Bila koneksi ke server putus, PC argo tetap bisa dipakai ${grace} menit. Paket tetap terkunci tepat saat habis.`
          }
        >
          <MinuteSlider value={grace} min={0} max={60} step={5} onChange={setGrace} disabled={!enabled} />
        </Field>
        <Field label="Pesan layar tunggu" hint="Tampil di TV dan layar kunci PC saat stasiun kosong">
          <Textarea rows={2} value={idle} onChange={(e) => setIdle(e.target.value)} />
        </Field>
        <div className="grid grid-cols-[160px_1fr] gap-3">
          <Field label="Pajak (%)">
            <Input value={tax} inputMode="decimal" placeholder="0" onChange={(e) => setTax(e.target.value.replace(/[^0-9.,]/g, ''))} />
          </Field>
          <Field label="Catatan kaki struk">
            <Input value={footer} onChange={(e) => setFooter(e.target.value)} />
          </Field>
        </div>
        {enabled ? (
          <div className="flex justify-end pt-1">
            <Button loading={saving} disabled={!dirty} onClick={save}>
              <Save /> Simpan pengaturan
            </Button>
          </div>
        ) : null}
      </fieldset>
    </SectionCard>
  )
}
