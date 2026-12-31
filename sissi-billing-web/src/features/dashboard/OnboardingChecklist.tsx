import { CheckCircle2, ChevronRight, Circle, Coffee, Gamepad2, QrCode, Rocket, Tv, Wallet, X } from 'lucide-react'
import { motion } from 'motion/react'
import { useEffect, useState, type ReactNode } from 'react'
import { useNavigate } from 'react-router-dom'
import { useCurrentShift, useDevices, useProducts, useSettings } from '@/api/hooks'
import { Card } from '@/components/ui/card'
import { useShiftHistory } from '@/features/shift/shift-range'
import { cn } from '@/lib/utils'
import { useAuth, useIsOwner, useIsPlatformOnly } from '@/store/auth'
import { useRealtime } from '@/store/realtime'

interface Step {
  key: string
  title: string
  detail: string
  path: string
  cta: string
  icon: ReactNode
  done: boolean
}

const keyFor = (id: string) => `sissi.onboarding_hidden.${id}`

function readHidden(id: string) {
  try {
    return localStorage.getItem(keyFor(id)) === '1'
  } catch {
    return false
  }
}

function writeHidden(id: string) {
  try {
    localStorage.setItem(keyFor(id), '1')
  } catch {
    // abaikan
  }
}

/** "Mulai di sini" untuk rental baru — hilang sendiri begitu semua langkah selesai. */
export function OnboardingChecklist() {
  const isOwner = useIsOwner()
  const platformOnly = useIsPlatformOnly()
  const scope = useAuth((s) => s.tenant?.id ?? s.user?.id ?? 'local')
  const [hidden, setHidden] = useState(() => readHidden(scope))
  if (!isOwner || hidden || platformOnly) return null
  return (
    <ChecklistBody
      onHide={() => {
        writeHidden(scope)
        setHidden(true)
      }}
      scope={scope}
    />
  )
}

const monthAgo = () => {
  const to = new Date()
  return { from: new Date(to.getFullYear(), to.getMonth(), to.getDate() - 30), to }
}

function ChecklistBody({ onHide, scope }: { onHide: () => void; scope: string }) {
  const navigate = useNavigate()
  const stationsLoaded = useRealtime((s) => s.loaded)
  const stationCount = useRealtime((s) => Object.keys(s.stations).length)
  const devices = useDevices()
  const products = useProducts()
  const settings = useSettings()
  const shift = useCurrentShift()
  const [range] = useState(monthAgo)
  const history = useShiftHistory(range)

  const ready = stationsLoaded && devices.isSuccess && products.isSuccess && settings.isSuccess && shift.isSuccess && history.isSuccess

  const steps: Step[] = [
    {
      key: 'station',
      title: 'Tambah stasiun',
      detail: 'Satu stasiun = satu TV & konsol. Tarif dan paket awal sudah kami siapkan.',
      path: '/stasiun',
      cta: 'Stasiun & Tarif',
      icon: <Gamepad2 />,
      done: stationCount > 0,
    },
    {
      key: 'tv',
      title: 'Pasangkan TV / PC',
      detail: 'Pasang aplikasi Sissi di Android TV atau PC warnet, lalu masukkan kode 6 digit dari layarnya.',
      path: '/perangkat',
      cta: 'Perangkat',
      icon: <Tv />,
      done: (devices.data ?? []).some((d) => d.station_id != null || d.paired_at != null),
    },
    {
      key: 'product',
      title: 'Tambah produk F&B',
      detail: 'Menu makanan & minuman yang bisa dipesan pemain langsung dari TV.',
      path: '/produk',
      cta: 'Produk F&B',
      icon: <Coffee />,
      done: (products.data ?? []).length > 0,
    },
    {
      key: 'qris',
      title: 'Upload QRIS',
      detail: 'Gambar QRIS rental tampil di layar pembayaran supaya pelanggan bisa scan.',
      path: '/pengaturan',
      cta: 'Pengaturan',
      icon: <QrCode />,
      done: !!settings.data?.has_qris,
    },
    {
      key: 'shift',
      title: 'Buka shift',
      detail: 'Buka laci kas dengan modal awal sebelum menerima pembayaran pertama.',
      path: '/shift',
      cta: 'Shift Kasir',
      icon: <Wallet />,
      done: shift.data != null || (history.data ?? []).length > 0,
    },
  ]
  const doneCount = steps.filter((s) => s.done).length
  const allDone = ready && doneCount === steps.length

  // Selesai sekali = tidak muncul lagi walau nanti produk dihapus dsb.
  useEffect(() => {
    if (allDone) writeHidden(scope)
  }, [allDone, scope])

  if (!ready || allDone) return null
  const next = steps.find((s) => !s.done)

  return (
    <motion.section initial={{ opacity: 0, y: 8 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.35 }} aria-labelledby="onboarding-title" className="@container mb-[18px]">
      <Card className="overflow-hidden">
        <div className="flex flex-wrap items-center gap-3 border-b border-line bg-gradient-to-r from-peach to-white p-5">
          <div className="grid size-11 shrink-0 place-items-center rounded-xl bg-primary-dark text-white [&_svg]:size-5">
            <Rocket />
          </div>
          <div className="min-w-0 flex-1">
            <h2 id="onboarding-title" className="text-[16px] font-extrabold">
              Mulai di sini
            </h2>
            <p className="text-[13px] text-sub">Lima langkah supaya rental siap menerima pemain pertama.</p>
          </div>
          <div className="flex items-center gap-3">
            <div className="text-right">
              <p className="tabular text-[13px] font-extrabold text-primary-dark">
                {doneCount} dari {steps.length} selesai
              </p>
              <div className="mt-1 h-1.5 w-36 overflow-hidden rounded-full bg-primary-soft" role="progressbar" aria-valuemin={0} aria-valuemax={steps.length} aria-valuenow={doneCount} aria-label="Kemajuan persiapan">
                <motion.div className="h-full rounded-full bg-primary" initial={{ width: 0 }} animate={{ width: `${(doneCount / steps.length) * 100}%` }} transition={{ duration: 0.6, ease: 'easeOut' }} />
              </div>
            </div>
            <button type="button" onClick={onHide} className="rounded-lg p-1.5 text-sub hover:bg-white hover:text-ink" aria-label="Sembunyikan panduan Mulai di sini">
              <X className="size-4" />
            </button>
          </div>
        </div>
        <ol className="grid gap-px bg-line @3xl:grid-cols-5">
          {steps.map((s, i) => (
            <li key={s.key} className={cn('flex flex-col gap-2 bg-white p-4', s === next && 'bg-primary-light/50')}>
              <div className="flex items-center gap-2.5">
                {s.done ? <CheckCircle2 className="size-5 shrink-0 text-success" aria-hidden /> : <Circle className="size-5 shrink-0 text-line-strong" aria-hidden />}
                <span className={cn('text-[11.5px] font-extrabold tracking-wide uppercase', s.done ? 'text-success' : 'text-muted')}>
                  {s.done ? 'Selesai' : `Langkah ${i + 1}`}
                </span>
              </div>
              <p className={cn('text-[14px] font-extrabold', s.done && 'text-sub line-through decoration-line-strong')}>
                {s.title}
                <span className="sr-only">{s.done ? ' (selesai)' : ' (belum)'}</span>
              </p>
              <p className="flex-1 text-[12.5px] leading-snug text-sub">{s.detail}</p>
              {s.done ? null : (
                <button
                  type="button"
                  onClick={() => navigate(s.path)}
                  className={cn(
                    'mt-1 inline-flex items-center gap-1 self-start rounded-lg px-2.5 py-1.5 text-[12.5px] font-extrabold transition-colors [&_svg]:size-3.5',
                    s === next ? 'bg-primary-dark text-white hover:bg-primary-deep' : 'bg-surface-alt text-ink hover:bg-primary-soft',
                  )}
                >
                  {s.cta} <ChevronRight />
                </button>
              )}
            </li>
          ))}
        </ol>
      </Card>
    </motion.section>
  )
}
