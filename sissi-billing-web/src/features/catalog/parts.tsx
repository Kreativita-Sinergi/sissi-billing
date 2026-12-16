import { ChevronDown, Cookie, CupSoda, Package, Soup } from 'lucide-react'
import * as React from 'react'
import { Switch } from '@/components/ui/misc'
import { Input } from '@/components/ui/input'
import { cn } from '@/lib/utils'
import { hhmm, parseHhmm } from './catalog'

/** Label konsol (PS5, PS4 …) — gelap untuk konsol tertentu, terang untuk "SEMUA". */
export function ConsoleChip({ type, light }: { type: string; light?: boolean }) {
  return (
    <span
      className={cn(
        'inline-flex h-6 items-center rounded-md px-2 text-[11px] font-extrabold tracking-wide whitespace-nowrap',
        light ? 'bg-primary-light text-primary-dark' : 'bg-charcoal text-white',
      )}
    >
      {type}
    </span>
  )
}

/** Baris saklar dengan judul & keterangan (padanan SwitchListTile). */
export function SwitchRow({ checked, onChange, title, subtitle }: { checked: boolean; onChange: (v: boolean) => void; title: React.ReactNode; subtitle?: React.ReactNode }) {
  return (
    <div className="flex items-center gap-4 py-2">
      <div className="min-w-0 flex-1 cursor-pointer" onClick={() => onChange(!checked)}>
        <p className="text-[14px] font-bold">{title}</p>
        {subtitle ? <p className="text-[12.5px] text-sub">{subtitle}</p> : null}
      </div>
      <Switch checked={checked} onCheckedChange={onChange} />
    </div>
  )
}

/** Pilihan tunggal berbentuk chip oranye lembut (dipakai di form). */
export function ChoiceChips<T extends string | number>({ value, onChange, options }: { value: T; onChange: (v: T) => void; options: { value: T; label: React.ReactNode }[] }) {
  return (
    <div className="flex flex-wrap gap-2">
      {options.map((o) => (
        <button
          key={String(o.value)}
          type="button"
          onClick={() => onChange(o.value)}
          className={cn(
            'rounded-full border px-3.5 py-1.5 text-[13px] font-bold transition-all',
            value === o.value ? 'border-primary bg-peach text-primary-dark shadow-[inset_0_0_0_1px_var(--color-primary)]' : 'border-line-strong bg-white text-ink hover:border-primary',
          )}
        >
          {o.label}
        </button>
      ))}
    </div>
  )
}

/** Grid kartu responsif (padanan ResponsiveGrid). */
export function CardGrid({ min, children, className }: { min: number; children: React.ReactNode; className?: string }) {
  return (
    <div className={cn('grid gap-4', className)} style={{ gridTemplateColumns: `repeat(auto-fill, minmax(min(${min}px, 100%), 1fr))` }}>
      {children}
    </div>
  )
}

/** Ikon produk menurut kategori (Makanan, Minuman, Snack, Lainnya). */
export function ProductIcon({ category, className }: { category: string; className?: string }) {
  switch (category) {
    case 'Minuman':
      return <CupSoda className={className} />
    case 'Snack':
      return <Cookie className={className} />
    case 'Lainnya':
      return <Package className={className} />
    default:
      return <Soup className={className} />
  }
}

/**
 * Select bawaan browser dengan panah sendiri. (Select di components/ui saat ini
 * kehilangan latar putih & ikon panah karena tailwind-merge.)
 */
export function SelectBox({ className, children, ...props }: React.SelectHTMLAttributes<HTMLSelectElement>) {
  return (
    <div className={cn('relative', className)}>
      <select
        className="h-11 w-full cursor-pointer appearance-none rounded-xl border border-line-strong bg-white pr-9 pl-3.5 text-[14.5px] text-ink transition-colors focus:border-primary focus:ring-4 focus:ring-primary/12 focus:outline-none"
        {...props}
      >
        {children}
      </select>
      <ChevronDown className="pointer-events-none absolute top-1/2 right-3 size-4 -translate-y-1/2 text-sub" />
    </div>
  )
}

/** Seperti Field, tapi `div` (bukan `label`) untuk grup chip/tombol. */
export function FieldGroup({ label, hint, children, className }: { label: React.ReactNode; hint?: React.ReactNode; children: React.ReactNode; className?: string }) {
  return (
    <div className={cn('block', className)} role="group" aria-label={typeof label === 'string' ? label : undefined}>
      <span className="mb-1.5 block text-[13px] font-bold text-ink">{label}</span>
      {children}
      {hint ? <span className="mt-1 block text-[12.5px] text-muted">{hint}</span> : null}
    </div>
  )
}

export function TimeInput({ value, onChange }: { value: number; onChange: (v: number) => void }) {
  return (
    <Input type="time" step={60} value={hhmm(value)} onChange={(e) => e.target.value && onChange(parseHhmm(e.target.value))} className="tabular font-bold [&::-webkit-calendar-picker-indicator]:cursor-pointer [&::-webkit-calendar-picker-indicator]:opacity-60" />
  )
}
