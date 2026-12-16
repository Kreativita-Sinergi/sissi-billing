import { CheckCircle2, Circle, Info, Loader2, Play, Cable } from 'lucide-react'
import { useState } from 'react'
import { api, list } from '@/api/client'
import { useDevices } from '@/api/hooks'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { Dialog } from '@/components/ui/dialog'
import { Tooltip } from '@/components/ui/misc'
import { cn } from '@/lib/utils'
import type { Device } from '@/types/api'
import { useDeviceRun } from './deviceUtils'

interface Props {
  device: Device | null
  onOpenChange: (o: boolean) => void
}

/**
 * Pilih port HDMI tempat PlayStation dicolok. Tombol "Mulai Main" di TV
 * membuka input ini; "Coba di TV" langsung memindahkan layar TV ke sana.
 */
export function HdmiInputDialog(props: Props) {
  return props.device ? <HdmiBody device={props.device} onOpenChange={props.onOpenChange} /> : null
}

function HdmiBody({ device: initial, onOpenChange }: { device: Device; onOpenChange: (o: boolean) => void }) {
  // Ikuti perubahan realtime (mis. TV baru melaporkan daftar inputnya).
  const device = useDevices().data?.find((d) => d.id === initial.id) ?? initial
  const inputs = list(device.hdmi_inputs)
  const run = useDeviceRun()
  const [selected, setSelected] = useState(initial.hdmi_input_id)
  const [saving, setSaving] = useState(false)
  const [testing, setTesting] = useState<string | null>(null)

  const save = async () => {
    setSaving(true)
    const ok = await run(() => api.put(`/devices/${device.id}`, { name: device.name, hdmi_input_id: selected }), `Input HDMI ${device.name} disimpan`)
    setSaving(false)
    if (ok) onOpenChange(false)
  }

  const test = async (id: string) => {
    setTesting(id)
    await run(() => api.post(`/devices/${device.id}/test-input`, { input_id: id }), `${device.name} sedang pindah ke input itu`)
    setTesting(null)
  }

  const option = (id: string, title: string, subtitle?: string) => {
    const isSel = selected === id
    const saved = device.hdmi_input_id === id
    return (
      <div
        key={id || 'auto'}
        role="radio"
        aria-checked={isSel}
        tabIndex={0}
        onClick={() => setSelected(id)}
        onKeyDown={(e) => (e.key === 'Enter' || e.key === ' ') && (e.preventDefault(), setSelected(id))}
        className={cn(
          'flex cursor-pointer items-center gap-3 rounded-2xl border px-3.5 py-3 transition-all',
          isSel ? 'border-primary bg-peach ring-1 ring-primary' : 'border-line bg-white hover:border-line-strong hover:bg-surface-alt/50',
        )}
      >
        {isSel ? <CheckCircle2 className="size-5 shrink-0 text-primary" /> : <Circle className="size-5 shrink-0 text-muted" />}
        <div className="min-w-0 flex-1">
          <div className="flex items-center gap-2">
            <span className="truncate text-[14px] font-extrabold">{title}</span>
            {saved ? <Pill tone="success">Dipakai</Pill> : null}
          </div>
          {subtitle ? <p className="truncate text-[12px] text-muted">{subtitle}</p> : null}
        </div>
        <Tooltip content={device.online ? 'Layar TV langsung pindah ke input ini' : 'TV sedang offline'}>
          <span onClick={(e) => e.stopPropagation()}>
            <Button size="sm" variant="outline" disabled={!device.online || testing != null} onClick={() => test(id)}>
              {testing === id ? <Loader2 className="animate-spin" /> : <Play />}
              Coba di TV
            </Button>
          </span>
        </Tooltip>
      </div>
    )
  }

  return (
    <Dialog
      open
      onOpenChange={onOpenChange}
      title={`Input HDMI · ${device.name}`}
      subtitle="Port tempat PlayStation dicolok. TV membuka input ini sendiri saat sesi mulai."
      icon={<Cable />}
      width={560}
      actions={
        <>
          <Button variant="outline" onClick={() => onOpenChange(false)}>
            Batal
          </Button>
          <Button loading={saving} disabled={selected === device.hdmi_input_id} onClick={save}>
            Simpan
          </Button>
        </>
      }
    >
      <div role="radiogroup" className="space-y-2 pb-2">
        {option('', 'Otomatis', inputs.length ? `Input HDMI pertama (${inputs[0].label})` : 'Input HDMI pertama di TV')}
        {inputs.map((i) => option(i.id, i.label))}
        {inputs.length === 0 ? (
          <div className="mt-1 flex items-start gap-2.5 rounded-xl bg-surface-alt p-3.5">
            <Info className="mt-0.5 size-[18px] shrink-0 text-sub" />
            <p className="text-[12.5px] leading-relaxed text-sub">
              {device.online
                ? 'TV ini tidak melaporkan input HDMI. Biasanya karena perangkatnya bukan Android TV dengan port HDMI (tablet atau TV box), atau aplikasinya masih versi lama — perbarui ke versi 1.0.3 ke atas.'
                : 'TV sedang offline. Daftar input HDMI muncul begitu TV tersambung.'}
            </p>
          </div>
        ) : null}
      </div>
    </Dialog>
  )
}
