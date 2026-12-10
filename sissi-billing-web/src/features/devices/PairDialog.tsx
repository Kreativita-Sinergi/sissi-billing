import { Link2 } from 'lucide-react'
import { useState } from 'react'
import { api } from '@/api/client'
import { Button } from '@/components/ui/button'
import { Dialog } from '@/components/ui/dialog'
import { Field, Input } from '@/components/ui/input'
import { Chip } from '@/components/ui/misc'
import { deviceNoun, stationKind } from '@/lib/stationKind'
import { sortStations, useRealtime } from '@/store/realtime'
import type { Device } from '@/types/api'
import { useDeviceRun } from './deviceUtils'

interface Props {
  open: boolean
  onOpenChange: (o: boolean) => void
  /** Kode dari kartu "Menunggu dipasangkan". */
  code?: string | null
  /** Ada = ubah nama / pindah stasiun TV yang sudah terpasang. */
  device?: Device | null
}

/** Pasangkan TV baru dengan kode 6 digit, atau ganti nama / stasiun TV yang ada. */
export function PairDialog(props: Props) {
  return props.open ? <PairBody {...props} /> : null
}

function PairBody({ onOpenChange, code, device }: Props) {
  const all = sortStations(useRealtime((s) => s.stations))
  const run = useDeviceRun()
  const editing = !!device
  // Perangkat yang sudah terpasang hanya bisa pindah ke stasiun sejenis; untuk
  // kode baru, server yang menolak bila jenisnya tidak cocok.
  const stations = device ? all.filter((s) => stationKind(s) === (device.kind === 'pc' ? 'pc' : 'console')) : all
  const noun = device ? (device.kind === 'pc' ? 'PC' : 'TV') : 'perangkat'
  const [pairCode, setPairCode] = useState(code ?? '')
  const [name, setName] = useState(device?.name ?? '')
  const [station, setStation] = useState<string | null>(device?.station_id ?? null)
  const [loading, setLoading] = useState(false)

  const canSubmit = !!station && (editing || pairCode.length === 6) && !loading

  const submit = async () => {
    if (!canSubmit || !station) return
    setLoading(true)
    const ok = editing
      ? await run(() => api.put(`/devices/${device.id}`, { name: name.trim(), station_id: station }), 'Perangkat diperbarui')
      : await run(() => api.post('/devices/pair', { pair_code: pairCode, station_id: station, name: name.trim() }), 'Perangkat berhasil dipasangkan 🎉')
    setLoading(false)
    if (ok) onOpenChange(false)
  }

  return (
    <Dialog
      open
      onOpenChange={onOpenChange}
      title={editing ? `Ubah ${device.name}` : 'Pasangkan TV / PC'}
      subtitle={editing ? undefined : 'Kode 6 digit tampil di layar TV atau layar kunci PC yang belum dipasangkan'}
      icon={<Link2 />}
      actions={
        <>
          <Button variant="outline" onClick={() => onOpenChange(false)}>
            Batal
          </Button>
          <Button loading={loading} disabled={!canSubmit} onClick={submit}>
            {editing ? 'Simpan' : 'Pasangkan'}
          </Button>
        </>
      }
    >
      <form className="space-y-4 pb-2" onSubmit={(e) => (e.preventDefault(), void submit())}>
        {!editing ? (
          <Field label="Kode pairing">
            <Input
              value={pairCode}
              autoFocus={!code}
              inputMode="numeric"
              maxLength={6}
              placeholder="000000"
              onChange={(e) => setPairCode(e.target.value.replace(/\D/g, '').slice(0, 6))}
              className="tabular h-16 text-center text-[32px] font-extrabold tracking-[0.45em] placeholder:text-line-strong"
            />
          </Field>
        ) : null}
        <div>
          <span className="mb-1.5 block text-[13px] font-bold text-ink">Untuk stasiun</span>
          <div className="flex flex-wrap gap-2">
            {stations.map((s) => (
              <Chip
                key={s.id}
                selected={station === s.id}
                onClick={() => {
                  setStation(s.id)
                  if (!name || stations.some((x) => x.name === name)) setName(s.name)
                }}
              >
                {s.device == null || s.device.id === device?.id ? s.name : `${s.name} · ganti ${deviceNoun(stationKind(s))}`}
              </Chip>
            ))}
            {stations.length === 0 ? <p className="text-[13px] text-sub">Belum ada stasiun. Tambahkan dulu di Stasiun & Tarif.</p> : null}
          </div>
        </div>
        <Field label={`Nama ${noun}`} hint={`Tampil di monitor dan di layar ${noun}`}>
          <Input value={name} onChange={(e) => setName(e.target.value)} />
        </Field>
        <button type="submit" className="hidden" />
      </form>
    </Dialog>
  )
}
