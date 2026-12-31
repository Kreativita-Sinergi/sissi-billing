import { BarChart3, Coffee, Timer, Tv } from 'lucide-react'
import { motion } from 'motion/react'
import type { ReactNode } from 'react'
import { Link } from 'react-router-dom'
import { SissiLogo } from '@/components/ui/logo'
import { cn } from '@/lib/utils'
import { GamingHero } from './GamingHero'

const FEATURES = [
  { icon: <Tv />, label: 'Kontrol TV' },
  { icon: <Timer />, label: 'Paket & argo' },
  { icon: <Coffee />, label: 'Pesanan F&B' },
  { icon: <BarChart3 />, label: 'Laporan' },
]

/** Panel kiri layar masuk/daftar: kanvas ruang gaming + kartu angka melayang. */
export function AuthHeroPanel({ badge = 'Billing Rental PlayStation', title, subtitle }: { badge?: string; title: ReactNode; subtitle: string }) {
  return (
    <div className="sticky top-4 m-4 hidden h-[calc(100dvh-2rem)] overflow-hidden rounded-[28px] lg:block lg:flex-[11]">
      <GamingHero className="absolute inset-0 size-full" />
      <div className="absolute inset-0 bg-gradient-to-b from-transparent from-55% to-charcoal-deep/90 to-85%" />
      <motion.div initial={{ opacity: 0, x: -16 }} animate={{ opacity: 1, x: 0 }} transition={{ delay: 0.2 }} className="absolute top-7 left-7">
        <Link to="/" className="block rounded-2xl bg-white px-3.5 py-2.5" aria-label="Sissi Billing — ke halaman utama">
          <SissiLogo height={26} />
        </Link>
      </motion.div>
      <FloatingStat className="top-[96px] right-7" label="TV 03 · PS5" value="00:42:18" dot="bg-success" delay={0.25} />
      <FloatingStat className="top-[132px] left-7" label="Pendapatan hari ini" value="Rp1,8 jt" dot="bg-primary" delay={0.4} />
      <motion.div
        className="absolute right-9 bottom-10 left-9"
        initial="hidden"
        animate="show"
        variants={{ show: { transition: { staggerChildren: 0.08, delayChildren: 0.15 } } }}
      >
        {[
          <span key="a" className="inline-block rounded-full bg-primary-dark px-3 py-1.5 text-[12.5px] font-bold text-white">{badge}</span>,
          <h2 key="b" className="mt-4 text-[34px] leading-[1.2] font-extrabold tracking-tight text-white">
            {title}
          </h2>,
          <p key="c" className="mt-3.5 text-[15px] leading-relaxed text-white/80">{subtitle}</p>,
          <div key="d" className="mt-5 flex flex-wrap gap-2.5">
            {FEATURES.map((f) => (
              <span key={f.label} className="inline-flex items-center gap-2 rounded-xl border border-white/20 bg-white/8 px-3 py-2 text-[13px] font-bold text-white backdrop-blur [&_svg]:size-4">
                {f.icon}
                {f.label}
              </span>
            ))}
          </div>,
        ].map((el, i) => (
          <motion.div key={i} variants={{ hidden: { opacity: 0, y: 14 }, show: { opacity: 1, y: 0, transition: { duration: 0.42, ease: 'easeOut' } } }}>
            {el}
          </motion.div>
        ))}
      </motion.div>
    </div>
  )
}

function FloatingStat({ label, value, dot, className, delay }: { label: string; value: string; dot: string; className: string; delay: number }) {
  return (
    <motion.div
      initial={{ opacity: 0, y: 10, scale: 0.96 }}
      animate={{ opacity: 1, y: [0, -5, 0], scale: 1 }}
      transition={{ delay, y: { duration: 4, repeat: Infinity, ease: 'easeInOut', delay: delay + 0.6 } }}
      className={cn('absolute flex items-center gap-3 rounded-2xl bg-white/95 px-4 py-3 shadow-xl', className)}
      aria-hidden
    >
      <span className={cn('size-2.5 rounded-full', dot)} />
      <span>
        <span className="block text-[11.5px] font-semibold text-sub">{label}</span>
        <span className="tabular block text-[17px] font-extrabold">{value}</span>
      </span>
    </motion.div>
  )
}
