import * as RP from '@radix-ui/react-popover'
import { CalendarDays } from 'lucide-react'
import { useState } from 'react'
import { Button } from '@/components/ui/button'
import { Field, Input } from '@/components/ui/input'
import { Chip } from '@/components/ui/misc'
import { Fmt } from '@/lib/format'
import { cn } from '@/lib/utils'
import { datePresets, localDate } from './transactions'

/** Pilihan rentang tanggal cepat + pemilih tanggal sendiri. */
export function DateRangeBar({ from, to, onChange }: { from: string; to: string; onChange: (from: string, to: string) => void }) {
  const presets = datePresets()
  const matched = presets.find((p) => p.from === from && p.to === to)
  const [open, setOpen] = useState(false)
  return (
    <div className="flex flex-wrap items-center gap-2">
      {presets.map((p) => (
        <Chip key={p.label} selected={matched?.label === p.label} onClick={() => onChange(p.from, p.to)}>
          {p.label}
        </Chip>
      ))}
      <RP.Root open={open} onOpenChange={setOpen}>
        <RP.Trigger asChild>
          <button
            type="button"
            className={cn(
              'inline-flex items-center gap-1.5 rounded-full border px-3.5 py-1.5 text-[13px] font-bold transition-all [&_svg]:size-4',
              matched ? 'border-line-strong bg-white text-ink hover:border-primary hover:text-primary-dark' : 'border-primary bg-primary-dark text-white',
            )}
          >
            <CalendarDays className={matched ? 'text-primary' : undefined} />
            {matched ? 'Pilih tanggal' : from === to ? Fmt.date(localDate(from)) : `${Fmt.date(localDate(from))} – ${Fmt.date(localDate(to))}`}
          </button>
        </RP.Trigger>
        <RP.Portal>
          <RP.Content align="start" sideOffset={8} className="z-50 w-[320px] rounded-2xl border border-line bg-white p-4 shadow-[var(--shadow-pop)]">
            {open ? <RangeForm from={from} to={to} onApply={(f, t) => (onChange(f, t), setOpen(false))} /> : null}
          </RP.Content>
        </RP.Portal>
      </RP.Root>
    </div>
  )
}

function RangeForm({ from, to, onApply }: { from: string; to: string; onApply: (from: string, to: string) => void }) {
  const [f, setF] = useState(from)
  const [t, setT] = useState(to)
  const today = Fmt.isoDate(new Date())
  const valid = !!f && !!t && f <= t
  return (
    <form onSubmit={(e) => (e.preventDefault(), valid && onApply(f, t))} className="space-y-3">
      <p className="text-[14px] font-extrabold">Rentang tanggal</p>
      <div className="grid grid-cols-2 gap-2.5">
        <Field label="Dari">
          <Input type="date" value={f} min="2024-01-01" max={today} onChange={(e) => setF(e.target.value)} className="px-2.5 text-[13.5px]" />
        </Field>
        <Field label="Sampai">
          <Input type="date" value={t} min={f || '2024-01-01'} max={today} onChange={(e) => setT(e.target.value)} className="px-2.5 text-[13.5px]" />
        </Field>
      </div>
      {!valid && f && t ? <p className="text-[12.5px] font-semibold text-danger">Tanggal awal harus sebelum tanggal akhir.</p> : null}
      <Button type="submit" className="w-full" disabled={!valid}>Terapkan</Button>
    </form>
  )
}
