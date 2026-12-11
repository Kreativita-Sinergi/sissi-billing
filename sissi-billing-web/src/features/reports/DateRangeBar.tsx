import * as Popover from '@radix-ui/react-popover'
import { CalendarDays } from 'lucide-react'
import { useState } from 'react'
import { Button } from '@/components/ui/button'
import { Field, Input } from '@/components/ui/input'
import { Chip } from '@/components/ui/misc'
import { useNow } from '@/hooks/useNow'
import { Fmt } from '@/lib/format'
import { cn } from '@/lib/utils'
import { monthRange, parseDay, presets } from './range'

/** Pilihan rentang cepat + pemilih tanggal sendiri (padanan DateRangeBar Flutter). */
export function DateRangeBar({ from, to, onChange }: { from: string; to: string; onChange: (from: string, to: string) => void }) {
  const now = useNow(60_000)
  const today = Fmt.isoDate(new Date(now))
  const list = presets(new Date(now))
  const matched = list.find((p) => p.from === from && p.to === to)
  const [open, setOpen] = useState(false)
  return (
    <div className="flex flex-wrap items-center gap-2">
      {list.map((p) => (
        <Chip key={p.label} selected={matched?.label === p.label} onClick={() => onChange(p.from, p.to)}>
          {p.label}
        </Chip>
      ))}
      <Popover.Root open={open} onOpenChange={setOpen}>
        <Popover.Trigger asChild>
          <button
            type="button"
            className={cn(
              'inline-flex items-center gap-1.5 rounded-full border px-3.5 py-1.5 text-[13px] font-bold transition-all [&_svg]:size-4',
              matched ? 'border-line-strong bg-white text-ink hover:border-primary hover:text-primary-dark' : 'border-charcoal bg-charcoal text-white',
            )}
          >
            <CalendarDays className={matched ? 'text-primary' : 'text-white'} />
            {matched ? 'Pilih tanggal' : `${Fmt.date(parseDay(from))} – ${Fmt.date(parseDay(to))}`}
          </button>
        </Popover.Trigger>
        <Popover.Portal>
          <Popover.Content align="start" sideOffset={8} className="z-50 w-[320px] rounded-2xl border border-line bg-white p-4 shadow-[var(--shadow-pop)]">
            {open ? <CustomRange from={from} to={to} max={today} onApply={(f, t) => (onChange(f, t), setOpen(false))} /> : null}
          </Popover.Content>
        </Popover.Portal>
      </Popover.Root>
    </div>
  )
}

function CustomRange({ from, to, max, onApply }: { from: string; to: string; max: string; onApply: (from: string, to: string) => void }) {
  const [f, setF] = useState(from)
  const [t, setT] = useState(to)
  const [month, setMonth] = useState(from.slice(0, 7))
  const valid = !!f && !!t && f <= t && t <= max && f >= '2024-01-01'
  const monthValid = /^\d{4}-\d{2}$/.test(month) && month <= max.slice(0, 7) && month >= '2024-01'
  const applyMonth = () => {
    const [y, m] = month.split('-').map(Number)
    const r = monthRange(y, m - 1, parseDay(max))
    onApply(r.from, r.to)
  }
  return (
    <div className="space-y-3">
      <p className="text-[14px] font-extrabold">Satu bulan</p>
      <div className="flex gap-2">
        <Input type="month" value={month} min="2024-01" max={max.slice(0, 7)} onChange={(e) => setMonth(e.target.value)} className="flex-1 px-2.5 text-[13.5px]" />
        <Button variant="outline" disabled={!monthValid} onClick={applyMonth}>
          Pilih
        </Button>
      </div>
      <div className="border-t border-line" />
      <p className="text-[14px] font-extrabold">Rentang tanggal</p>
      <div className="grid grid-cols-2 gap-3">
        <Field label="Dari">
          <Input type="date" value={f} min="2024-01-01" max={max} onChange={(e) => setF(e.target.value)} className="px-2.5 text-[13.5px]" />
        </Field>
        <Field label="Sampai">
          <Input type="date" value={t} min={f || '2024-01-01'} max={max} onChange={(e) => setT(e.target.value)} className="px-2.5 text-[13.5px]" />
        </Field>
      </div>
      {!valid && f && t ? <p className="text-[12.5px] font-semibold text-danger">Tanggal akhir harus setelah tanggal awal dan tidak melewati hari ini.</p> : null}
      <Button className="w-full" disabled={!valid} onClick={() => onApply(f, t)}>
        Terapkan
      </Button>
    </div>
  )
}
