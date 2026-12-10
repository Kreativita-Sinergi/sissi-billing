import { ChevronDown } from 'lucide-react'
import * as React from 'react'
import { cn } from '@/lib/utils'

const base =
  'w-full rounded-xl border border-line-strong bg-white px-3.5 text-[14.5px] text-ink placeholder:text-muted transition-colors focus:border-primary focus:outline-none focus:ring-4 focus:ring-primary/12 disabled:bg-surface-alt disabled:text-muted'

export const Input = React.forwardRef<HTMLInputElement, React.InputHTMLAttributes<HTMLInputElement> & { icon?: React.ReactNode }>(
  ({ className, icon, ...props }, ref) =>
    icon ? (
      <div className="relative">
        <span className="pointer-events-none absolute top-1/2 left-3.5 -translate-y-1/2 text-sub [&_svg]:size-[18px]">{icon}</span>
        <input ref={ref} className={cn(base, 'h-11 pl-10', className)} {...props} />
      </div>
    ) : (
      <input ref={ref} className={cn(base, 'h-11', className)} {...props} />
    ),
)
Input.displayName = 'Input'

export const Textarea = React.forwardRef<HTMLTextAreaElement, React.TextareaHTMLAttributes<HTMLTextAreaElement>>(
  ({ className, ...props }, ref) => <textarea ref={ref} className={cn(base, 'min-h-20 py-2.5', className)} {...props} />,
)
Textarea.displayName = 'Textarea'

// Panah dibuat dengan ikon terpisah: kelas bg-[url()] dibuang tailwind-merge
// bersama bg-white, sehingga select tampak abu-abu tanpa chevron.
export const Select = React.forwardRef<HTMLSelectElement, React.SelectHTMLAttributes<HTMLSelectElement>>(({ className, ...props }, ref) => (
  <div className="relative">
    <select ref={ref} className={cn(base, 'h-11 cursor-pointer appearance-none pr-10', className)} {...props} />
    <ChevronDown className="pointer-events-none absolute top-1/2 right-3.5 size-4 -translate-y-1/2 text-sub" />
  </div>
))
Select.displayName = 'Select'

/**
 * Label + isian + petunjuk/galat, seperti FieldLabel di Flutter. Untuk grup
 * tombol/chip pakai `as="div"`: di dalam <label>, klik teks label ikut menekan
 * tombol pertama.
 */
export function Field({ label, hint, error, children, className, as = 'label' }: { label: React.ReactNode; hint?: React.ReactNode; error?: React.ReactNode; children: React.ReactNode; className?: string; as?: 'label' | 'div' }) {
  const Root = as
  return (
    <Root className={cn('block', className)}>
      <span className="mb-1.5 block text-[13px] font-bold text-ink">{label}</span>
      {children}
      {error ? <span className="mt-1 block text-[12.5px] font-semibold text-danger">{error}</span> : hint ? <span className="mt-1 block text-[12.5px] text-muted">{hint}</span> : null}
    </Root>
  )
}

/** Isian rupiah: tampil "15.000", nilai berupa angka. */
export function MoneyInput({ value, onChange, className, ...props }: Omit<React.InputHTMLAttributes<HTMLInputElement>, 'value' | 'onChange'> & { value: number; onChange: (v: number) => void }) {
  return (
    <div className="relative">
      <span className="pointer-events-none absolute top-1/2 left-3.5 -translate-y-1/2 text-[14px] font-bold text-sub">Rp</span>
      <input
        inputMode="numeric"
        className={cn(base, 'tabular h-11 pl-10 font-bold', className)}
        value={value ? new Intl.NumberFormat('id-ID').format(value) : ''}
        onChange={(e) => onChange(Number(e.target.value.replace(/\D/g, '')) || 0)}
        {...props}
      />
    </div>
  )
}
