import { useQueryClient } from '@tanstack/react-query'
import { Monitor, Trash2, Tv } from 'lucide-react'
import { useState } from 'react'
import { api, errorMessage } from '@/api/client'
import { qk, useRatePlans } from '@/api/hooks'
import { Button } from '@/components/ui/button'
import { confirm } from '@/components/ui/confirm-store'
import { Dialog } from '@/components/ui/dialog'
import { Field, Input } from '@/components/ui/input'
import { toast } from '@/components/ui/toast'
import { Fmt } from '@/lib/format'
import { CLASSES, deviceNoun, KIND_LABEL, stationKind } from '@/lib/stationKind'
import { useRealtime } from '@/store/realtime'
import type { IotProvider, Station, StationKind } from '@/types/api'
import { toInt } from './catalog'
import { ChoiceChips, FieldGroup, SelectBox, SwitchRow } from './parts'

const IOT_PROVIDERS: { value: IotProvider; label: string }[] = [
  { value: 'tasmota', label: 'Tasmota' },
  { value: 'esphome', label: 'ESPHome' },
  { value: 'webhook', label: 'Webhook' },
  { value: 'tuya_bridge', label: 'Tuya Bridge' },
  { value: 'hdmi_cec', label: 'Lewat TV / STB' },
]

interface Props {
  open: boolean
  onClose: () => void
  /** null = stasiun baru. */
  station: Station | null
  /** Jenis bawaan untuk stasiun baru. */
  defaultKind?: StationKind
}

export function StationDialog(props: Props) {
  return props.open ? <StationBody {...props} /> : null
}

function StationBody({ onClose, station, defaultKind = 'console' }: Props) {
  const qc = useQueryClient()
  const plans = useRatePlans().data ?? []
  const count = useRealtime((s) => Object.keys(s.stations).length)
  const [code, setCode] = useState(station?.code ?? '')
  const [name, setName] = useState(station?.name ?? '')
  const [note, setNote] = useState(station?.note ?? '')
  const [order, setOrder] = useState(String(station?.sort_order ?? count + 1))
  const [kind, setKind] = useState<StationKind>(station ? stationKind(station) : defaultKind)
  const [console_, setConsole] = useState(station?.console_type ?? CLASSES[defaultKind][kind === 'pc' ? 0 : 1])
  // Jenis tidak bisa diganti selama perangkatnya masih terpasang (server menolak).
  const kindLocked = !!station?.device
  const [plan, setPlan] = useState<string>(station?.rate_plan_id ?? '')
  const [active, setActive] = useState(station?.is_active ?? true)
  const [iotEnabled, setIotEnabled] = useState(station?.iot_enabled ?? false)
  const [iotProvider, setIotProvider] = useState<IotProvider>(station?.iot_provider || 'tasmota')
  const [iotEndpoint, setIotEndpoint] = useState(station?.iot_endpoint ?? '')
  const [iotDeviceId, setIotDeviceId] = useState(station?.iot_device_id ?? '')
  const [iotToken, setIotToken] = useState('')
  const [iotAutoOn, setIotAutoOn] = useState(station?.iot_auto_on ?? true)
  const [iotAutoOff, setIotAutoOff] = useState(station?.iot_auto_off ?? true)
  const [iotDelay, setIotDelay] = useState(String(station?.iot_off_delay_sec ?? 15))
  const [saving, setSaving] = useState(false)
  const [error, setError] = useState<string | null>(null)

  const editing = !!station
  const busy = !!station?.session
  // Tarif yang cocok dengan konsol tampil duluan.
  const sortedPlans = [...plans].sort((a, b) => Number(b.console_type === console_) - Number(a.console_type === console_))
  const planId = plan || sortedPlans[0]?.id || ''

  const done = (msg: string) => {
    void useRealtime.getState().refresh()
    void qc.invalidateQueries({ queryKey: qk.ratePlans })
    toast.success(msg)
    onClose()
  }

  const save = async () => {
    if (!code.trim() || !name.trim()) return setError('Kode dan nama wajib diisi.')
    if (!planId) return setError('Buat tarif per jam terlebih dahulu.')
    if (iotEnabled && iotProvider !== 'hdmi_cec' && !iotEndpoint.trim()) {
      return setError('URL endpoint IoT wajib diisi untuk provider ini.')
    }
    if (iotEnabled && iotProvider === 'esphome' && !iotDeviceId.trim()) {
      return setError('Device ID wajib diisi untuk ESPHome.')
    }
    setSaving(true)
    setError(null)
    const body = {
      code: code.trim(),
      name: name.trim(),
      kind,
      console_type: console_,
      rate_plan_id: planId,
      sort_order: toInt(order) ?? 0,
      is_active: active,
      note: note.trim(),
      iot_enabled: iotEnabled,
      iot_provider: iotEnabled ? iotProvider : '',
      iot_endpoint: iotEnabled && iotProvider !== 'hdmi_cec' ? iotEndpoint.trim() : '',
      iot_device_id: iotEnabled ? iotDeviceId.trim() : '',
      ...(iotToken.trim() ? { iot_token: iotToken.trim() } : {}),
      iot_auto_on: iotAutoOn,
      iot_auto_off: iotAutoOff,
      iot_off_delay_sec: Math.min(600, Math.max(0, toInt(iotDelay) ?? 15)),
    }
    try {
      if (station) await api.put<Station>(`/stations/${station.id}`, body)
      else await api.post<Station>('/stations', body)
      done(editing ? 'Stasiun diperbarui' : 'Stasiun ditambahkan')
    } catch (e) {
      toast.error('Gagal menyimpan', errorMessage(e))
    } finally {
      setSaving(false)
    }
  }

  const remove = async () => {
    if (!station) return
    const ok = await confirm({ title: `Hapus ${station.name}?`, message: `Riwayat transaksinya tetap tersimpan. ${deviceNoun(kind)} yang terpasang akan dilepas.`, confirmLabel: 'Hapus', danger: true })
    if (!ok) return
    setSaving(true)
    try {
      await api.del(`/stations/${station.id}`)
      done('Stasiun dihapus')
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
      title={editing ? `Ubah ${station.name}` : 'Stasiun baru'}
      subtitle={editing ? `${station.code} · ${KIND_LABEL[kind]} · ${station.console_type}` : 'Satu stasiun = satu TV + konsol, atau satu PC warnet.'}
      icon={kind === 'pc' ? <Monitor /> : <Tv />}
      closable={!saving}
      actions={
        <>
          {editing ? (
            <Button variant="danger-soft" onClick={remove} disabled={busy || saving}>
              <Trash2 /> {busy ? 'Sedang dipakai' : 'Hapus'}
            </Button>
          ) : (
            <Button variant="outline" onClick={onClose} disabled={saving}>Batal</Button>
          )}
          <Button onClick={save} loading={saving}>Simpan</Button>
        </>
      }
    >
      <form className="space-y-4 pb-2" onSubmit={(e) => (e.preventDefault(), void save())}>
        <div className="grid grid-cols-[130px_1fr] gap-3">
          <Field label="Kode">
            <Input value={code} onChange={(e) => setCode(e.target.value.toUpperCase())} placeholder={kind === 'pc' ? 'PC09' : 'TV09'} autoFocus={!editing} maxLength={12} />
          </Field>
          <Field label="Nama">
            <Input value={name} onChange={(e) => setName(e.target.value)} placeholder={kind === 'pc' ? 'PC 09' : 'TV 09'} />
          </Field>
        </div>
        <FieldGroup label="Jenis stasiun">
          <ChoiceChips
            value={kind}
            onChange={(k) => {
              if (kindLocked) return toast.error('Tidak bisa diganti', `Lepas dulu ${deviceNoun(kind)} yang terpasang di Perangkat.`)
              setKind(k)
              setConsole(CLASSES[k][0])
            }}
            options={[
              { value: 'console' as StationKind, label: 'PlayStation / konsol' },
              { value: 'pc' as StationKind, label: 'PC warnet' },
            ]}
          />
        </FieldGroup>
        <FieldGroup label={kind === 'pc' ? 'Kelas PC' : 'Jenis konsol'}>
          <ChoiceChips
            value={console_}
            onChange={setConsole}
            options={[...new Set([...CLASSES[kind], console_])].map((c) => ({ value: c, label: c }))}
          />
          <Input className="mt-2" value={console_} onChange={(e) => setConsole(e.target.value)} placeholder="atau ketik kelas sendiri" maxLength={40} />
        </FieldGroup>
        <Field label="Tarif per jam" hint={plans.length === 0 ? 'Belum ada tarif — tambahkan di tab Tarif per jam.' : undefined}>
          <SelectBox value={planId} onChange={(e) => setPlan(e.target.value)}>
            {sortedPlans.map((p) => (
              <option key={p.id} value={p.id}>
                {p.name} · {Fmt.rupiah(p.price_per_hour)}/jam{p.console_type !== console_ ? ` (${p.console_type})` : ''}{p.is_active ? '' : ' · nonaktif'}
              </option>
            ))}
          </SelectBox>
        </Field>
        <div className="grid grid-cols-[130px_1fr] gap-3">
          <Field label="Urutan">
            <Input value={order} onChange={(e) => setOrder(e.target.value.replace(/\D/g, ''))} inputMode="numeric" />
          </Field>
          <Field label="Catatan">
            <Input value={note} onChange={(e) => setNote(e.target.value)} placeholder="mis. stik kiri agak drift" />
          </Field>
        </div>
        <SwitchRow checked={active} onChange={setActive} title="Aktif" subtitle="Matikan saat stasiun sedang diperbaiki (status Perawatan)." />

        <div className="space-y-3 rounded-2xl border border-line bg-surface-alt/60 p-3.5">
          <SwitchRow
            checked={iotEnabled}
            onChange={setIotEnabled}
            title="Kontrol Daya / IoT (Smart Plug & TV)"
            subtitle="Nyalakan dan matikan daya konsol/TV otomatis mengikuti sesi."
          />
          {iotEnabled ? (
            <div className="space-y-3 pt-1">
              <FieldGroup label="Provider IoT">
                <ChoiceChips value={iotProvider} onChange={setIotProvider} options={IOT_PROVIDERS} />
              </FieldGroup>
              {iotProvider !== 'hdmi_cec' ? (
                <Field label="URL Endpoint Smart Plug / Bridge" hint="Gunakan http:// atau https:// (contoh: http://192.168.1.50)">
                  <Input value={iotEndpoint} onChange={(e) => setIotEndpoint(e.target.value)} placeholder="http://192.168.1.50" />
                </Field>
              ) : (
                <p className="rounded-xl bg-info-light px-3 py-2 text-[12.5px] font-semibold text-info">
                  Memakai perintah Nyalakan / Matikan TV di Perangkat → Input & kontrol TV (alat IR, HTTP, atau HDMI-CEC). Atur dan coba dulu di sana.
                </p>
              )}
              {iotProvider !== 'hdmi_cec' ? (
                <div className="grid grid-cols-2 gap-3">
                  <Field label={iotProvider === 'esphome' ? 'Device ID (wajib)' : 'Device ID (opsional)'}>
                    <Input value={iotDeviceId} onChange={(e) => setIotDeviceId(e.target.value)} placeholder="relay_tv01" />
                  </Field>
                  <Field label="Token / user:pass" hint={station?.iot_token_set ? 'Tersimpan · kosongkan bila tidak diubah' : 'Opsional'}>
                    <Input type="password" value={iotToken} onChange={(e) => setIotToken(e.target.value)} placeholder={station?.iot_token_set ? '••••••••' : 'Bearer / user:pass'} />
                  </Field>
                </div>
              ) : null}
              <div className="grid grid-cols-2 gap-3">
                <SwitchRow checked={iotAutoOn} onChange={setIotAutoOn} title="Auto nyala" subtitle="Saat sesi dimulai" />
                <SwitchRow checked={iotAutoOff} onChange={setIotAutoOff} title="Auto mati" subtitle="Saat sesi selesai" />
              </div>
              {iotAutoOff ? (
                <Field label="Jeda matikan otomatis (detik)" hint="Dibatalkan otomatis bila sesi baru dimulai sebelum jeda habis">
                  <Input value={iotDelay} onChange={(e) => setIotDelay(e.target.value.replace(/\D/g, '').slice(0, 3))} inputMode="numeric" placeholder="15" />
                </Field>
              ) : null}
            </div>
          ) : null}
        </div>
        {error ? <p className="text-[13px] font-semibold text-danger">{error}</p> : null}
        <button type="submit" className="hidden" />
      </form>
    </Dialog>
  )
}
