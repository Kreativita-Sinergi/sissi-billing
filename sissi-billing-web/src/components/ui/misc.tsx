import * as RS from '@radix-ui/react-switch'
import * as RT from '@radix-ui/react-tooltip'
import * as React from 'react'
import { cn } from '@/lib/utils'

export function Switch({ checked, onCheckedChange, disabled }: { checked: boolean; onCheckedChange: (v: boolean) => void; disabled?: boolean }) {
  return (
    <RS.Root
      checked={checked}
      onCheckedChange={onCheckedChange}
      disabled={disabled}
      className="relative h-6 w-11 shrink-0 rounded-full bg-line-strong transition-colors data-[state=checked]:bg-primary disabled:opacity-50"
    >
      <RS.Thumb className="block size-5 translate-x-0.5 rounded-full bg-white shadow transition-transform data-[state=checked]:translate-x-[22px]" />
    </RS.Root>
  )
}

/** Pilihan tersegmen (mis. Kartu / Ringkas). */
export function Segmented<T extends string>({ value, onChange, options, className }: { value: T; onChange: (v: T) => void; options: { value: T; label: React.ReactNode; icon?: React.ReactNode }[]; className?: string }) {
  return (
    <div className={cn('inline-flex rounded-xl bg-surface-alt p-1', className)}>
      {options.map((o) => (
        <button
          key={o.value}
          type="button"
          onClick={() => onChange(o.value)}
          className={cn(
            'inline-flex items-center gap-1.5 rounded-lg px-3 py-1.5 text-[13px] font-bold transition-all [&_svg]:size-4',
            value === o.value ? 'bg-white text-ink shadow-sm' : 'text-sub hover:text-ink',
          )}
        >
          {o.icon}
          {o.label}
        </button>
      ))}
    </div>
  )
}

/** Chip pilihan (filter / pilihan tunggal). Meneruskan ref & props, jadi bisa jadi trigger Radix (`asChild`). */
export const Chip = React.forwardRef<HTMLButtonElement, React.ButtonHTMLAttributes<HTMLButtonElement> & { selected?: boolean }>(function Chip({ selected, children, className, ...props }, ref) {
  return (
    <button
      ref={ref}
      type="button"
      {...props}
      className={cn(
        'inline-flex items-center gap-1.5 rounded-full border px-3.5 py-1.5 text-[13px] font-bold transition-all disabled:opacity-40 [&_svg]:size-4',
        selected ? 'border-charcoal bg-charcoal text-white' : 'border-line-strong bg-white text-ink hover:border-primary hover:text-primary-dark',
        className,
      )}
    >
      {children}
    </button>
  )
})

export function Tooltip({ content, children }: { content: React.ReactNode; children: React.ReactNode }) {
  return (
    <RT.Root delayDuration={250}>
      <RT.Trigger asChild>{children}</RT.Trigger>
      <RT.Portal>
        <RT.Content sideOffset={6} className="z-[60] rounded-lg bg-charcoal px-2.5 py-1.5 text-[12.5px] font-semibold text-white shadow-lg">
          {content}
          <RT.Arrow className="fill-charcoal" />
        </RT.Content>
      </RT.Portal>
    </RT.Root>
  )
}

/** Ubin angka ringkas (KPI). */
export function StatCard({ label, value, hint, icon, tone = 'bg-peach text-primary', className, progress }: { label: React.ReactNode; value: React.ReactNode; hint?: React.ReactNode; icon?: React.ReactNode; tone?: string; className?: string; progress?: number }) {
  return (
    <div className={cn('rounded-[var(--radius-card)] border border-line bg-white p-4 shadow-[var(--shadow-card)]', className)}>
      <div className="flex items-center gap-3">
        {icon ? <div className={cn('grid size-10 shrink-0 place-items-center rounded-xl [&_svg]:size-5', tone)}>{icon}</div> : null}
        <div className="min-w-0">
          <p className="truncate text-[12.5px] font-semibold text-sub">{label}</p>
          <p className="tabular truncate text-[20px] font-extrabold leading-tight">{value}</p>
        </div>
      </div>
      {progress != null ? (
        <div className="mt-3 h-1.5 overflow-hidden rounded-full bg-surface-alt">
          <div className="h-full rounded-full bg-primary transition-all" style={{ width: `${Math.round(Math.min(1, Math.max(0, progress)) * 100)}%` }} />
        </div>
      ) : null}
      {hint ? <p className="mt-2 text-[12.5px] text-sub">{hint}</p> : null}
    </div>
  )
}

/** Judul halaman + subjudul + aksi kanan. */
export function PageHeader({ title, subtitle, actions }: { title: React.ReactNode; subtitle?: React.ReactNode; actions?: React.ReactNode }) {
  return (
    <div className="mb-6 flex flex-wrap items-end justify-between gap-4">
      <div className="min-w-0">
        <h1 className="text-[26px] font-extrabold tracking-tight">{title}</h1>
        {subtitle ? <p className="mt-1 text-[14px] text-sub">{subtitle}</p> : null}
      </div>
      {actions ? <div className="flex flex-wrap items-center gap-2">{actions}</div> : null}
    </div>
  )
}

/** Baris kunci–nilai kecil (mis. di kartu perangkat). */
export function KV({ k, v }: { k: React.ReactNode; v: React.ReactNode }) {
  return (
    <div className="flex items-center justify-between gap-3 py-0.5 text-[12.5px]">
      <span className="text-sub">{k}</span>
      <span className="truncate text-right font-bold">{v}</span>
    </div>
  )
}
