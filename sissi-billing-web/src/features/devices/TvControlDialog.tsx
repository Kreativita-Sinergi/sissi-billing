import { Cable, CheckCircle2, Circle, Info, Loader2, Play, Plus, Radio, Search, Trash2 } from 'lucide-react'
import { useState } from 'react'
import { api, errorMessage, list } from '@/api/client'
import { useDevices } from '@/api/hooks'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { Dialog } from '@/components/ui/dialog'
import { Field, Input } from '@/components/ui/input'
import { toast } from '@/components/ui/toast'
import { SelectBox, SwitchRow } from '@/features/catalog/parts'
import { cn } from '@/lib/utils'
import type { Device, TvCommandName, TvControl, TvControlResult, TvStep } from '@/types/api'
import { useDeviceRun } from './deviceUtils'
import { controlPayload, controlProblem, emptyControl, supportsTvControl, TV_COMMANDS, TV_MODES, usesAppInputs } from './tvControl'

interface Props {
  device: Device | null
  onOpenChange: (o: boolean) => void
}

const STEP_DELAY = 800

/**
 * Cara TV berpindah antara PlayStation dan billing. Aplikasi yang terpasang di
 * Android TV membuka input HDMI sendiri; di STB / TV box perpindahannya lewat
 * alat IR, perintah HTTP, atau HDMI-CEC yang dijalankan aplikasi di STB.
 */
export function TvControlDialog(props: Props) {
  return props.device ? <Body device={props.device} onOpenChange={props.onOpenChange} /> : null
}

function Body({ device: initial, onOpenChange }: { device: Device; onOpenChange: (o: boolean) => void }) {
  // Ikuti perubahan realtime (mis. TV baru melaporkan daftar inputnya).
  const device = useDevices().data?.find((d) => d.id === initial.id) ?? initial
  const run = useDeviceRun()
  const [input, setInput] = useState(initial.hdmi_input_id)
  const [control, setControl] = useState<TvControl>({ ...emptyControl, ...initial.tv_control })
  const [token, setToken] = useState<string | null>(null)
  const [saving, setSaving] = useState(false)
  const [busy, setBusy] = useState<string | null>(null)
  const [found, setFound] = useState<{ host: string; name: string }[] | null>(null)

  // Server lama belum mengenal kontrol TV eksternal.
  const supported = initial.tv_control != null
  const external = !usesAppInputs(control.mode) && control.mode !== 'manual'
  const outdated = external && !supportsTvControl(device.app_version)
  const problem = controlProblem(control)
  const ready = device.online && !outdated && !busy

  const patch = (p: Partial<TvControl>) => setControl((c) => ({ ...c, ...p }))
  const steps = (cmd: TvCommandName) => control.commands?.[cmd] ?? []
  const setSteps = (cmd: TvCommandName, fn: (s: TvStep[]) => TvStep[]) =>
    setControl((c) => ({ ...c, commands: { ...c.commands, [cmd]: fn(c.commands?.[cmd] ?? []) } }))

  const save = async () => {
    setSaving(true)
    const ok = await run(
      () => api.put(`/devices/${device.id}`, { name: device.name, hdmi_input_id: input, ...(supported ? { tv_control: controlPayload(control, token) } : {}) }),
      `Pengaturan ${device.name} disimpan`,
    )
    setSaving(false)
    if (ok) onOpenChange(false)
  }

  /** Jalankan lewat aplikasi di STB dan tunggu hasilnya. */
  const ask = async (key: string, action: 'run' | 'learn' | 'discover', command?: TvCommandName) => {
    setBusy(key)
    try {
      return await api.post<TvControlResult>(`/devices/${device.id}/tv-control`, {
        action,
        ...(command ? { command } : {}),
        ...(action === 'discover' ? {} : { control: controlPayload(control, token) }),
      })
    } catch (e) {
      toast.error('Gagal', errorMessage(e))
      return null
    } finally {
      setBusy(null)
    }
  }

  const test = async (cmd: TvCommandName, label: string) => {
    if (await ask(`run:${cmd}`, 'run', cmd)) toast.success(`${label}: terkirim`, 'Lihat TV-nya, apakah sudah menurut?')
  }

  const learn = async (cmd: TvCommandName, append: boolean) => {
    const res = await ask(`learn:${cmd}`, 'learn', cmd)
    if (!res?.code) return
    const step: TvStep = { code: res.code, delay_ms: STEP_DELAY }
    setSteps(cmd, (s) => (append ? [...s, step] : [step]))
    toast.success('Tombol terekam', 'Tekan Coba untuk memastikan.')
  }

  const discover = async () => {
    const res = await ask('discover', 'discover')
    if (!res) return
    const devices = list(res.devices)
    setFound(devices)
    if (devices.length === 1) patch({ host: devices[0].host })
  }

  const testInput = async (id: string) => {
    setBusy(`input:${id}`)
    await run(() => api.post(`/devices/${device.id}/test-input`, { input_id: id }), `${device.name} sedang pindah ke input itu`)
    setBusy(null)
  }

  return (
    <Dialog
      open
      onOpenChange={onOpenChange}
      title={`Input & kontrol TV · ${device.name}`}
      subtitle="Supaya TV pindah ke PlayStation saat sesi mulai dan kembali ke billing saat waktu habis."
      icon={<Cable />}
      width={640}
      actions={
        <>
          <Button variant="outline" onClick={() => onOpenChange(false)}>
            Batal
          </Button>
          <Button loading={saving} disabled={problem != null || busy != null} onClick={save}>
            Simpan
          </Button>
        </>
      }
    >
      <div className="space-y-4 pb-2">
        {supported ? (
          <div role="radiogroup" aria-label="Cara memindahkan TV" className="grid gap-2 sm:grid-cols-2">
            {TV_MODES.map((m) => (
              <Choice key={m.value || 'android'} selected={control.mode === m.value} onSelect={() => patch({ mode: m.value })} title={m.title} subtitle={m.text} />
            ))}
          </div>
        ) : null}

        {outdated ? (
          <Note tone="warning">
            Cara ini butuh aplikasi TV versi 1.2.0 ke atas (terpasang: {device.app_version || 'tidak diketahui'}). Perbarui dulu lewat billing.sissi.id/tv.
          </Note>
        ) : external && !device.online ? (
          <Note tone="warning">STB sedang offline. Nyalakan dulu supaya perintah bisa direkam dan dicoba.</Note>
        ) : null}

        {usesAppInputs(control.mode) ? (
          <AppInputs device={device} selected={input} onSelect={setInput} busy={busy} onTest={testInput} supported={supported} />
        ) : null}

        {control.mode === 'manual' ? <Note>Waktu dan layar Waktu Habis tetap jalan di Sissi. Saat waktu habis, kasir yang memindahkan TV ke input STB.</Note> : null}

        {control.mode === 'broadlink' ? (
          <div>
            <Field label="Alamat IP alat IR">
              <div className="flex gap-2">
                <Input value={control.host ?? ''} onChange={(e) => patch({ host: e.target.value })} placeholder="192.168.1.60" inputMode="decimal" />
                <Button type="button" variant="outline" disabled={!ready} onClick={discover}>
                  {busy === 'discover' ? <Loader2 className="animate-spin" /> : <Search />} Cari alat
                </Button>
              </div>
            </Field>
            {found ? (
              <div className="mt-2 flex flex-wrap items-center gap-2 text-[12.5px] text-sub">
                {found.length
                  ? found.map((f) => (
                      <Button key={f.host} type="button" size="sm" variant="outline" onClick={() => patch({ host: f.host })}>
                        {f.name} · {f.host}
                      </Button>
                    ))
                  : 'Tidak ditemukan. Pastikan alat menyala dan satu WiFi dengan STB, atau ketik alamatnya.'}
              </div>
            ) : null}
            <p className="mt-2 text-[12.5px] text-muted">
              Sambungkan alat ke WiFi lewat aplikasi Broadlink dan matikan <b>Kunci perangkat</b>. Tetapkan IP-nya di router supaya tidak berubah.
            </p>
          </div>
        ) : null}

        {control.mode === 'http' ? (
          <>
            <Note>
              Perintah dikirim oleh STB, jadi alamat WiFi rental (192.168.x.x) bisa dipakai. Contoh:
              <code className="mt-1 block break-all text-[11.5px]">GET http://192.168.1.60/cm?cmnd=IRSend {'{"Protocol":"NEC","Bits":32,"Data":"0x20DF10EF"}'}</code>
              <code className="block break-all text-[11.5px]">POST http://192.168.1.61/button/tv_hdmi_1/press</code>
            </Note>
            <Field label="Token (opsional)" hint={control.token_set && token == null ? 'Tersimpan. Kosongkan bila tidak diubah.' : 'Dikirim sebagai header Authorization, mis. untuk Home Assistant.'}>
              <Input type="password" autoComplete="off" value={token ?? ''} onChange={(e) => setToken(e.target.value || null)} placeholder={control.token_set ? '••••••••' : ''} />
            </Field>
          </>
        ) : null}

        {control.mode === 'cec' ? (
          <>
            <Note tone="warning">Kebanyakan STB menutup akses HDMI-CEC untuk aplikasi. Tekan Coba di bawah: bila gagal, pakai alat IR. Nyalakan juga CEC di STB dan di TV.</Note>
            <div className="grid grid-cols-2 gap-3">
              <PortField label="PlayStation di HDMI" value={control.ps_port} onChange={(v) => patch({ ps_port: v })} />
              <PortField label="STB di HDMI" value={control.stb_port} onChange={(v) => patch({ stb_port: v })} />
            </div>
          </>
        ) : null}

        {external ? (
          <div className="space-y-2">
            {TV_COMMANDS.map((c) => {
              const s = steps(c.key)
              const configured = control.mode === 'cec' ? !!control.ps_port && !!control.stb_port && control.ps_port !== control.stb_port : s.some((x) => x.code || x.url?.trim())
              const learning = busy === `learn:${c.key}`
              const canLearn = ready && !!control.host?.trim()
              return (
                <div key={c.key} className="rounded-2xl border border-line p-3.5" role="group" aria-label={c.label}>
                  <div className="flex flex-wrap items-center gap-2">
                    <div className="min-w-[150px] flex-1">
                      <p className="text-[14px] font-extrabold">{c.label}</p>
                      <p className="text-[12px] text-muted">{learning ? 'Arahkan remote TV ke alat IR, lalu tekan tombolnya…' : c.hint}</p>
                    </div>
                    {control.mode === 'broadlink' ? (
                      <>
                        {s.length ? <Pill tone="success">{s.length} tombol</Pill> : null}
                        <Button type="button" size="sm" variant="outline" disabled={!canLearn} onClick={() => void learn(c.key, false)}>
                          {learning ? <Loader2 className="animate-spin" /> : <Radio />} {s.length ? 'Rekam ulang' : 'Rekam'}
                        </Button>
                      </>
                    ) : null}
                    <Button type="button" size="sm" variant="outline" disabled={!ready || !configured} onClick={() => void test(c.key, c.label)}>
                      {busy === `run:${c.key}` ? <Loader2 className="animate-spin" /> : <Play />} Coba
                    </Button>
                  </div>
                  {control.mode !== 'cec' ? (
                    <Steps
                      mode={control.mode}
                      steps={s}
                      onChange={(fn) => setSteps(c.key, fn)}
                      onAdd={control.mode === 'http' ? () => setSteps(c.key, (x) => [...x, { method: 'GET', url: '', delay_ms: STEP_DELAY }]) : s.length ? () => void learn(c.key, true) : null}
                      addDisabled={s.length >= 10 || (control.mode === 'broadlink' && !canLearn)}
                    />
                  ) : null}
                </div>
              )
            })}
            <p className="text-[12.5px] text-muted">
              {control.mode === 'cec'
                ? null
                : 'Remote punya tombol langsung HDMI 1 / HDMI 2? Pakai itu. Kalau harus lewat menu Source, tambahkan tombolnya satu per satu sesuai urutan. '}
              Nyala/mati otomatis diatur di <b>Stasiun & Tarif</b> → stasiun → <b>Kontrol Daya</b>, pilih <b>Lewat TV / STB</b>.
            </p>
            {control.mode !== 'cec' ? (
              <SwitchRow checked={!!control.power_toggle} onChange={(v) => patch({ power_toggle: v })} title="Tombol daya remote hanya satu" subtitle="Nyala dan mati memakai tombol yang sama. Rekam tombol itu untuk keduanya." />
            ) : null}
            <Field label="Waktu TV menyala sampai siap (detik)" hint="Setelah TV dinyalakan, Sissi menunggu selama ini sebelum memilih input.">
              <Input inputMode="numeric" className="max-w-[120px]" value={String(control.wake_delay_sec || '')} placeholder="8" onChange={(e) => patch({ wake_delay_sec: Math.min(60, Number(e.target.value.replace(/\D/g, ''))) })} />
            </Field>
            <Note>Selama TV di input PlayStation, peringatan sisa waktu dari STB tidak terlihat di atas game. Di PS, matikan Tautan Perangkat HDMI supaya PS tidak merebut layar setelah waktu habis.</Note>
          </div>
        ) : null}

        {problem ? <p className="text-[13px] font-semibold text-danger">{problem}</p> : null}
      </div>
    </Dialog>
  )
}

function Choice({ selected, onSelect, title, subtitle, trailing, pill }: { selected: boolean; onSelect: () => void; title: string; subtitle?: string; trailing?: React.ReactNode; pill?: React.ReactNode }) {
  return (
    <div
      role="radio"
      aria-checked={selected}
      tabIndex={0}
      onClick={onSelect}
      onKeyDown={(e) => e.target === e.currentTarget && (e.key === 'Enter' || e.key === ' ') && (e.preventDefault(), onSelect())}
      className={cn(
        'flex cursor-pointer items-center gap-3 rounded-2xl border px-3.5 py-3 transition-all',
        selected ? 'border-primary bg-peach ring-1 ring-primary' : 'border-line bg-white hover:border-line-strong hover:bg-surface-alt/50',
      )}
    >
      {selected ? <CheckCircle2 className="size-5 shrink-0 text-primary" /> : <Circle className="size-5 shrink-0 text-muted" />}
      <div className="min-w-0 flex-1">
        <div className="flex items-center gap-2">
          <span className="text-[14px] font-extrabold">{title}</span>
          {pill}
        </div>
        {subtitle ? <p className="text-[12px] leading-snug text-muted">{subtitle}</p> : null}
      </div>
      {trailing}
    </div>
  )
}

/** Input HDMI yang dilaporkan Android TV. */
function AppInputs({ device, selected, onSelect, busy, onTest, supported }: { device: Device; selected: string; onSelect: (id: string) => void; busy: string | null; onTest: (id: string) => void; supported: boolean }) {
  const inputs = list(device.hdmi_inputs)
  const rows = [{ id: '', label: 'Otomatis', text: inputs.length ? `Input HDMI pertama (${inputs[0].label})` : 'Input HDMI pertama di TV' }, ...inputs.map((i) => ({ id: i.id, label: i.label, text: undefined }))]
  return (
    <div role="radiogroup" aria-label="Port HDMI PlayStation" className="space-y-2">
      <p className="text-[13px] font-bold">Port tempat PlayStation dicolok</p>
      {rows.map((r) => (
        <Choice
          key={r.id || 'auto'}
          selected={selected === r.id}
          onSelect={() => onSelect(r.id)}
          title={r.label}
          subtitle={r.text}
          pill={device.hdmi_input_id === r.id ? <Pill tone="success">Dipakai</Pill> : null}
          trailing={
            <span onClick={(e) => e.stopPropagation()}>
              <Button size="sm" variant="outline" disabled={!device.online || busy != null} onClick={() => onTest(r.id)}>
                {busy === `input:${r.id}` ? <Loader2 className="animate-spin" /> : <Play />}
                Coba di TV
              </Button>
            </span>
          }
        />
      ))}
      {inputs.length === 0 ? (
        <Note>
          {!device.online
            ? 'TV sedang offline. Daftar input HDMI muncul begitu TV tersambung.'
            : supported
              ? 'Perangkat ini tidak punya input HDMI, biasanya karena Sissi terpasang di STB atau TV box. Pilih cara lain di atas.'
              : 'TV ini tidak melaporkan input HDMI. Biasanya karena perangkatnya bukan Android TV dengan port HDMI.'}
        </Note>
      ) : null}
    </div>
  )
}

function Steps({ mode, steps, onChange, onAdd, addDisabled }: { mode: string; steps: TvStep[]; onChange: (fn: (s: TvStep[]) => TvStep[]) => void; onAdd: (() => void) | null; addDisabled: boolean }) {
  const edit = (i: number, p: Partial<TvStep>) => onChange((s) => s.map((x, j) => (j === i ? { ...x, ...p } : x)))
  return (
    <>
      {steps.map((s, i) => {
        const many = steps.length > 1
        if (mode === 'broadlink' && !many) return null
        return (
          <div key={i} className="mt-2.5 flex flex-wrap items-center gap-2">
            {many ? <span className="w-5 text-[12.5px] font-extrabold text-sub">{i + 1}.</span> : null}
            {mode === 'http' ? (
              <>
                <SelectBox className="w-[100px]" aria-label="Metode" value={s.method ?? 'GET'} onChange={(e) => edit(i, { method: e.target.value })}>
                  {['GET', 'POST', 'PUT'].map((m) => (
                    <option key={m}>{m}</option>
                  ))}
                </SelectBox>
                <Input className="min-w-[180px] flex-1" aria-label="URL" value={s.url ?? ''} onChange={(e) => edit(i, { url: e.target.value })} placeholder="http://192.168.1.60/…" />
              </>
            ) : (
              <span className="flex-1 text-[12.5px] text-sub">Tombol ke-{i + 1}</span>
            )}
            {many && i < steps.length - 1 ? (
              <label className="flex items-center gap-1.5 text-[12px] text-sub">
                jeda
                <Input className="h-9 w-[76px]" inputMode="numeric" value={String(s.delay_ms ?? 0)} onChange={(e) => edit(i, { delay_ms: Math.min(10000, Number(e.target.value.replace(/\D/g, ''))) })} />
                ms
              </label>
            ) : null}
            <button type="button" aria-label="Hapus langkah" onClick={() => onChange((x) => x.filter((_, j) => j !== i))} className="rounded-lg p-2 text-danger hover:bg-danger-light">
              <Trash2 className="size-4" />
            </button>
            {mode === 'http' && (s.method ?? 'GET') !== 'GET' ? (
              <Input className="w-full" aria-label="Isi (body)" value={s.body ?? ''} onChange={(e) => edit(i, { body: e.target.value })} placeholder='Isi / JSON (opsional), mis. {"entity_id":"script.tv_ps"}' />
            ) : null}
          </div>
        )
      })}
      {onAdd ? (
        <button type="button" disabled={addDisabled} onClick={onAdd} className="mt-2 inline-flex items-center gap-1 text-[12.5px] font-extrabold text-primary-dark disabled:opacity-40">
          <Plus className="size-4" /> {mode === 'broadlink' ? 'Rekam tombol berikutnya' : steps.length ? 'Tambah langkah' : 'Isi perintah'}
        </button>
      ) : null}
    </>
  )
}

function PortField({ label, value, onChange }: { label: string; value?: number; onChange: (v: number) => void }) {
  return (
    <Field label={label}>
      <SelectBox value={value || ''} onChange={(e) => onChange(Number(e.target.value))}>
        <option value="">Pilih port</option>
        {[1, 2, 3, 4].map((n) => (
          <option key={n} value={n}>
            HDMI {n}
          </option>
        ))}
      </SelectBox>
    </Field>
  )
}

function Note({ children, tone }: { children: React.ReactNode; tone?: 'warning' }) {
  return (
    <div className={cn('flex items-start gap-2.5 rounded-xl p-3.5', tone === 'warning' ? 'bg-peach' : 'bg-surface-alt')}>
      <Info className={cn('mt-0.5 size-[18px] shrink-0', tone === 'warning' ? 'text-primary' : 'text-sub')} />
      <div className="min-w-0 text-[12.5px] leading-relaxed text-sub">{children}</div>
    </div>
  )
}
