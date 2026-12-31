import { ArrowRight, CheckCircle2, CreditCard, Globe, Languages } from 'lucide-react'
import { motion, MotionConfig } from 'motion/react'
import { useEffect } from 'react'
import { Link } from 'react-router-dom'
import { usePublicConfig } from '@/api/publicConfig'
import { useDocumentMeta } from '@/hooks/useDocumentMeta'
import { trialDaysOf } from '@/lib/contact'
import { LandingFooter, LandingHeader } from './chrome'
import { HeroVisual } from './mocks'
import { Faq, FeaturesSection, FinalCta, Guide, HowItWorks, MoreFeaturesSection, PricingSection, ProblemSolution, Requirements, AppDownloads, WarnetSection } from './sections'
import { cta } from './styles'

const TITLE = 'Sissi Billing — Billing rental PlayStation & warnet dengan timer otomatis'
const description = (days: number) =>
  `Sistem billing rental PlayStation & warnet: timer otomatis di Android TV, layar kunci PC warnet, QR meja, booking online, F&B, member & poin, QRIS, shift & laporan. Gratis ${days} hari, tanpa kartu kredit.`

export function LandingPage() {
  const days = trialDaysOf(usePublicConfig().data)
  useDocumentMeta(TITLE, description(days))
  // Tautan #fitur dsb. menggulir halus hanya di halaman ini.
  useEffect(() => {
    const el = document.documentElement
    el.classList.add('scroll-smooth')
    return () => el.classList.remove('scroll-smooth')
  }, [])

  return (
    <MotionConfig reducedMotion="user">
      <div className="min-h-full overflow-x-clip bg-white">
        <a href="#konten" className="sr-only z-[60] rounded-lg bg-charcoal px-4 py-2 font-bold text-white focus:not-sr-only focus:fixed focus:top-3 focus:left-3">
          Lewati ke konten
        </a>
        <LandingHeader />
        <main id="konten">
          <Hero />
          <ProblemSolution />
          <FeaturesSection />
          <WarnetSection />
          <MoreFeaturesSection />
          <HowItWorks />
          <AppDownloads />
          <Guide />
          <Requirements />
          <PricingSection />
          <Faq />
          <FinalCta />
        </main>
        <LandingFooter />
      </div>
    </MotionConfig>
  )
}

const stagger = {
  hidden: {},
  show: { transition: { staggerChildren: 0.08, delayChildren: 0.05 } },
}
const item = {
  hidden: { opacity: 0, y: 18 },
  show: { opacity: 1, y: 0, transition: { duration: 0.5, ease: [0.22, 1, 0.36, 1] as const } },
}

function Hero() {
  const days = trialDaysOf(usePublicConfig().data)
  const points = [
    { icon: <CreditCard />, label: 'Tanpa kartu kredit' },
    { icon: <Globe />, label: 'Tanpa instal di PC kasir' },
    { icon: <Languages />, label: 'Bahasa Indonesia' },
  ]
  return (
    <section aria-labelledby="hero-title" className="relative overflow-hidden bg-charcoal-deep text-white">
      <div className="pointer-events-none absolute inset-0 bg-[radial-gradient(ellipse_at_15%_0%,rgb(241_112_44/0.28),transparent_55%),radial-gradient(ellipse_at_100%_100%,rgb(59_130_246/0.14),transparent_50%)]" />
      <div className="relative mx-auto grid max-w-[1200px] items-center gap-10 px-4 pt-12 pb-16 sm:px-6 lg:grid-cols-[1.05fr_1fr] lg:gap-12 lg:px-8 lg:pt-16 lg:pb-20">
        <motion.div variants={stagger} initial="hidden" animate="show">
          <motion.p variants={item} className="inline-flex items-center gap-2 rounded-full border border-white/15 bg-white/8 py-1.5 pr-3.5 pl-1.5 text-[12.5px] font-bold text-white/90">
            <span className="rounded-full bg-primary-dark px-2 py-0.5 text-[11.5px] font-extrabold text-white">Baru</span>
            Gratis {days} hari untuk rental PS & warnet
          </motion.p>
          <motion.h1 variants={item} id="hero-title" className="mt-5 text-[34px] leading-[1.12] font-extrabold tracking-tight sm:text-[46px] lg:text-[54px]">
            Billing rental PS & warnet yang <span className="bg-gradient-to-r from-[#FF9A5C] to-primary bg-clip-text text-transparent">jalan sendiri</span> di setiap TV dan PC.
          </motion.h1>
          <motion.p variants={item} className="mt-5 max-w-[560px] text-[16px] leading-relaxed text-white/75 sm:text-[17px]">
            Timer otomatis di Android TV, PC warnet yang terkunci sendiri saat waktu habis, pesan F&B dari TV atau QR meja, sampai laporan harian — semua dari satu web kasir yang bisa dibuka di PC, laptop, atau HP.
          </motion.p>
          <motion.div variants={item} className="mt-8 flex flex-col gap-3 sm:flex-row">
            <Link to="/daftar" className={cta('primary', 'lg')}>
              Coba gratis {days} hari <ArrowRight />
            </Link>
            <Link to="/masuk" className={cta('glass', 'lg')}>
              Masuk
            </Link>
          </motion.div>
          <motion.ul variants={item} className="mt-7 flex flex-wrap gap-x-5 gap-y-2 text-[13.5px] font-semibold text-white/70">
            {points.map((p) => (
              <li key={p.label} className="inline-flex items-center gap-1.5 [&_svg]:size-4 [&_svg]:text-primary">
                {p.icon}
                {p.label}
              </li>
            ))}
          </motion.ul>
        </motion.div>
        <motion.div initial={{ opacity: 0, scale: 0.97 }} animate={{ opacity: 1, scale: 1 }} transition={{ duration: 0.6, delay: 0.15 }}>
          <HeroVisual />
        </motion.div>
      </div>
      <HeroStrip />
    </section>
  )
}

/** Pita ringkas fitur di bawah hero. */
function HeroStrip() {
  const items = ['Timer otomatis di TV', 'Layar kunci PC warnet', 'Pesan F&B dari TV & QR meja', 'Booking online', 'Paket · argo · kombo', 'Member, saldo & poin', 'QRIS', 'Shift & laporan']
  return (
    <div className="relative border-t border-white/10 bg-white/[0.03]">
      <ul className="mx-auto flex max-w-[1200px] flex-wrap justify-center gap-x-6 gap-y-2 px-4 py-4 text-[13px] font-bold text-white/65 sm:px-6 lg:px-8">
        {items.map((t) => (
          <li key={t} className="inline-flex items-center gap-1.5">
            <CheckCircle2 className="size-3.5 text-primary" aria-hidden />
            {t}
          </li>
        ))}
      </ul>
    </div>
  )
}
