import { ArrowRight, Cable, ChevronRight, Cpu, Download, Gamepad2, Link2, Lock, LockOpen, LogOut, MessageSquareText, Monitor, MoreVertical, PencilLine, Power, RotateCcw, ScanEye, Trash2, Tv, Unlink, Wifi, WifiOff } from 'lucide-react'
import { motion } from 'motion/react'
import { api } from '@/api/client'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { Card } from '@/components/ui/card'
import { confirm } from '@/components/ui/confirm-store'
import { Menu } from '@/components/ui/menu'
import { KV, Tooltip } from '@/components/ui/misc'
import { Fmt } from '@/lib/format'
import { cn } from '@/lib/utils'
import { useIsOwner } from '@/store/auth'
import { isPcDevice } from '@/lib/stationKind'
import type { Device } from '@/types/api'
import { hdmiLabel, specsSummary, useDeviceRun, usePcCommand } from './deviceUtils'

const STEPS = [
  { icon: <Download />, title: 'Instal', body: 'TV: billing.sissi.id/tv · PC warnet: billing.sissi.id/pc (installer Windows).' },
  { icon: <Wifi />, title: 'Sambungkan', body: 'TV & PC menemukan server otomatis di jaringan yang sama.' },
  { icon: <Link2 />, title: 'Pasangkan', body: 'Masukkan 6 digit kode dari layar TV / layar kunci PC di sini.' },
  { icon: <Gamepad2 />, title: 'Main', body: 'Timer, peringatan, dan kunci layar berjalan otomatis.' },
]

/** Langkah singkat memasang TV baru. */
export function HowTo() {
  return (
    <motion.div
      initial={{ opacity: 0, y: 10 }}
      animate={{ opacity: 1, y: 0 }}
      transition={{ duration: 0.35 }}
      className="grid grid-cols-1 gap-4 rounded-[18px] bg-gradient-to-br from-[#353B3F] to-charcoal-deep p-[18px] @2xl:grid-cols-2 @5xl:flex @5xl:items-center @5xl:gap-0"
    >
      {STEPS.map((s, i) => (
        <div key={s.title} className="flex min-w-0 items-center @5xl:flex-1">
          {i > 0 ? <ArrowRight className="mr-1 hidden size-[18px] shrink-0 text-white/35 @5xl:block" /> : null}
          <div className="flex min-w-0 flex-1 items-center gap-2.5 @5xl:px-2.5">
            <div className="grid size-10 shrink-0 place-items-center rounded-xl bg-primary/20 text-primary [&_svg]:size-5">{s.icon}</div>
            <div className="min-w-0">
              <p className="text-[14px] font-extrabold text-white">
                {i + 1}. {s.title}
              </p>
              <p className="text-[12px] leading-snug text-white/70">{s.body}</p>
            </div>
          </div>
        </div>
      ))}
    </motion.div>
  )
}

/**
 * TV yang belum dipasangkan. Yang sudah tidak tersambung (aplikasinya ditutup /
 * dipasang ulang) tetap terdaftar dengan kodenya; tampil redup supaya TV yang
 * sedang menunggu di depan kasir mudah dikenali.
 */
export function PendingCard({ device, onPair }: { device: Device; onPair: () => void }) {
  const isOwner = useIsOwner()
  const run = useDeviceRun()
  const remove = async () => {
    const ok = await confirm({
      title: `Hapus kode ${device.pair_code ?? ''}?`,
      message: 'TV ini sudah tidak tersambung (biasanya karena aplikasinya dipasang ulang). Bila TV-nya menyala lagi, ia akan mendaftar ulang dengan kode baru.',
      confirmLabel: 'Hapus',
      danger: true,
    })
    if (ok) await run(() => api.del(`/devices/${device.id}`), `Kode ${device.pair_code ?? ''} dihapus`)
  }
  return (
    <div className={cn('relative flex items-center gap-3 overflow-hidden rounded-[var(--radius-card)] border border-primary-soft bg-peach p-4', !device.online && 'opacity-55')}>
      {device.online ? (
        <motion.div
          aria-hidden
          className="pointer-events-none absolute inset-y-0 w-1/2 bg-gradient-to-r from-transparent via-white/60 to-transparent"
          initial={{ x: '-100%' }}
          animate={{ x: '250%' }}
          transition={{ duration: 2.2, repeat: Infinity, repeatType: 'reverse', ease: 'easeInOut' }}
        />
      ) : null}
      <div className="relative min-w-0 flex-1">
        <p className="text-[12px] font-semibold text-sub">Kode pairing</p>
        <p className="tabular text-[28px] leading-tight font-extrabold tracking-[0.15em] text-primary-dark">{device.pair_code ?? '------'}</p>
        <p className="truncate text-[12px] text-sub">
          {isPcDevice(device) ? 'PC' : 'TV'} · {device.model || (isPcDevice(device) ? 'Windows' : 'Android TV')} · {device.online ? device.ip_address : 'offline'}
        </p>
      </div>
      {!device.online && isOwner ? (
        <Tooltip content="Hapus kode lama">
          <button onClick={remove} className="relative rounded-lg p-2 text-danger hover:bg-danger-light" aria-label="Hapus kode lama">
            <Trash2 className="size-[18px]" />
          </button>
        </Tooltip>
      ) : null}
      <Button className="relative" onClick={onPair}>
        Pasangkan
      </Button>
    </div>
  )
}

/** TV atau PC yang sudah terpasang ke stasiun. */
export function DeviceCard({ device, onHdmi, onMessage, onEdit }: { device: Device; onHdmi: () => void; onMessage: () => void; onEdit: () => void }) {
  const isOwner = useIsOwner()
  const run = useDeviceRun()
  const command = usePcCommand(device)
  const pc = isPcDevice(device)
  const noun = pc ? 'PC' : 'TV'

  const unpair = async () => {
    const ok = await confirm({ title: `Lepas ${device.name}?`, message: `${noun} kembali ke layar kode pairing. Sesi yang berjalan di stasiunnya tidak terpengaruh.`, confirmLabel: 'Lepas' })
    if (ok) await run(() => api.post(`/devices/${device.id}/unpair`), `${device.name} dilepas dari stasiun`)
  }
  const remove = async () => {
    const ok = await confirm({ title: `Hapus ${device.name}?`, message: `Token ${noun} dicabut. ${noun} harus mendaftar ulang dari awal.`, confirmLabel: 'Hapus', danger: true })
    if (ok) await run(() => api.del(`/devices/${device.id}`), `${device.name} dihapus`)
  }

  return (
    <Card className="flex h-full flex-col p-4">
      <div className="flex items-center gap-3">
        <div className={cn('relative grid size-12 shrink-0 place-items-center rounded-[14px] [&_svg]:size-[22px]', device.online ? 'bg-success-light text-success' : 'bg-danger-light text-danger')}>
          {!device.online ? <WifiOff /> : pc ? <Monitor /> : <Tv />}
          {device.online ? <span className="absolute -top-0.5 -right-0.5 size-3 rounded-full bg-success ring-2 ring-white" /> : null}
        </div>
        <div className="min-w-0 flex-1">
          <p className="truncate text-[15px] font-extrabold">{device.name}</p>
          <div className="mt-1 flex flex-wrap gap-1.5">
            <Pill tone={device.online ? 'success' : 'danger'} dot={device.online}>
              {device.online ? 'Online' : 'Offline'}
            </Pill>
            <Pill tone="primary" icon={pc ? <Monitor /> : <Gamepad2 />}>
              {device.station_name}
            </Pill>
            <Pill tone="neutral">{noun}</Pill>
          </div>
        </div>
        <Menu
          trigger={
            <button className="rounded-lg p-2 text-sub hover:bg-surface-alt hover:text-ink" aria-label={`Menu ${device.name}`}>
              <MoreVertical className="size-[18px]" />
            </button>
          }
          items={[
            { label: `Kenali ${noun} (tampilkan nama di layar)`, icon: <ScanEye />, onSelect: () => void run(() => api.post(`/devices/${device.id}/identify`), `Layar ${noun} sedang menampilkan namanya`) },
            !pc && { label: 'Atur input & kontrol TV', icon: <Cable />, onSelect: onHdmi },
            pc && { label: 'Kunci layar sekarang', icon: <Lock />, onSelect: () => void command('lock') },
            pc && { label: 'Buka untuk perawatan', icon: <LockOpen />, onSelect: () => void command('unlock') },
            pc && { label: 'Keluar akun Windows', icon: <LogOut />, onSelect: () => void command('logoff') },
            pc && { label: 'Restart PC', icon: <RotateCcw />, onSelect: () => void command('restart') },
            pc && { label: 'Matikan PC', icon: <Power />, danger: true, onSelect: () => void command('shutdown') },
            { label: 'Kirim pesan', icon: <MessageSquareText />, onSelect: onMessage },
            { label: 'Ganti nama / stasiun', icon: <PencilLine />, onSelect: onEdit },
            { label: 'Lepas dari stasiun', icon: <Unlink />, onSelect: () => void unpair() },
            isOwner && { label: 'Hapus perangkat', icon: <Trash2 />, danger: true, onSelect: () => void remove() },
          ]}
        />
      </div>

      <div className="mt-3.5 rounded-xl bg-surface-alt px-3 py-2.5">
        <KV k={pc ? 'Nama komputer' : 'Model'} v={(pc ? device.specs?.hostname : '') || device.model || '-'} />
        {pc ? <KV k="Spesifikasi" v={specsSummary(device)} /> : null}
        <KV k="Alamat IP" v={device.ip_address || '-'} />
        <KV k="Versi aplikasi" v={device.app_version || '-'} />
        <KV k="Terakhir terlihat" v={device.online ? 'Sekarang' : device.last_seen_at ? Fmt.ago(device.last_seen_at) : '-'} />
      </div>

      {pc ? (
        <div className="mt-2.5 grid grid-cols-3 gap-2">
          <Button variant="outline" size="sm" disabled={!device.online} onClick={() => void command('lock')}>
            <Lock /> Kunci
          </Button>
          <Button variant="outline" size="sm" disabled={!device.online} onClick={() => void command('restart')}>
            <RotateCcw /> Restart
          </Button>
          <Button variant="danger-soft" size="sm" disabled={!device.online} onClick={() => void command('shutdown')}>
            <Power /> Matikan
          </Button>
          {device.specs?.os ? (
            <p className="col-span-3 flex items-center gap-1.5 truncate text-[12px] text-sub">
              <Cpu className="size-3.5 shrink-0" /> {device.specs.os}
            </p>
          ) : null}
        </div>
      ) : (
      /* Port HDMI PlayStation langsung terlihat & bisa diubah dari kartu. */
      <button onClick={onHdmi} className="group mt-2.5 flex items-center gap-2 rounded-xl bg-peach px-3 py-2.5 text-left transition-colors hover:bg-primary-light">
        <Cable className="size-[18px] shrink-0 text-primary" />
        <span className="shrink-0 text-[12.5px] text-sub">Input PlayStation</span>
        <span className="min-w-0 flex-1 truncate text-right text-[12.5px] font-extrabold">{hdmiLabel(device)}</span>
        <span className="flex shrink-0 items-center text-[12.5px] font-extrabold text-primary-dark">
          Atur <ChevronRight className="size-4 transition-transform group-hover:translate-x-0.5" />
        </span>
      </button>
      )}
    </Card>
  )
}
