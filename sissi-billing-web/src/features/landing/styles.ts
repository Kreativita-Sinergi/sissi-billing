import { cn } from '@/lib/utils'

// Tautan bergaya tombol (Link/anchor) untuk halaman depan.
const base =
  'inline-flex shrink-0 items-center justify-center gap-2 whitespace-nowrap rounded-xl font-bold transition-all select-none active:scale-[0.98] focus-visible:outline-2 focus-visible:outline-offset-2 [&_svg]:size-4 [&_svg]:shrink-0'

const variants = {
  primary: 'bg-primary-dark text-white shadow-[0_8px_22px_-8px_rgb(241_112_44/0.75)] hover:bg-primary-deep focus-visible:outline-primary',
  dark: 'bg-charcoal text-white hover:bg-charcoal-deep focus-visible:outline-charcoal',
  outline: 'border border-line-strong bg-white text-ink hover:bg-surface-alt focus-visible:outline-primary',
  ghost: 'text-ink hover:bg-surface-alt focus-visible:outline-primary',
  glass: 'border border-white/25 bg-white/8 text-white backdrop-blur hover:bg-white/15 focus-visible:outline-white',
}

const sizes = {
  sm: 'h-9 px-3.5 text-[13.5px]',
  md: 'h-11 px-5 text-[14.5px]',
  lg: 'h-[52px] px-6 text-[15.5px]',
}

export function cta(variant: keyof typeof variants = 'primary', size: keyof typeof sizes = 'md', className?: string) {
  return cn(base, variants[variant], sizes[size], className)
}
