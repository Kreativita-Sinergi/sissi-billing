import { useRef, type ReactNode } from 'react'
import { Select } from '@/components/ui/input'
import { Fmt } from '@/lib/format'
import { cn } from '@/lib/utils'

/**
 * Tombol yang membuka kalender bawaan browser. Teks tanggal digambar sendiri
 * (Fmt.dayLong dsb.) supaya formatnya selalu bahasa Indonesia, apa pun
 * setelan regional PC kasir.
 */
export function DateButton({ value, onChange, min, max, className, children, title }: { value: Date; onChange: (d: Date) => void; min?: Date; max?: Date; className?: string; children: ReactNode; title?: string }) {
  const ref = useRef<HTMLInputElement>(null)
  const open = () => {
    const el = ref.current
    if (!el) return
    try {
      el.showPicker()
    } catch {
      el.focus()
    }
  }
  return (
    <span className="relative inline-flex">
      <button type="button" title={title} onClick={open} className={className}>
        {children}
      </button>
      <input
        ref={ref}
        type="date"
        tabIndex={-1}
        aria-hidden
        className="pointer-events-none absolute bottom-0 left-0 h-px w-full opacity-0"
        value={Fmt.isoDate(value)}
        min={min ? Fmt.isoDate(min) : undefined}
        max={max ? Fmt.isoDate(max) : undefined}
        onChange={(e) => {
          const [y, m, d] = e.target.value.split('-').map(Number)
          if (y && m && d) onChange(new Date(y, m - 1, d, value.getHours(), value.getMinutes()))
        }}
      />
    </span>
  )
}

const pad = (n: number) => String(n).padStart(2, '0')

/** Jam mulai 24 jam (jam + menit per 5 menit), tidak bergantung format AM/PM browser. */
export function TimeSelect({ value, onChange }: { value: Date; onChange: (d: Date) => void }) {
  const minutes = Array.from({ length: 12 }, (_, i) => i * 5)
  if (!minutes.includes(value.getMinutes())) minutes.push(value.getMinutes())
  minutes.sort((a, b) => a - b)
  const set = (h: number, m: number) => {
    const d = new Date(value)
    d.setHours(h, m, 0, 0)
    onChange(d)
  }
  return (
    <div className="flex items-center gap-1.5">
      <Select aria-label="Jam" className="tabular font-bold" value={value.getHours()} onChange={(e) => set(Number(e.target.value), value.getMinutes())}>
        {Array.from({ length: 24 }, (_, h) => (
          <option key={h} value={h}>{pad(h)}</option>
        ))}
      </Select>
      <span className="font-extrabold text-sub">:</span>
      <Select aria-label="Menit" className="tabular font-bold" value={value.getMinutes()} onChange={(e) => set(value.getHours(), Number(e.target.value))}>
        {minutes.map((m) => (
          <option key={m} value={m}>{pad(m)}</option>
        ))}
      </Select>
    </div>
  )
}

const consoleTone: Record<string, string> = {
  PS5: 'bg-info-light text-info',
  PS4: 'bg-lilac text-purple',
  PS3: 'bg-mint text-teal',
}

export function ConsoleChip({ type, className }: { type: string; className?: string }) {
  if (!type) return null
  return <span className={cn('rounded-md px-1.5 py-0.5 text-[10.5px] font-extrabold tracking-wide', consoleTone[type] ?? 'bg-surface-alt text-sub', className)}>{type}</span>
}

/**
 * Seperti `Field`, tapi berupa <div>: `Field` memakai <label>, sehingga klik di
 * area judul akan "menekan" tombol pertama di dalamnya (mis. chip stasiun).
 */
export function FieldGroup({ label, hint, children, className }: { label: ReactNode; hint?: ReactNode; children: ReactNode; className?: string }) {
  return (
    <div className={className} role="group" aria-label={typeof label === 'string' ? label : undefined}>
      <span className="mb-1.5 block text-[13px] font-bold text-ink">{label}</span>
      {children}
      {hint ? <span className="mt-1 block text-[12.5px] text-muted">{hint}</span> : null}
    </div>
  )
}
