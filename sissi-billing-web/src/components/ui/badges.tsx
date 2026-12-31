import * as React from 'react'
import { cn } from '@/lib/utils'

export type Tone = 'primary' | 'success' | 'warning' | 'danger' | 'info' | 'purple' | 'teal' | 'neutral' | 'dark'

const tones: Record<Tone, string> = {
  primary: 'bg-primary-light text-primary-dark',
  success: 'bg-success-light text-success',
  warning: 'bg-warning-light text-warning-dark',
  danger: 'bg-danger-light text-danger',
  info: 'bg-info-light text-info',
  purple: 'bg-lilac text-purple',
  teal: 'bg-mint text-teal',
  neutral: 'bg-surface-alt text-sub',
  dark: 'bg-charcoal text-white',
}

/** Label kecil berwarna (padanan Pill di Flutter). */
export function Pill({ tone = 'neutral', dot, icon, className, children }: { tone?: Tone; dot?: boolean; icon?: React.ReactNode; className?: string; children: React.ReactNode }) {
  return (
    <span className={cn('inline-flex items-center gap-1.5 rounded-full px-2.5 py-0.5 text-[12px] font-bold whitespace-nowrap [&_svg]:size-3.5', tones[tone], className)}>
      {dot ? <span className="size-1.5 animate-pulse-soft rounded-full bg-current" /> : null}
      {icon}
      {children}
    </span>
  )
}

/** Kotak ikon berwarna lembut. */
export function IconTile({ tone = 'primary', className, children }: { tone?: Tone; className?: string; children: React.ReactNode }) {
  return <div className={cn('grid size-10 shrink-0 place-items-center rounded-xl [&_svg]:size-5', tones[tone], className)}>{children}</div>
}
