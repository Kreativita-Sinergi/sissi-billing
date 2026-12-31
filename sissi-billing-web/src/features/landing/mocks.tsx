import { AlarmClock, BellRing, ClockPlus, Coffee, CupSoda, Gamepad2, Lock, Monitor, Play, Sandwich, Tv } from 'lucide-react'
import { motion } from 'motion/react'
import { GamingHero } from '@/features/auth/GamingHero'
import { cn } from '@/lib/utils'
import { clock, useTicker } from './useTicker'

// Tiruan UI (JSX murni, tanpa gambar) untuk halaman depan. Semuanya dekoratif:
// pembaca layar mendapat penjelasan dari teks di sekitarnya.

const float = (delay: number) => ({
  initial: { opacity: 0, y: 14, scale: 0.97 },
  animate: { opacity: 1, y: 0, scale: 1 },
  transition: { delay, duration: 0.5, ease: [0.22, 1, 0.36, 1] as const },
})

/** Panel hero: kanvas ruang gaming + kartu monitor & panggilan yang "hidup". */
export function HeroVisual() {
  const t = useTicker()
  return (
    <div className="relative h-[360px] overflow-hidden rounded-[28px] shadow-[0_30px_80px_-30px_rgb(241_112_44/0.55)] ring-1 ring-white/10 sm:h-[440px] lg:h-[540px]" aria-hidden>
      <GamingHero className="absolute inset-0 size-full" />
      <div className="absolute inset-0 bg-gradient-to-b from-transparent from-50% to-charcoal-deep/80" />

      <motion.div {...float(0.5)} className="absolute top-4 right-4 flex max-w-[230px] items-center gap-2.5 rounded-2xl bg-white/95 px-3 py-2.5 shadow-xl sm:top-6 sm:right-6">
        <span className="grid size-8 shrink-0 animate-[wiggle_2.6s_ease-in-out_infinite] place-items-center rounded-xl bg-peach text-primary">
          <BellRing className="size-4" />
        </span>
        <span className="min-w-0">
          <span className="block text-[12.5px] font-extrabold text-ink">TV 05 memanggil</span>
          <span className="block truncate text-[11.5px] text-sub">Pesan 2× Es Teh, 1× Mie</span>
        </span>
      </motion.div>

      <motion.div {...float(0.3)} className="absolute right-3 bottom-3 left-3 rounded-2xl bg-white/95 p-3 shadow-2xl backdrop-blur sm:right-auto sm:bottom-6 sm:left-6 sm:w-[330px]">
        <div className="mb-2 flex items-center justify-between px-1">
          <span className="text-[12.5px] font-extrabold text-ink">Monitor Stasiun</span>
          <span className="inline-flex items-center gap-1.5 rounded-full bg-success-light px-2 py-0.5 text-[11px] font-extrabold text-success">
            <span className="size-1.5 animate-pulse rounded-full bg-success" /> Live
          </span>
        </div>
        <div className="space-y-1.5">
          <StationRow name="TV 01" konsol="PS5" tone="run" label="Main · argo" value={clock(2538 + t)} />
          <StationRow name="TV 02" konsol="PS4" tone="warn" label="Sisa waktu" value={clock(299 - (t % 300), false)} />
          <StationRow name="TV 03" konsol="PS5" tone="end" label="Waktu habis" value="Rp24.000" />
        </div>
      </motion.div>
    </div>
  )
}

function StationRow({ name, konsol, tone, label, value }: { name: string; konsol: string; tone: 'run' | 'warn' | 'end'; label: string; value: string }) {
  const styles = {
    run: { dot: 'bg-success', chip: 'bg-success-light text-success' },
    warn: { dot: 'bg-warning', chip: 'bg-warning-light text-warning-dark' },
    end: { dot: 'bg-danger animate-pulse', chip: 'bg-danger-light text-danger' },
  }[tone]
  return (
    <div className="flex items-center gap-2.5 rounded-xl border border-line bg-white px-2.5 py-2">
      <span className="grid size-8 shrink-0 place-items-center rounded-lg bg-charcoal text-white">
        <Gamepad2 className="size-4" />
      </span>
      <span className="min-w-0 flex-1">
        <span className="block text-[12.5px] font-extrabold text-ink">
          {name} <span className="font-semibold text-muted">· {konsol}</span>
        </span>
        <span className="flex items-center gap-1.5 text-[11px] font-semibold text-sub">
          <span className={cn('size-1.5 rounded-full', styles.dot)} /> {label}
        </span>
      </span>
      <span className={cn('tabular shrink-0 rounded-lg px-2 py-1 text-[12.5px] font-extrabold', styles.chip)}>{value}</span>
    </div>
  )
}

/** Bingkai TV kecil. */
function TvFrame({ children, className }: { children: React.ReactNode; className?: string }) {
  return (
    <div className={cn('mx-auto w-full max-w-[340px]', className)} aria-hidden>
      <div className="relative aspect-video overflow-hidden rounded-xl border-[6px] border-charcoal-deep bg-charcoal-deep shadow-lg">{children}</div>
      <div className="mx-auto h-2 w-16 rounded-b-md bg-charcoal-deep" />
    </div>
  )
}

/** "Game" yang sedang dimainkan: gradien + garis lintasan. */
function GameScene() {
  return (
    <div className="absolute inset-0 bg-[radial-gradient(circle_at_30%_70%,#3B82F6_0%,transparent_45%),radial-gradient(circle_at_75%_30%,#F1702C_0%,transparent_40%),linear-gradient(160deg,#1E293B,#0F172A)]">
      <div className="absolute inset-x-0 bottom-0 h-1/3 bg-[repeating-linear-gradient(90deg,rgba(255,255,255,.08)_0_2px,transparent_2px_28px)] [transform:perspective(120px)_rotateX(45deg)] [transform-origin:bottom]" />
      <div className="absolute bottom-[28%] left-[22%] h-6 w-10 rounded-md bg-white/80 shadow-[0_0_18px_rgba(255,255,255,.6)]" />
    </div>
  )
}

/** Timer otomatis: badge hitung mundur di pojok game. */
export function TvCountdownMock() {
  const t = useTicker()
  return (
    <TvFrame>
      <GameScene />
      <div className="absolute top-2 right-2 flex items-center gap-1.5 rounded-lg bg-black/70 px-2 py-1 text-white backdrop-blur">
        <AlarmClock className="size-3.5 text-primary" />
        <span className="tabular text-[12px] font-extrabold">{clock(299 - (t % 300), false)}</span>
      </div>
      <div className="absolute bottom-2 left-2 rounded-md bg-black/55 px-2 py-0.5 text-[10px] font-bold text-white/90">TV 02 · Paket 2 jam</div>
    </TvFrame>
  )
}

/** Waktu habis: layar terkunci di atas game. */
export function TimeUpMock() {
  return (
    <TvFrame>
      <GameScene />
      <div className="absolute inset-0 grid place-items-center bg-charcoal-deep/85 backdrop-blur-[2px]">
        <div className="text-center">
          <motion.span
            className="mx-auto grid size-9 place-items-center rounded-full bg-primary-dark text-white"
            animate={{ scale: [1, 1.12, 1] }}
            transition={{ duration: 1.6, repeat: Infinity, ease: 'easeInOut' }}
          >
            <Lock className="size-4" />
          </motion.span>
          <p className="mt-1.5 text-[15px] font-extrabold tracking-tight text-white">Waktu Habis</p>
          <p className="text-[10.5px] text-white/70">Silakan ke kasir untuk tambah waktu</p>
        </div>
      </div>
    </TvFrame>
  )
}

/** Menu di TV: pesan F&B + panggil kasir. */
export function TvOrderMock() {
  const items = [
    { icon: <CupSoda className="size-3.5" />, name: 'Es Teh', price: 'Rp5.000', qty: 2 },
    { icon: <Coffee className="size-3.5" />, name: 'Kopi Susu', price: 'Rp8.000', qty: 0 },
    { icon: <Sandwich className="size-3.5" />, name: 'Mie Goreng', price: 'Rp12.000', qty: 1 },
  ]
  return (
    <TvFrame>
      <div className="absolute inset-0 flex gap-2 bg-gradient-to-br from-charcoal to-charcoal-deep p-2.5 text-white">
        <div className="flex-1 space-y-1">
          <p className="text-[10px] font-extrabold tracking-wider text-white/60 uppercase">Pesan dari TV</p>
          {items.map((i) => (
            <div key={i.name} className={cn('flex items-center gap-1.5 rounded-md px-1.5 py-1', i.qty ? 'bg-primary/25 ring-1 ring-primary/60' : 'bg-white/8')}>
              <span className="text-primary">{i.icon}</span>
              <span className="min-w-0 flex-1 truncate text-[10.5px] font-bold">{i.name}</span>
              <span className="text-[9.5px] text-white/60">{i.qty ? `${i.qty}×` : i.price}</span>
            </div>
          ))}
        </div>
        <div className="flex w-[38%] flex-col gap-1.5">
          <span className="flex flex-1 flex-col items-center justify-center rounded-md bg-primary text-center text-[10px] font-extrabold">
            <BellRing className="mb-0.5 size-4" /> Panggil kasir
          </span>
          <span className="rounded-md bg-white/10 py-1 text-center text-[9.5px] font-bold">Tambah waktu</span>
        </div>
      </div>
    </TvFrame>
  )
}

/** Kode 6 digit yang tampil di TV saat belum dipasangkan. */
export function PairCodeMock() {
  return (
    <div className="mx-auto w-full max-w-[280px] rounded-xl border-[5px] border-charcoal-deep bg-charcoal px-3 py-4 text-center shadow-lg" aria-hidden>
      <p className="text-[10.5px] font-extrabold tracking-wider text-white/60 uppercase">Kode pasang TV</p>
      <div className="mt-2.5 flex items-center justify-center gap-1">
      {'482913'.split('').map((d, i) => (
        <motion.span
          key={i}
          initial={{ opacity: 0, y: 8 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true }}
          transition={{ delay: 0.15 + i * 0.07 }}
          className={cn('tabular grid h-10 w-8 place-items-center rounded-lg bg-white/10 text-[19px] font-extrabold text-white ring-1 ring-primary/50', i === 3 && 'ml-2')}
        >
          {d}
        </motion.span>
      ))}
      </div>
      <p className="mt-2.5 text-[10.5px] text-white/55">Masukkan di Perangkat → Pasangkan</p>
    </div>
  )
}

/** Tombol mulai sesi di Monitor. */
export function StartSessionMock() {
  return (
    <div className="mx-auto w-full max-w-[280px] rounded-xl border border-line bg-white p-2.5 shadow-sm" aria-hidden>
      <div className="flex items-center gap-2">
        <span className="grid size-7 place-items-center rounded-lg bg-charcoal text-white">
          <Tv className="size-3.5" />
        </span>
        <span className="flex-1 text-[12.5px] font-extrabold">TV 04 · PS5</span>
        <span className="rounded-full bg-surface-alt px-2 py-0.5 text-[10.5px] font-bold text-sub">Kosong</span>
      </div>
      <div className="mt-2 flex gap-1.5">
        {['1 jam', '2 jam', 'Argo'].map((p, i) => (
          <span key={p} className={cn('flex-1 rounded-lg py-1 text-center text-[11px] font-bold', i === 1 ? 'bg-primary-light text-primary-dark ring-1 ring-primary/40' : 'bg-surface-alt text-sub')}>
            {p}
          </span>
        ))}
      </div>
      <span className="mt-2 flex items-center justify-center gap-1.5 rounded-lg bg-primary-dark py-1.5 text-[12px] font-extrabold text-white">
        <Play className="size-3.5" /> Mulai main
      </span>
    </div>
  )
}

/** Bingkai monitor PC kecil. */
function PcFrame({ children, className }: { children: React.ReactNode; className?: string }) {
  return (
    <div className={cn('mx-auto w-full max-w-[340px]', className)} aria-hidden>
      <div className="relative aspect-[16/10] overflow-hidden rounded-lg border-[5px] border-charcoal-deep bg-charcoal-deep shadow-lg">{children}</div>
      <div className="mx-auto h-3 w-6 bg-charcoal-deep" />
      <div className="mx-auto h-1.5 w-20 rounded-t-md bg-charcoal-deep" />
    </div>
  )
}

/** PC warnet kosong: layar kunci dengan tarif & tombol panggil kasir. */
export function PcLockMock() {
  return (
    <PcFrame>
      <div className="absolute inset-0 flex flex-col items-center justify-center bg-[radial-gradient(circle_at_50%_0%,rgb(241_112_44/0.35),transparent_60%),linear-gradient(160deg,#292E31,#1C2023)] text-white">
        <span className="grid size-8 place-items-center rounded-full bg-primary">
          <Lock className="size-4" />
        </span>
        <p className="mt-1.5 text-[15px] font-extrabold tracking-tight">PC 05 · Reguler</p>
        <p className="text-[10px] text-white/65">Rp5.000/jam · Paket 3 jam Rp13.000</p>
        <span className="mt-2 inline-flex items-center gap-1 rounded-md bg-white/12 px-2 py-1 text-[10px] font-bold">
          <BellRing className="size-3 text-primary" /> Panggil kasir
        </span>
      </div>
    </PcFrame>
  )
}

/** PC warnet saat main: desktop terbuka, timer kecil di pojok kanan atas. */
export function PcTimerMock() {
  const t = useTicker()
  return (
    <PcFrame>
      <GameScene />
      <div className="absolute top-1.5 right-1.5 rounded-lg bg-charcoal-deep/90 px-2 py-1 text-white shadow-lg ring-1 ring-white/10 backdrop-blur">
        <p className="flex items-center gap-1 text-[9px] font-bold text-white/60">
          <Monitor className="size-2.5 text-primary" /> PC 05 · sisa
        </p>
        <p className="tabular text-[13px] leading-tight font-extrabold">{clock(2699 - (t % 2700), false)}</p>
        <p className="flex items-center gap-1 text-[8.5px] font-bold text-primary">
          <ClockPlus className="size-2.5" /> Tambah waktu
        </p>
      </div>
    </PcFrame>
  )
}

/** HP pelanggan setelah scan QR meja: sisa waktu, tagihan, pesan F&B. */
export function QrTableMock() {
  const t = useTicker()
  return (
    <div className="mx-auto w-[190px] rounded-[26px] border-[6px] border-charcoal-deep bg-page shadow-xl" aria-hidden>
      <div className="rounded-t-[20px] bg-charcoal-deep px-3 pt-3 pb-3 text-white">
        <p className="text-[9px] font-bold text-primary">Sissi Game Center</p>
        <p className="text-[15px] font-extrabold">TV 01</p>
        <div className="mt-1.5 flex items-end justify-between rounded-lg bg-white/8 px-2 py-1.5">
          <span>
            <span className="block text-[8px] text-white/60">Sisa waktu</span>
            <span className="tabular block text-[15px] leading-tight font-extrabold text-primary">{clock(5339 - (t % 5340), false)}</span>
          </span>
          <span className="text-right">
            <span className="block text-[8px] text-white/60">Tagihan</span>
            <span className="tabular block text-[11px] font-extrabold">Rp12.000</span>
          </span>
        </div>
      </div>
      <div className="space-y-1 p-2">
        <div className="flex gap-1 rounded-lg bg-surface-alt p-0.5 text-[8.5px] font-bold">
          <span className="flex-1 rounded-md bg-white py-1 text-center text-ink shadow-sm">Pesan F&amp;B</span>
          <span className="flex-1 py-1 text-center text-sub">Tambah</span>
          <span className="flex-1 py-1 text-center text-sub">Kasir</span>
        </div>
        {[
          ['Indomie Goreng', 'Rp8.000'],
          ['Es Teh Manis', 'Rp4.000'],
          ['Kentang Goreng', 'Rp10.000'],
        ].map(([n, p]) => (
          <div key={n} className="flex items-center gap-1.5 rounded-lg border border-line bg-white px-2 py-1">
            <span className="min-w-0 flex-1">
              <span className="block truncate text-[9.5px] font-extrabold text-ink">{n}</span>
              <span className="block text-[8.5px] text-sub">{p}</span>
            </span>
            <span className="grid size-4 place-items-center rounded-full bg-primary-dark text-[11px] leading-none font-bold text-white">+</span>
          </div>
        ))}
      </div>
    </div>
  )
}
