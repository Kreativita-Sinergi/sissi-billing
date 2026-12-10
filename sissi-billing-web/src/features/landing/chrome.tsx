import { useEffect, useState } from 'react'
import { Link } from 'react-router-dom'
import { SissiLogo } from '@/components/ui/logo'
import { useContactHref } from '@/api/publicConfig'
import { GUIDE_PDF } from '@/lib/download'
import { cn } from '@/lib/utils'
import { NAV_LINKS } from './content'
import { cta } from './styles'

export function LandingHeader() {
  const [scrolled, setScrolled] = useState(() => window.scrollY > 8)
  useEffect(() => {
    const on = () => setScrolled(window.scrollY > 8)
    window.addEventListener('scroll', on, { passive: true })
    return () => window.removeEventListener('scroll', on)
  }, [])

  return (
    <header className={cn('sticky top-0 z-50 border-b bg-white/90 backdrop-blur-md transition-shadow', scrolled ? 'border-line shadow-[0_6px_24px_-16px_rgb(41_46_49/0.35)]' : 'border-transparent')}>
      <div className="mx-auto flex h-16 max-w-[1200px] items-center gap-3 px-4 sm:px-6 lg:px-8">
        <Link to="/" className="shrink-0 rounded-lg" aria-label="Sissi Billing — beranda">
          <SissiLogo height={30} />
        </Link>
        <span className="hidden rounded-full bg-primary-light px-2 py-0.5 text-[11px] font-extrabold tracking-wide text-primary-dark sm:inline">BILLING</span>
        <nav aria-label="Bagian halaman" className="ml-6 hidden lg:block">
          <ul className="flex items-center gap-1">
            {NAV_LINKS.map((l) => (
              <li key={l.href}>
                <a href={l.href} className="rounded-lg px-3 py-2 text-[14px] font-semibold text-sub transition-colors hover:bg-surface-alt hover:text-ink">
                  {l.label}
                </a>
              </li>
            ))}
          </ul>
        </nav>
        <div className="ml-auto flex items-center gap-1.5 sm:gap-2">
          <Link to="/masuk" className={cta('ghost', 'sm', 'px-3')}>
            Masuk
          </Link>
          <Link to="/daftar" className={cta('primary', 'sm', 'px-3.5')}>
            Coba gratis
          </Link>
        </div>
      </div>
    </header>
  )
}

export function LandingFooter() {
  const contact = useContactHref()
  const year = new Date().getFullYear()
  return (
    <footer className="border-t border-line bg-page">
      <div className="mx-auto grid max-w-[1200px] gap-8 px-4 py-12 sm:px-6 md:grid-cols-[1.4fr_1fr_1fr] lg:px-8">
        <div>
          <SissiLogo height={30} />
          <p className="mt-3 max-w-[340px] text-[14px] leading-relaxed text-sub">Sistem billing rental PlayStation & warnet: monitor TV dan PC, sesi main, F&B, member, dan laporan dalam satu web kasir.</p>
        </div>
        <nav aria-label="Produk">
          <h2 className="text-[12px] font-extrabold tracking-[0.08em] text-muted uppercase">Produk</h2>
          <ul className="mt-3 space-y-2 text-[14px] font-semibold">
            {NAV_LINKS.map((l) => (
              <li key={l.href}>
                <a href={l.href} className="rounded text-ink hover:text-primary-dark">
                  {l.label}
                </a>
              </li>
            ))}
            <li>
              <a href={GUIDE_PDF.url} target="_blank" rel="noreferrer" className="rounded text-ink hover:text-primary-dark">
                Panduan (PDF)
              </a>
            </li>
          </ul>
        </nav>
        <nav aria-label="Akun">
          <h2 className="text-[12px] font-extrabold tracking-[0.08em] text-muted uppercase">Akun</h2>
          <ul className="mt-3 space-y-2 text-[14px] font-semibold">
            <li>
              <Link to="/daftar" className="rounded text-ink hover:text-primary-dark">
                Daftar gratis
              </Link>
            </li>
            <li>
              <Link to="/masuk" className="rounded text-ink hover:text-primary-dark">
                Masuk
              </Link>
            </li>
            {contact ? (
              <li>
                <a href={contact} target="_blank" rel="noreferrer" className="rounded text-ink hover:text-primary-dark">
                  Hubungi kami
                </a>
              </li>
            ) : null}
          </ul>
        </nav>
      </div>
      <div className="border-t border-line">
        <p className="mx-auto max-w-[1200px] px-4 py-5 text-[13px] text-muted sm:px-6 lg:px-8">© {year} Sissi Kreatif Teknologi. Semua hak dilindungi.</p>
      </div>
    </footer>
  )
}
