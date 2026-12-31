import { motion } from 'motion/react'
import type { ReactNode } from 'react'
import { cn } from '@/lib/utils'

/** KPI utama bergradasi oranye (padanan KpiCard highlight di Flutter). */
export function KpiHighlight({ label, value, hint, icon, className }: { label: ReactNode; value: ReactNode; hint?: ReactNode; icon?: ReactNode; className?: string }) {
  return (
    <div className={cn('relative overflow-hidden rounded-[var(--radius-card)] bg-gradient-to-br from-primary-dark to-primary-deep p-4 text-white shadow-[0_12px_28px_-14px_rgb(241_112_44/0.8)]', className)}>
      <div className="pointer-events-none absolute -top-8 -right-6 size-28 rounded-full bg-white/10" />
      <div className="pointer-events-none absolute -right-2 -bottom-10 size-20 rounded-full bg-white/10" />
      <div className="relative flex items-center gap-3">
        {icon ? <div className="grid size-10 shrink-0 place-items-center rounded-xl bg-white/20 [&_svg]:size-5">{icon}</div> : null}
        <div className="min-w-0">
          <p className="truncate text-[12.5px] font-semibold text-white/95">{label}</p>
          <motion.p key={String(value)} initial={{ opacity: 0.4, y: 3 }} animate={{ opacity: 1, y: 0 }} className="tabular truncate text-[20px] leading-tight font-extrabold">
            {value}
          </motion.p>
        </div>
      </div>
      {hint ? <p className="relative mt-2 truncate text-[12.5px] text-white/95">{hint}</p> : null}
    </div>
  )
}
