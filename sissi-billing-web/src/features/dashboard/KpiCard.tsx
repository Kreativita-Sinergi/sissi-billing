import { motion } from 'motion/react'
import type { ReactNode } from 'react'
import { cn } from '@/lib/utils'

export type KpiTone = 'primary' | 'success' | 'info' | 'purple' | 'teal' | 'warning' | 'danger'

const tile: Record<KpiTone, string> = {
  primary: 'bg-peach text-primary',
  success: 'bg-success-light text-success',
  info: 'bg-info-light text-info',
  purple: 'bg-lilac text-purple',
  teal: 'bg-mint text-teal',
  warning: 'bg-warning-light text-warning-dark',
  danger: 'bg-danger-light text-danger',
}

/**
 * Kartu KPI (padanan KpiCard Flutter): ikon berwarna, label, angka besar,
 * keterangan satu baris, dan footer opsional (mis. bilah okupansi).
 * `highlight` = kartu utama bergradasi oranye brand.
 */
export function KpiCard({
  label,
  value,
  icon,
  caption,
  captionClass,
  tone = 'primary',
  highlight,
  footer,
  index = 0,
}: {
  label: ReactNode
  value: ReactNode
  icon: ReactNode
  caption?: ReactNode
  captionClass?: string
  tone?: KpiTone
  highlight?: boolean
  footer?: ReactNode
  index?: number
}) {
  return (
    <motion.div
      initial={{ opacity: 0, y: 12 }}
      animate={{ opacity: 1, y: 0 }}
      transition={{ duration: 0.32, delay: index * 0.06, ease: [0.33, 1, 0.68, 1] }}
      className={cn(
        'relative h-full overflow-hidden rounded-[var(--radius-card)] p-[18px]',
        highlight ? 'bg-gradient-to-br from-primary-dark to-primary-deep text-white shadow-[0_14px_32px_-16px_rgb(232_90_28/0.7)]' : 'border border-line bg-white shadow-[var(--shadow-card)]',
      )}
    >
      {highlight ? <div className="pointer-events-none absolute -top-10 -right-10 size-36 rounded-full bg-white/10" /> : null}
      <div className="flex items-center gap-3">
        <div className={cn('grid size-10 shrink-0 place-items-center rounded-xl [&_svg]:size-5', highlight ? 'bg-white/20 text-white' : tile[tone])}>{icon}</div>
        <p className={cn('min-w-0 flex-1 truncate text-[13px] font-semibold', highlight ? 'text-white/95' : 'text-sub')}>{label}</p>
      </div>
      <p className="tabular mt-3.5 truncate text-[26px] leading-tight font-extrabold tracking-[-0.02em]">{value}</p>
      {caption ? <p className={cn('mt-1 truncate text-[12.5px] font-semibold', captionClass ?? (highlight ? 'text-white/95' : 'text-sub'))}>{caption}</p> : null}
      {footer ? <div className="mt-2.5">{footer}</div> : null}
    </motion.div>
  )
}

/** Bilah progres beranimasi untuk footer KPI. */
export function KpiBar({ value, className, trackClass }: { value: number; className?: string; trackClass?: string }) {
  return (
    <div className={cn('h-1.5 overflow-hidden rounded-full', trackClass ?? 'bg-success-light')}>
      <motion.div
        className={cn('h-full rounded-full', className ?? 'bg-success')}
        initial={{ width: 0 }}
        animate={{ width: `${Math.round(Math.min(1, Math.max(0, value)) * 100)}%` }}
        transition={{ duration: 0.8, ease: [0.33, 1, 0.68, 1] }}
      />
    </div>
  )
}
