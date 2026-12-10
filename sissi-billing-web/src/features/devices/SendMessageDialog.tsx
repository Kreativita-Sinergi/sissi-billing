import { MessageSquareText } from 'lucide-react'
import { useState } from 'react'
import { api } from '@/api/client'
import { Button } from '@/components/ui/button'
import { Dialog } from '@/components/ui/dialog'
import { Textarea } from '@/components/ui/input'
import { Chip } from '@/components/ui/misc'
import type { Device } from '@/types/api'
import { useDeviceRun } from './deviceUtils'

const QUICK = ['Pesanan sedang diantar 🍜', 'Waktu hampir habis, mau tambah?', 'Mohon jaga stik ya 🙏', 'Silakan ke kasir']

/** Kirim pesan yang muncul sebagai banner di layar TV. */
export function SendMessageDialog(props: { device: Device | null; onOpenChange: (o: boolean) => void }) {
  return props.device ? <MessageBody device={props.device} onOpenChange={props.onOpenChange} /> : null
}

function MessageBody({ device, onOpenChange }: { device: Device; onOpenChange: (o: boolean) => void }) {
  const run = useDeviceRun()
  const [text, setText] = useState('')
  const [loading, setLoading] = useState(false)

  const send = async () => {
    const t = text.trim()
    if (!t) return
    setLoading(true)
    const ok = await run(() => api.post(`/devices/${device.id}/message`, { text: t }), 'Pesan terkirim ke TV')
    setLoading(false)
    if (ok) onOpenChange(false)
  }

  return (
    <Dialog
      open
      onOpenChange={onOpenChange}
      title={`Pesan ke ${device.station_name || device.name}`}
      subtitle="Muncul sebagai banner di layar TV"
      icon={<MessageSquareText />}
      width={460}
      actions={
        <>
          <Button variant="outline" onClick={() => onOpenChange(false)}>
            Batal
          </Button>
          <Button loading={loading} disabled={!text.trim()} onClick={send}>
            Kirim
          </Button>
        </>
      }
    >
      <div className="space-y-3 pb-2">
        <Textarea autoFocus rows={2} maxLength={200} placeholder="Tulis pesan…" value={text} onChange={(e) => setText(e.target.value)} />
        <div className="flex flex-wrap gap-2">
          {QUICK.map((t) => (
            <Chip key={t} selected={text === t} onClick={() => setText(t)}>
              {t}
            </Chip>
          ))}
        </div>
      </div>
    </Dialog>
  )
}
