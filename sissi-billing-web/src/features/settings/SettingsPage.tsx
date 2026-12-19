import { useQuery } from '@tanstack/react-query'
import { KeyRound, LogOut, Monitor, QrCode, Server, UserRound, Volume2 } from 'lucide-react'
import { motion } from 'motion/react'
import { useState, type ReactNode } from 'react'
import { errorMessage, http } from '@/api/client'
import { useSettings } from '@/api/hooks'
import markUrl from '@/assets/sissi-mark.svg'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { SectionCard } from '@/components/ui/card'
import { confirm } from '@/components/ui/confirm-store'
import { PageHeader, Switch } from '@/components/ui/misc'
import { ErrorState, LoadingState } from '@/components/ui/states'
import { Fmt } from '@/lib/format'
import { displayServer, getServerUrl } from '@/lib/server'
import { playSound, setSoundEnabled, soundEnabled, type AppSound } from '@/lib/sound'
import { useAuth, useIsOwner } from '@/store/auth'
import { useRealtime } from '@/store/realtime'
import { ChangePasswordDialog } from './ChangePasswordDialog'
import { CloudSyncCard } from './CloudSyncCard'
import { PrinterCard } from './PrinterCard'
import { QrisCard } from './QrisCard'
import { SettingsForm } from './SettingsForm'
import { TvBackgroundCard } from './TvBackgroundCard'
import { QrLinksDialog } from '@/components/QrLinksDialog'

const rise = (delay: number) => ({ initial: { opacity: 0, y: 10 }, animate: { opacity: 1, y: 0 }, transition: { delay, duration: 0.35 } })

export default function SettingsPage() {
  const q = useSettings()
  const owner = useIsOwner()
  const [qrOpen, setQrOpen] = useState(false)
  return (
    <div className="@container">
      <PageHeader
        title="Pengaturan"
        subtitle="Profil rental, perilaku timer & TV, dan akun Anda."
        actions={
          <Button variant="outline" onClick={() => setQrOpen(true)}>
            <QrCode /> QR Meja & Link Booking
          </Button>
        }
      />
      {q.isPending ? (
        <LoadingState className="h-[240px]" />
      ) : q.isError && !q.data ? (
        <ErrorState message={errorMessage(q.error)} onRetry={() => void q.refetch()} />
      ) : (
        <div className="grid grid-cols-1 items-start gap-[18px] @4xl:grid-cols-5">
          <div className="space-y-[18px] @4xl:col-span-3">
            <motion.div {...rise(0)}>
              <SettingsForm key={q.data.updated_at} setting={q.data} enabled={owner} />
            </motion.div>
            <motion.div {...rise(0.05)}>
              <TvBackgroundCard />
            </motion.div>
          </div>
          <div className="space-y-[18px] @4xl:col-span-2">
            {owner ? (
              <motion.div {...rise(0.04)}>
                <CloudSyncCard />
              </motion.div>
            ) : null}
            <motion.div {...rise(0.06)}>
              <QrisCard />
            </motion.div>
            <motion.div {...rise(0.08)}>
              <PrinterCard />
            </motion.div>
            <motion.div {...rise(0.1)}>
              <AccountCard />
            </motion.div>
            <motion.div {...rise(0.14)}>
              <ThisPcCard />
            </motion.div>
            <motion.div {...rise(0.18)}>
              <ServerCard />
            </motion.div>
          </div>
        </div>
      )}
      <QrLinksDialog open={qrOpen} onOpenChange={setQrOpen} />
    </div>
  )
}

function Row({ k, v }: { k: ReactNode; v: ReactNode }) {
  return (
    <div className="flex items-center gap-4 py-[5px] text-[14px]">
      <span className="text-sub">{k}</span>
      <span className="min-w-0 flex-1 truncate text-right font-bold">{v}</span>
    </div>
  )
}

function AccountCard() {
  const user = useAuth((s) => s.user)
  const signOut = useAuth((s) => s.signOut)
  const [pw, setPw] = useState(false)
  const logout = async () => {
    if (await confirm({ title: 'Keluar?', message: 'Sesi main di TV tetap berjalan. Login lagi kapan saja.', confirmLabel: 'Keluar' })) signOut()
  }
  return (
    <SectionCard title="Akun & koneksi" icon={<UserRound />}>
      <Row k="Nama" v={user?.name ?? '-'} />
      <Row k="Username" v={`@${user?.username ?? '-'}`} />
      <Row k="Peran" v={user?.role === 'owner' ? 'Pemilik' : 'Kasir'} />
      <Row k="Server" v={displayServer()} />
      <div className="mt-3 grid grid-cols-1 gap-2">
        <Button variant="outline" onClick={() => setPw(true)}>
          <KeyRound /> Ganti password
        </Button>
        <Button variant="outline" onClick={logout}>
          <LogOut /> Keluar
        </Button>
      </div>
      <ChangePasswordDialog open={pw} onOpenChange={setPw} />
    </SectionCard>
  )
}

const SOUNDS: { sound: AppSound; label: string }[] = [
  { sound: 'call', label: 'Panggilan' },
  { sound: 'warning', label: 'Sisa waktu' },
  { sound: 'timeup', label: 'Waktu habis' },
  { sound: 'success', label: 'Bayar' },
]

/** Setelan yang hanya berlaku di PC ini (tidak dikirim ke server). */
function ThisPcCard() {
  const [sound, setSound] = useState(soundEnabled)
  return (
    <SectionCard title="PC kasir ini" subtitle="Hanya berlaku di komputer ini" icon={<Monitor />}>
      <label className="flex cursor-pointer items-center gap-3">
        <div className="min-w-0 flex-1">
          <p className="text-[14px] font-bold">Bunyi notifikasi</p>
          <p className="text-[12.5px] text-sub">Panggilan TV, sisa waktu, waktu habis, pembayaran.</p>
        </div>
        <Switch
          checked={sound}
          onCheckedChange={(v) => {
            setSoundEnabled(v)
            setSound(v)
            if (v) playSound('success', true)
          }}
        />
      </label>
      <div className="mt-3 flex flex-wrap gap-2">
        {SOUNDS.map((s) => (
          <button
            key={s.sound}
            type="button"
            onClick={() => playSound(s.sound, true)}
            className="inline-flex items-center gap-1.5 rounded-full border border-line-strong bg-white px-3 py-1.5 text-[13px] font-bold transition-all hover:border-primary hover:text-primary-dark active:scale-95"
          >
            <Volume2 className="size-[15px] text-primary" />
            {s.label}
          </button>
        ))}
      </div>
      {!sound ? <p className="mt-2.5 text-[12px] text-muted">Bunyi dimatikan. Contoh di atas tetap bisa diputar.</p> : null}
    </SectionCard>
  )
}

interface Health {
  server_time: string
  service: string
  version: string
}

function ServerCard() {
  const connected = useRealtime((s) => s.connected)
  const health = useQuery({
    queryKey: ['health'],
    queryFn: async () => (await http.get<{ data: Health }>('/health', { baseURL: getServerUrl() })).data.data,
    refetchInterval: 30_000,
  })
  return (
    <div className="overflow-hidden rounded-[18px] bg-gradient-to-br from-[#353B3F] to-charcoal-deep p-5 text-white">
      <div className="flex items-center justify-between gap-3">
        <div className="flex items-center gap-2.5">
          <img src={markUrl} alt="" className="h-[30px]" draggable={false} />
          <span className="text-[19px] font-extrabold tracking-tight">
            Sissi <span className="text-primary">Billing</span>
          </span>
        </div>
        <Pill tone={connected ? 'success' : 'danger'} dot>
          {connected ? 'Live' : 'Terputus'}
        </Pill>
      </div>
      <p className="mt-3 text-[13.5px] leading-relaxed text-white/80">Sissi Billing 1.0 — billing rental PlayStation & PC warnet dengan kontrol TV dan PC real-time.</p>
      <div className="mt-4 space-y-1.5 rounded-xl bg-white/[0.06] p-3 text-[12.5px]">
        <div className="flex items-center gap-2">
          <Server className="size-4 text-primary" />
          <span className="text-white/60">Server</span>
          <span className="min-w-0 flex-1 truncate text-right font-bold">{displayServer()}</span>
        </div>
        <div className="flex items-center justify-between gap-2">
          <span className="text-white/60">Versi server</span>
          <span className="font-bold">{health.data ? health.data.version : health.isError ? 'Tidak terjangkau' : '…'}</span>
        </div>
        <div className="flex items-center justify-between gap-2">
          <span className="text-white/60">Jam server</span>
          <span className="tabular font-bold">{health.data ? Fmt.dateTime(health.data.server_time) : '-'}</span>
        </div>
      </div>
    </div>
  )
}
