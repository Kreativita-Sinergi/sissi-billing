import { Link2, Monitor, QrCode, RefreshCw, Tv } from 'lucide-react'
import { motion } from 'motion/react'
import { useState } from 'react'
import { errorMessage } from '@/api/client'
import { useDevices } from '@/api/hooks'
import { QrLinksDialog } from '@/components/QrLinksDialog'
import { Button } from '@/components/ui/button'
import { PageHeader, Segmented } from '@/components/ui/misc'
import { EmptyState, ErrorState, LoadingState } from '@/components/ui/states'
import { isPcDevice } from '@/lib/stationKind'
import type { Device } from '@/types/api'
import { CallsHistory } from './CallsHistory'
import { DeviceCard, HowTo, PendingCard } from './DeviceCards'
import { HdmiInputDialog } from './HdmiInputDialog'
import { PairDialog } from './PairDialog'
import { SendMessageDialog } from './SendMessageDialog'
import { isPaired } from './deviceUtils'

type PairState = { code?: string | null; device?: Device | null } | null

export default function DevicesPage() {
  const q = useDevices()
  const [pair, setPair] = useState<PairState>(null)
  const [hdmi, setHdmi] = useState<Device | null>(null)
  const [message, setMessage] = useState<Device | null>(null)
  const [qrOpen, setQrOpen] = useState(false)
  const [kind, setKind] = useState<'all' | 'tv' | 'pc'>('all')

  const everything = q.data ?? []
  const hasPc = everything.some(isPcDevice)
  const devices = everything.filter((d) => kind === 'all' || (kind === 'pc') === isPcDevice(d))
  const pending = devices.filter((d) => !isPaired(d)).sort((a, b) => Number(b.online) - Number(a.online))
  const paired = devices.filter(isPaired).sort((a, b) => a.station_name.localeCompare(b.station_name, 'id', { numeric: true }))
  const online = paired.filter((d) => d.online).length

  return (
    <div className="@container">
      <PageHeader
        title="Perangkat TV & PC"
        subtitle="Pasang aplikasi Sissi Billing di setiap Android TV dan PC warnet, lalu pasangkan dengan kode yang muncul di layarnya."
        actions={
          <>
            {hasPc ? (
              <Segmented<'all' | 'tv' | 'pc'>
                value={kind}
                onChange={setKind}
                options={[
                  { value: 'all', label: 'Semua' },
                  { value: 'tv', label: 'TV', icon: <Tv /> },
                  { value: 'pc', label: 'PC', icon: <Monitor /> },
                ]}
              />
            ) : null}
            <Button variant="outline" onClick={() => setQrOpen(true)}>
              <QrCode /> QR Meja & Booking
            </Button>
            <Button variant="outline" onClick={() => void q.refetch()} disabled={q.isFetching}>
              <RefreshCw className={q.isFetching ? 'animate-spin' : undefined} /> Muat ulang
            </Button>
            <Button onClick={() => setPair({})}>
              <Link2 /> Pasangkan
            </Button>
          </>
        }
      />
      <HowTo />
      <div className="mt-[18px]">
        {q.isPending ? (
          <LoadingState className="h-[240px]" />
        ) : q.isError && !q.data ? (
          <ErrorState message={errorMessage(q.error)} onRetry={() => void q.refetch()} />
        ) : devices.length === 0 ? (
          <EmptyState icon={<Tv />} title="Belum ada perangkat terdaftar" message="Buka aplikasi Sissi Billing di Android TV atau PC warnet. Perangkat akan muncul di sini dengan kode pairing." />
        ) : (
          <>
            {pending.length ? (
              <section className="mb-[22px]">
                <h2 className="mb-2.5 text-[15px] font-extrabold">Menunggu dipasangkan ({pending.length})</h2>
                <div className="grid grid-cols-[repeat(auto-fill,minmax(300px,1fr))] gap-4">
                  {pending.map((d) => (
                    <PendingCard key={d.id} device={d} onPair={() => setPair({ code: d.pair_code })} />
                  ))}
                </div>
              </section>
            ) : null}
            <section>
              <h2 className="mb-2.5 flex items-baseline gap-2 text-[15px] font-extrabold">
                Terpasang ({paired.length})
                {paired.length ? <span className="text-[12.5px] font-semibold text-sub">· {online} online</span> : null}
              </h2>
              {paired.length === 0 ? (
                <p className="rounded-2xl border border-dashed border-line-strong p-6 text-center text-[13.5px] text-sub">Belum ada perangkat yang dipasangkan ke stasiun.</p>
              ) : (
                <div className="grid grid-cols-[repeat(auto-fill,minmax(320px,1fr))] gap-4">
                  {paired.map((d, i) => (
                    <motion.div key={d.id} initial={{ opacity: 0, y: 8 }} animate={{ opacity: 1, y: 0 }} transition={{ delay: i * 0.03 }}>
                      <DeviceCard device={d} onHdmi={() => setHdmi(d)} onMessage={() => setMessage(d)} onEdit={() => setPair({ device: d })} />
                    </motion.div>
                  ))}
                </div>
              )}
            </section>
          </>
        )}
      </div>
      <div className="mt-[22px]">
        <CallsHistory />
      </div>

      <PairDialog open={pair != null} onOpenChange={(o) => !o && setPair(null)} code={pair?.code} device={pair?.device} />
      <HdmiInputDialog device={hdmi} onOpenChange={(o) => !o && setHdmi(null)} />
      <SendMessageDialog device={message} onOpenChange={(o) => !o && setMessage(null)} />
      <QrLinksDialog open={qrOpen} onOpenChange={setQrOpen} />
    </div>
  )
}
