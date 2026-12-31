import { CheckCircle2 } from 'lucide-react'
import { AnimatePresence, motion } from 'motion/react'
import * as React from 'react'
import { Pill } from '@/components/ui/badges'
import { Tooltip } from '@/components/ui/misc'
import { statusLabel, statusTone } from '@/lib/labels'
import { cn } from '@/lib/utils'
import type { StationStatus } from '@/types/api'

export function StatusPill({ status, className }: { status: StationStatus; className?: string }) {
  return (
    <Pill tone={statusTone[status]} dot={status === 'running'} className={className}>
      {statusLabel[status]}
    </Pill>
  )
}

export function ConsoleChip({ type, dark }: { type: string; dark?: boolean }) {
  return (
    <span className={cn('inline-flex h-[22px] items-center rounded-md px-2 text-[11px] font-extrabold tracking-wide', dark ? 'bg-charcoal text-white' : 'bg-surface-alt text-sub')}>
      {type || '—'}
    </span>
  )
}

/** Cincin progres SVG (padanan ProgressRing di Flutter). */
export function ProgressRing({ value, size, stroke, color, track, children }: { value: number; size: number; stroke: number; color: string; track: string; children?: React.ReactNode }) {
  const r = (size - stroke) / 2
  const c = 2 * Math.PI * r
  const v = Math.min(1, Math.max(0, value))
  return (
    <div className="relative grid shrink-0 place-items-center" style={{ width: size, height: size }}>
      <svg width={size} height={size} className="absolute inset-0 -rotate-90">
        <circle cx={size / 2} cy={size / 2} r={r} fill="none" stroke={track} strokeWidth={stroke} />
        <circle
          cx={size / 2}
          cy={size / 2}
          r={r}
          fill="none"
          stroke={color}
          strokeWidth={stroke}
          strokeLinecap="round"
          strokeDasharray={c}
          strokeDashoffset={c * (1 - v)}
          style={{ transition: 'stroke-dashoffset 0.9s linear, stroke 0.3s' }}
        />
      </svg>
      <div className="relative flex flex-col items-center">{children}</div>
    </div>
  )
}

/** Tombol aksi kartu stasiun (tinggi 40, abu lembut; `primary` = oranye). */
export function ActBtn({
  label,
  icon,
  onClick,
  primary,
  tone,
  tooltip,
  disabled,
  shimmer,
  className,
}: {
  label?: React.ReactNode
  icon: React.ReactNode
  onClick?: () => void
  primary?: boolean
  tone?: 'success' | 'danger'
  tooltip?: string
  disabled?: boolean
  shimmer?: boolean
  className?: string
}) {
  const btn = (
    <button
      type="button"
      disabled={disabled || !onClick}
      onClick={(e) => {
        e.stopPropagation()
        onClick?.()
      }}
      aria-label={typeof label === 'string' ? label : tooltip}
      className={cn(
        'relative inline-flex h-10 min-w-0 items-center justify-center gap-1 overflow-hidden rounded-xl px-1.5 text-[13px] font-bold transition-all select-none active:scale-[0.97] disabled:pointer-events-none disabled:opacity-45 [&_svg]:size-4 [&_svg]:shrink-0',
        label == null && 'w-10 shrink-0 px-0',
        primary
          ? 'bg-primary-dark text-white shadow-[0_6px_14px_-6px_rgb(241_112_44/0.65)] hover:bg-primary-deep'
          : cn('bg-surface-alt hover:bg-line', tone === 'success' ? 'text-success' : tone === 'danger' ? 'text-danger' : 'text-ink'),
        className,
      )}
    >
      {icon}
      {label != null ? <span className="truncate">{label}</span> : null}
      {shimmer ? (
        <motion.span
          aria-hidden
          className="pointer-events-none absolute inset-y-0 w-1/2 bg-gradient-to-r from-transparent via-white/35 to-transparent"
          initial={{ left: '-60%' }}
          animate={{ left: '130%' }}
          transition={{ duration: 1.8, repeat: Infinity, repeatDelay: 0.6, ease: 'easeInOut' }}
        />
      ) : null}
    </button>
  )
  return tooltip ? <Tooltip content={tooltip}>{btn}</Tooltip> : btn
}

/** Kartu pilihan (paket / durasi / stasiun tujuan). */
export function ChoiceCard({ selected, onClick, title, subtitle, trailing, disabled }: { selected: boolean; onClick: () => void; title: React.ReactNode; subtitle: React.ReactNode; trailing?: React.ReactNode; disabled?: boolean }) {
  return (
    <button
      type="button"
      onClick={onClick}
      disabled={disabled}
      className={cn(
        'rounded-[14px] border p-3.5 text-left transition-all duration-200 disabled:opacity-50',
        selected ? 'border-primary bg-primary-light ring-1 ring-primary' : 'border-line bg-white hover:border-primary-soft hover:bg-peach/40',
      )}
    >
      <div className="flex items-start gap-2">
        <p className="min-w-0 flex-1 text-[14px] font-extrabold leading-snug">{title}</p>
        <AnimatePresence>
          {selected ? (
            <motion.span initial={{ scale: 0 }} animate={{ scale: 1 }} exit={{ scale: 0 }} transition={{ type: 'spring', stiffness: 500, damping: 22 }}>
              <CheckCircle2 className="size-[18px] text-primary" />
            </motion.span>
          ) : null}
        </AnimatePresence>
      </div>
      <p className="mt-1 text-[12.5px] text-sub">{subtitle}</p>
      {trailing != null ? <p className={cn('tabular mt-2 text-[15px] font-extrabold', selected ? 'text-primary-dark' : 'text-ink')}>{trailing}</p> : null}
    </button>
  )
}

/** Angka yang berganti dengan animasi geser kecil. */
export function TickValue({ value, className }: { value: string; className?: string }) {
  return (
    <span className={cn('relative inline-block overflow-hidden align-bottom', className)}>
      <AnimatePresence mode="popLayout" initial={false}>
        <motion.span key={value} className="inline-block" initial={{ y: '60%', opacity: 0 }} animate={{ y: 0, opacity: 1 }} exit={{ y: '-60%', opacity: 0 }} transition={{ duration: 0.22 }}>
          {value}
        </motion.span>
      </AnimatePresence>
    </span>
  )
}
