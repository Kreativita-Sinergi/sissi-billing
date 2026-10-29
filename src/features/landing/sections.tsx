import { ArrowRight, BarChart3, BellRing, BookOpen, Check, CheckCircle2, ChevronDown, Download, ExternalLink, Gamepad2, Globe, Laptop, Lock, MonitorPlay, Settings2, Timer, Tv, Usb, UserPlus, Wifi, XCircle } from 'lucide-react'
import { motion } from 'motion/react'
import type { ReactNode } from 'react'
import { Link } from 'react-router-dom'
import { useContactHref, usePublicConfig } from '@/api/publicConfig'
import { trialDaysOf } from '@/lib/contact'
import { GUIDE_PDF, TV_APK } from '@/lib/download'
import { cn } from '@/lib/utils'
import { faqs, GUIDE_STAGES, PROBLEMS, SMALL_FEATURES, SOLUTIONS } from './content'
import { PairCodeMock, StartSessionMock, TimeUpMock, TvCountdownMock, TvOrderMock } from './mocks'
import { cta } from './styles'

const ease = [0.22, 1, 0.36, 1] as const

/** Muncul pelan saat digulir ke layar (sekali saja). */
function Reveal({ children, className, delay = 0 }: { children: ReactNode; className?: string; delay?: number }) {
  return (
    <motion.div className={className} initial={{ opacity: 0, y: 22 }} whileInView={{ opacity: 1, y: 0 }} viewport={{ once: true, margin: '0px 0px -60px 0px' }} transition={{ duration: 0.55, delay, ease }}>
      {children}
    </motion.div>
  )
}

function Section({ id, labelledBy, className, children }: { id?: string; labelledBy: string; className?: string; children: ReactNode }) {
  return (
    <section id={id} aria-labelledby={labelledBy} className={cn('scroll-mt-20 py-16 sm:py-20 lg:py-24', className)}>
      <div className="mx-auto max-w-[1200px] px-4 sm:px-6 lg:px-8">{children}</div>
    </section>
  )
}

function Heading({ id, eyebrow, title, lead, center = true }: { id: string; eyebrow: string; title: ReactNode; lead?: string; center?: boolean }) {
  return (
    <Reveal className={cn('max-w-[720px]', center && 'mx-auto text-center')}>
      <p className="text-[13px] font-extrabold tracking-[0.08em] text-primary uppercase">{eyebrow}</p>
      <h2 id={id} className="mt-2.5 text-[28px] leading-[1.18] font-extrabold tracking-tight text-ink sm:text-[36px]">
        {title}
      </h2>
      {lead ? <p className="mt-4 text-[16px] leading-relaxed text-sub">{lead}</p> : null}
    </Reveal>
  )
}

export function ProblemSolution() {
  return (
    <Section labelledBy="masalah-title" className="bg-page">
      <Heading id="masalah-title" eyebrow="Kenapa Sissi Billing" title="Rental ramai, tapi uangnya bocor di menit-menit kecil?" lead="Masalah yang sering muncul di rental PlayStation — dan bagaimana Sissi Billing membereskannya otomatis." />
      <div className="mt-12 grid gap-5 lg:grid-cols-2">
        <Reveal>
          <div className="h-full rounded-[22px] border border-line bg-white p-6 sm:p-7">
            <h3 className="flex items-center gap-2.5 text-[17px] font-extrabold text-ink">
              <span className="grid size-9 place-items-center rounded-xl bg-danger-light text-danger">
                <XCircle className="size-5" aria-hidden />
              </span>
              Tanpa sistem billing
            </h3>
            <ul className="mt-5 space-y-3.5">
              {PROBLEMS.map((p) => (
                <li key={p} className="flex gap-3 text-[15px] leading-relaxed text-sub">
                  <XCircle className="mt-0.5 size-[18px] shrink-0 text-danger/70" aria-hidden />
                  {p}
                </li>
              ))}
            </ul>
          </div>
        </Reveal>
        <Reveal delay={0.08}>
          <div className="relative h-full overflow-hidden rounded-[22px] bg-charcoal p-6 text-white sm:p-7">
            <div className="pointer-events-none absolute -top-24 -right-24 size-72 rounded-full bg-primary/30 blur-3xl" />
            <h3 className="relative flex items-center gap-2.5 text-[17px] font-extrabold">
              <span className="grid size-9 place-items-center rounded-xl bg-primary text-white">
                <CheckCircle2 className="size-5" aria-hidden />
              </span>
              Dengan Sissi Billing
            </h3>
            <ul className="relative mt-5 space-y-3.5">
              {SOLUTIONS.map((p) => (
                <li key={p} className="flex gap-3 text-[15px] leading-relaxed text-white/85">
                  <CheckCircle2 className="mt-0.5 size-[18px] shrink-0 text-primary" aria-hidden />
                  {p}
                </li>
              ))}
            </ul>
          </div>
        </Reveal>
      </div>
    </Section>
  )
}

function BigFeature({ icon, title, text, children, delay }: { icon: ReactNode; title: string; text: string; children: ReactNode; delay: number }) {
  return (
    <Reveal delay={delay} className="h-full">
      <article className="flex h-full flex-col rounded-[22px] border border-line bg-white p-5 shadow-[var(--shadow-card)] transition-transform duration-300 hover:-translate-y-1 sm:p-6">
        <div className="rounded-2xl bg-gradient-to-br from-peach to-surface-alt px-4 py-6">{children}</div>
        <div className="mt-5 flex items-center gap-2.5">
          <span className="grid size-9 shrink-0 place-items-center rounded-xl bg-peach text-primary [&_svg]:size-[18px]">{icon}</span>
          <h3 className="text-[17px] font-extrabold text-ink">{title}</h3>
        </div>
        <p className="mt-2.5 text-[14.5px] leading-relaxed text-sub">{text}</p>
      </article>
    </Reveal>
  )
}

export function FeaturesSection() {
  return (
    <Section id="fitur" labelledBy="fitur-title">
      <Heading id="fitur-title" eyebrow="Fitur" title="Semua yang dibutuhkan rental PS, dalam satu sistem" lead="Dari TV di meja pemain sampai laporan di HP pemilik — tersambung real-time." />
      <div className="mt-12 grid gap-5 md:grid-cols-2 lg:grid-cols-3">
        <BigFeature delay={0} icon={<Timer />} title="Timer otomatis di Android TV" text="Sesi dimulai dari kasir, TV langsung menghitung. Peringatan beberapa menit sebelum habis tampil di pojok layar game.">
          <TvCountdownMock />
        </BigFeature>
        <BigFeature delay={0.06} icon={<Lock />} title="Layar Waktu Habis di atas game" text="Begitu waktu habis, sesi berhenti dan layar Waktu Habis menutup game. Tagihan siap dibayar di kasir.">
          <TimeUpMock />
        </BigFeature>
        <BigFeature delay={0.12} icon={<BellRing />} title="Panggil kasir & pesan F&B dari TV" text="Pemain memesan makanan, minta tambah waktu, atau memanggil kasir dari TV. Kasir menyetujui satu klik — langsung masuk tagihan.">
          <TvOrderMock />
        </BigFeature>
      </div>
      <div className="mt-5 grid gap-5 sm:grid-cols-2 lg:grid-cols-3">
        {SMALL_FEATURES.map((f, i) => (
          <Reveal key={f.title} delay={(i % 3) * 0.06} className="h-full">
            <article className="group h-full rounded-[22px] border border-line bg-white p-5 transition-colors hover:border-primary-soft hover:bg-primary-light/40 sm:p-6">
              <span className="grid size-10 place-items-center rounded-xl bg-peach text-primary transition-colors group-hover:bg-primary group-hover:text-white [&_svg]:size-5">{f.icon}</span>
              <h3 className="mt-4 text-[16px] font-extrabold text-ink">{f.title}</h3>
              <p className="mt-2 text-[14.5px] leading-relaxed text-sub">{f.text}</p>
            </article>
          </Reveal>
        ))}
      </div>
    </Section>
  )
}

export function HowItWorks() {
  const steps: { icon: ReactNode; title: string; text: ReactNode; visual: ReactNode }[] = [
    {
      icon: <UserPlus />,
      title: 'Daftar',
      text: 'Isi nama rental dan akun pemilik. Tarif dan paket awal langsung kami siapkan — tinggal tambah stasiun.',
      visual: (
        <div className="mx-auto w-full max-w-[260px] space-y-1.5 rounded-xl border border-line bg-white p-3 shadow-sm" aria-hidden>
          {['Nama rental', 'Email', 'No. HP (WhatsApp)'].map((l) => (
            <div key={l} className="rounded-md border border-line px-2.5 py-1.5 text-[11px] font-semibold text-muted">
              {l}
            </div>
          ))}
          <div className="rounded-md bg-primary py-1.5 text-center text-[11.5px] font-extrabold text-white">Daftar gratis</div>
        </div>
      ),
    },
    {
      icon: <Tv />,
      title: 'Pasang aplikasi TV',
      text: (
        <>
          <a href="#aplikasi-tv" className="font-bold text-primary hover:underline">Unduh aplikasi Sissi TV</a> dan pasang di Android TV. Kode 6 digit tampil di layar — masukkan di menu <b className="font-bold text-ink">Perangkat TV</b>.
        </>
      ),
      visual: <PairCodeMock />,
    },
    {
      icon: <MonitorPlay />,
      title: 'Mulai sesi dari Monitor',
      text: 'Pilih stasiun, pilih paket atau argo, lalu tekan Mulai. TV langsung menghitung waktunya.',
      visual: <StartSessionMock />,
    },
  ]
  return (
    <Section id="cara-kerja" labelledBy="cara-title" className="bg-page">
      <Heading id="cara-title" eyebrow="Cara kerja" title="Siap dipakai dalam tiga langkah" />
      <ol className="mt-12 grid gap-5 lg:grid-cols-3">
        {steps.map((s, i) => (
          <li key={s.title} className="h-full">
            <Reveal delay={i * 0.08} className="h-full">
              <div className="relative flex h-full flex-col rounded-[22px] border border-line bg-white p-6">
                <div className="flex items-center gap-3">
                  <span className="tabular grid size-10 place-items-center rounded-full bg-primary text-[16px] font-extrabold text-white" aria-hidden>
                    {i + 1}
                  </span>
                  <h3 className="text-[17px] font-extrabold text-ink">
                    <span className="sr-only">Langkah {i + 1}: </span>
                    {s.title}
                  </h3>
                  <span className="ml-auto text-primary/70 [&_svg]:size-5" aria-hidden>
                    {s.icon}
                  </span>
                </div>
                <p className="mt-3 flex-1 text-[14.5px] leading-relaxed text-sub">{s.text}</p>
                <div className="mt-5 flex min-h-[190px] items-center rounded-2xl bg-surface-alt/70 px-3 py-5">{s.visual}</div>
              </div>
            </Reveal>
          </li>
        ))}
      </ol>
    </Section>
  )
}

export function TvAppDownload() {
  const ways = [
    { icon: <Globe />, title: 'Langsung dari TV', text: <>Buka browser atau aplikasi <b className="font-bold text-ink">Downloader</b> di TV, ketik <code className="rounded bg-surface-alt px-1.5 py-0.5 font-bold text-ink">{TV_APK.shortUrl}</code>, lalu pasang.</> },
    { icon: <Usb />, title: 'Lewat flashdisk', text: 'Unduh di PC/HP, salin APK ke flashdisk, colok ke TV, lalu buka dari File Manager.' },
    { icon: <Lock />, title: 'Izinkan sumber tak dikenal', text: 'Saat pertama memasang, TV meminta izin memasang aplikasi dari luar Play Store — pilih Izinkan.' },
  ]
  return (
    <Section id="aplikasi-tv" labelledBy="tv-title" className="bg-charcoal-deep">
      <div className="grid items-center gap-10 lg:grid-cols-[1.1fr_1fr]">
        <Reveal>
          <p className="text-[13px] font-extrabold tracking-[0.12em] text-primary uppercase">Aplikasi TV</p>
          <h2 id="tv-title" className="mt-3 text-[30px] leading-tight font-extrabold tracking-tight text-white sm:text-[36px]">Unduh Sissi Billing TV</h2>
          <p className="mt-3 max-w-xl text-[15.5px] leading-relaxed text-white/75">
            Pasang di setiap Android TV atau TV box. Setelah dibuka, TV langsung tersambung ke server dan menampilkan kode untuk dipasangkan ke stasiun.
          </p>
          <div className="mt-7 flex flex-wrap items-center gap-3">
            <a href={TV_APK.url} download className={cta('primary', 'lg')}>
              <Download /> Unduh APK ({TV_APK.size})
            </a>
            <span className="text-[13px] font-semibold text-white/60">
              Versi {TV_APK.version} · {TV_APK.minAndroid} ke atas
            </span>
          </div>
          <p className="mt-4 text-[13px] text-white/55">
            Alamat pendek untuk diketik di TV: <span className="font-bold text-white">{TV_APK.shortUrl}</span>
          </p>
        </Reveal>
        <ol className="grid gap-3">
          {ways.map((w, i) => (
            <li key={w.title}>
              <Reveal delay={i * 0.07}>
                <div className="flex gap-4 rounded-[20px] bg-white p-5">
                  <span className="grid size-11 shrink-0 place-items-center rounded-2xl bg-peach text-primary [&_svg]:size-5" aria-hidden>
                    {w.icon}
                  </span>
                  <div className="min-w-0">
                    <h3 className="text-[15.5px] font-extrabold text-ink">{w.title}</h3>
                    <p className="mt-1 text-[14px] leading-relaxed text-sub">{w.text}</p>
                  </div>
                </div>
              </Reveal>
            </li>
          ))}
        </ol>
      </div>
    </Section>
  )
}

const GUIDE_ICONS = [<Settings2 key="persiapan" />, <Tv key="tv" />, <MonitorPlay key="harian" />, <BarChart3 key="laporan" />]

/** Cara pakai ringkas per tahap + panduan lengkap (PDF). */
export function Guide() {
  return (
    <Section id="panduan" labelledBy="panduan-title" className="bg-page">
      <Heading id="panduan-title" eyebrow="Panduan" title="Cara pakai Sissi Billing" lead="Dari daftar sampai tutup kas — ini urutan kerjanya. Panduan lengkap dengan gambar tersedia dalam PDF." />
      <div className="mt-12 grid items-start gap-5 lg:grid-cols-[1fr_330px]">
        <ol className="grid gap-5 sm:grid-cols-2">
          {GUIDE_STAGES.map((stage, i) => (
            <li key={stage.title} className="h-full">
              <Reveal delay={i * 0.06} className="h-full">
                <div className="h-full rounded-[22px] border border-line bg-white p-6">
                  <div className="flex items-center gap-3">
                    <span className="grid size-11 shrink-0 place-items-center rounded-2xl bg-peach text-primary [&_svg]:size-5" aria-hidden>
                      {GUIDE_ICONS[i]}
                    </span>
                    <div className="min-w-0">
                      <p className="text-[12px] font-extrabold tracking-[0.08em] text-muted uppercase">Tahap {i + 1}</p>
                      <h3 className="text-[17px] font-extrabold text-ink">{stage.title}</h3>
                    </div>
                  </div>
                  <ol className="mt-4 space-y-2.5">
                    {stage.steps.map((step, n) => (
                      <li key={n} className="flex gap-3 text-[14.5px] leading-relaxed text-sub">
                        <span className="tabular mt-0.5 grid size-6 shrink-0 place-items-center rounded-full bg-surface-alt text-[12px] font-extrabold text-ink" aria-hidden>
                          {n + 1}
                        </span>
                        <span className="min-w-0">{step}</span>
                      </li>
                    ))}
                  </ol>
                </div>
              </Reveal>
            </li>
          ))}
        </ol>
        <Reveal className="order-first lg:order-none lg:sticky lg:top-24">
          <div className="relative overflow-hidden rounded-[22px] bg-charcoal-deep p-6 text-white">
            <div className="pointer-events-none absolute -top-16 -right-16 size-56 rounded-full bg-[radial-gradient(circle,rgb(241_112_44/0.45),transparent_65%)]" />
            <span className="relative grid size-12 place-items-center rounded-2xl bg-primary text-white [&_svg]:size-6" aria-hidden>
              <BookOpen />
            </span>
            <h3 className="relative mt-4 text-[20px] leading-snug font-extrabold">Panduan lengkap (PDF)</h3>
            <p className="relative mt-1.5 text-[13.5px] font-semibold text-white/60">
              {GUIDE_PDF.pages} halaman · {GUIDE_PDF.size} · Bahasa Indonesia
            </p>
            <ul className="relative mt-4 space-y-1.5 text-[14px] text-white/80">
              {['Daftar & persiapan rental', 'Memasang & memasangkan TV', 'Kerja harian kasir', 'Laporan, member & booking', 'Tips & jika ada masalah'].map((t) => (
                <li key={t} className="flex items-center gap-2">
                  <Check className="size-4 shrink-0 text-primary" aria-hidden />
                  {t}
                </li>
              ))}
            </ul>
            <div className="relative mt-6 grid gap-2.5">
              <a href={GUIDE_PDF.url} download className={cta('primary', 'md', 'w-full')}>
                <Download /> Unduh panduan
              </a>
              <a href={GUIDE_PDF.url} target="_blank" rel="noreferrer" className={cta('glass', 'md', 'w-full')}>
                <ExternalLink /> Baca di browser
              </a>
            </div>
            <p className="relative mt-4 text-[12.5px] text-white/50">
              Alamat pendek: <span className="font-bold text-white/80">{GUIDE_PDF.shortUrl}</span>
            </p>
          </div>
        </Reveal>
      </div>
    </Section>
  )
}

export function Requirements() {
  const items = [
    { icon: <Tv />, title: 'Android TV atau TV box Android', text: 'Satu untuk setiap stasiun. PlayStation tetap tersambung lewat HDMI — tidak perlu dimodifikasi.' },
    { icon: <Wifi />, title: 'Koneksi internet', text: 'Wi-Fi rental yang biasa dipakai sudah cukup untuk TV dan kasir.' },
    { icon: <Laptop />, title: 'PC, laptop, atau HP kasir', text: 'Cukup browser seperti Chrome atau Edge. Bisa juga dipasang sebagai aplikasi di Windows.' },
  ]
  return (
    <Section labelledBy="butuh-title">
      <div className="grid items-center gap-10 lg:grid-cols-[1fr_1.4fr]">
        <Heading id="butuh-title" eyebrow="Yang Anda butuhkan" title="Pakai perangkat yang sudah ada" lead="Tidak ada server yang perlu dipasang di rental. Sissi Billing berjalan online." center={false} />
        <div className="grid gap-4 sm:grid-cols-3 lg:grid-cols-1">
          {items.map((it, i) => (
            <Reveal key={it.title} delay={i * 0.07}>
              <div className="flex h-full gap-4 rounded-[20px] border border-line bg-white p-5 sm:flex-col lg:flex-row lg:items-center">
                <span className="grid size-12 shrink-0 place-items-center rounded-2xl bg-charcoal text-primary [&_svg]:size-6" aria-hidden>
                  {it.icon}
                </span>
                <div>
                  <h3 className="text-[16px] font-extrabold text-ink">{it.title}</h3>
                  <p className="mt-1 text-[14.5px] leading-relaxed text-sub">{it.text}</p>
                </div>
              </div>
            </Reveal>
          ))}
        </div>
      </div>
    </Section>
  )
}

export function PricingSection() {
  const config = usePublicConfig().data
  const contact = useContactHref()
  const days = trialDaysOf(config)
  const pricingNote = config?.show_pricing ? config.pricing_note.trim() : ''
  const included = ['Semua fitur terbuka selama masa coba', 'Tarif & paket awal sudah disiapkan', 'Akun pemilik dan kasir', 'Tanpa kartu kredit — cukup email dan no. HP']
  return (
    <Section id="harga" labelledBy="harga-title" className="bg-page">
      <Heading id="harga-title" eyebrow="Harga" title="Coba dulu, putuskan kemudian" />
      <Reveal className="mx-auto mt-12 max-w-[960px]">
        <div className="grid overflow-hidden rounded-[26px] border border-line bg-white shadow-[var(--shadow-card)] md:grid-cols-[1.25fr_1fr]">
          <div className="relative overflow-hidden bg-charcoal-deep p-7 text-white sm:p-9">
            <div className="pointer-events-none absolute -bottom-28 -left-16 size-80 rounded-full bg-primary/35 blur-3xl" />
            <p className="relative inline-block rounded-full bg-primary px-3 py-1 text-[12px] font-extrabold">Masa coba</p>
            <p className="relative mt-4 text-[40px] leading-none font-extrabold tracking-tight sm:text-[48px]">Gratis {days} hari</p>
            <p className="relative mt-2 text-[15px] font-semibold text-white/75">tanpa kartu kredit</p>
            <ul className="relative mt-6 space-y-2.5">
              {included.map((t) => (
                <li key={t} className="flex gap-2.5 text-[14.5px] text-white/85">
                  <Check className="mt-0.5 size-[18px] shrink-0 text-primary" aria-hidden />
                  {t}
                </li>
              ))}
            </ul>
            <Link to="/daftar" className={cta('primary', 'lg', 'relative mt-8 w-full sm:w-auto')}>
              Coba gratis {days} hari <ArrowRight />
            </Link>
          </div>
          <div className="flex flex-col justify-center p-7 sm:p-9">
            <h3 className="text-[19px] font-extrabold text-ink">Setelah masa coba</h3>
            {pricingNote ? (
              <p className="mt-2.5 rounded-xl border border-primary-soft bg-peach px-4 py-3 text-[15px] leading-relaxed font-semibold whitespace-pre-line text-primary-dark" data-testid="pricing-note">
                {pricingNote}
              </p>
            ) : null}
            <p className="mt-2.5 text-[15px] leading-relaxed text-sub">
              {pricingNote ? 'Hubungi kami untuk detail paket yang sesuai dengan rental Anda.' : 'Hubungi kami untuk harga langganan yang sesuai dengan rental Anda.'} Selama masa coba, semua fitur bisa dipakai penuh.
            </p>
            {contact ? (
              <a href={contact} target="_blank" rel="noreferrer" className={cta('outline', 'md', 'mt-6 self-start')}>
                Hubungi kami <ArrowRight />
              </a>
            ) : (
              <p className="mt-6 rounded-xl bg-surface-alt px-4 py-3 text-[13.5px] font-semibold text-sub">Sisa masa coba selalu terlihat di bagian atas aplikasi, jadi Anda tahu kapan perlu memutuskan.</p>
            )}
          </div>
        </div>
      </Reveal>
    </Section>
  )
}

export function Faq() {
  const days = trialDaysOf(usePublicConfig().data)
  return (
    <Section id="faq" labelledBy="faq-title">
      <Heading id="faq-title" eyebrow="FAQ" title="Pertanyaan yang sering diajukan" />
      <div className="mx-auto mt-10 max-w-[820px] space-y-3">
        {faqs(days).map((f, i) => (
          <Reveal key={f.q} delay={Math.min(i, 4) * 0.04}>
            <details className="group rounded-2xl border border-line bg-white transition-colors open:border-primary-soft open:bg-primary-light/30">
              <summary className="flex cursor-pointer list-none items-center gap-4 rounded-2xl px-5 py-4 text-[15.5px] font-extrabold text-ink marker:hidden [&::-webkit-details-marker]:hidden">
                <span className="flex-1">{f.q}</span>
                <span className="grid size-7 shrink-0 place-items-center rounded-full bg-surface-alt text-sub transition-transform duration-300 group-open:rotate-180 group-open:bg-primary group-open:text-white">
                  <ChevronDown className="size-4" aria-hidden />
                </span>
              </summary>
              <p className="px-5 pb-5 text-[15px] leading-relaxed text-sub">{f.a}</p>
            </details>
          </Reveal>
        ))}
      </div>
    </Section>
  )
}

export function FinalCta() {
  const days = trialDaysOf(usePublicConfig().data)
  return (
    <section aria-labelledby="cta-title" className="px-4 pb-16 sm:px-6 sm:pb-20 lg:px-8">
      <Reveal className="relative mx-auto max-w-[1200px] overflow-hidden rounded-[28px] bg-primary px-6 py-12 text-center text-white sm:px-10 sm:py-14">
        <div className="pointer-events-none absolute inset-0 bg-[radial-gradient(circle_at_10%_10%,rgb(255_255_255/0.22),transparent_40%),radial-gradient(circle_at_90%_90%,rgb(41_46_49/0.35),transparent_45%)]" />
        <div aria-hidden className="pointer-events-none absolute inset-0 overflow-hidden text-white/15">
          <Gamepad2 className="absolute top-6 left-[8%] size-12 rotate-12" />
          <Tv className="absolute right-[7%] bottom-6 size-12 -rotate-12" />
        </div>
        <h2 id="cta-title" className="relative text-[28px] leading-tight font-extrabold tracking-tight sm:text-[38px]">
          Siap merapikan rental Anda?
        </h2>
        <p className="relative mx-auto mt-3 max-w-[560px] text-[16px] leading-relaxed text-white/90">Daftar sekarang, tambahkan stasiun pertama, dan lihat timer berjalan di TV hari ini juga.</p>
        <div className="relative mt-8 flex flex-col justify-center gap-3 sm:flex-row">
          <Link to="/daftar" className={cta('dark', 'lg')}>
            Coba gratis {days} hari <ArrowRight />
          </Link>
          <Link to="/masuk" className={cta('glass', 'lg', 'border-white/40 bg-white/15')}>
            Sudah punya akun? Masuk
          </Link>
        </div>
      </Reveal>
    </section>
  )
}
