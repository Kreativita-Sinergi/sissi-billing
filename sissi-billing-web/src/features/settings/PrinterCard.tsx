import { Bluetooth, BluetoothOff, Printer } from 'lucide-react'
import { useState } from 'react'
import { useSettings } from '@/api/hooks'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { SectionCard } from '@/components/ui/card'
import { Field } from '@/components/ui/input'
import { toast } from '@/components/ui/toast'
import type { PaperWidth } from '@/lib/escpos'
import { bluetoothBlocked, connectPrinter, disconnectPrinter, isAndroid, printerError, setPrinterPrefs, usePrinter, type PrintMethod } from '@/lib/printer'
import { printTest } from '@/lib/receipt'
import { cn } from '@/lib/utils'

const PAPERS: { value: PaperWidth; label: string }[] = [
  { value: 58, label: '58 mm' },
  { value: 80, label: '80 mm' },
]

const HINTS: Record<PrintMethod, string> = {
  browser: 'Memakai printer yang sudah terpasang di perangkat ini. Pilih ukuran kertas yang sama di dialog cetak.',
  bluetooth: 'Nyalakan printer, lalu tekan Hubungkan. Setelah aplikasi dibuka ulang, printer perlu dipilih sekali lagi saat mencetak.',
  rawbt: 'Pasang aplikasi RawBT dari Play Store dan pilih printer Bluetooth di sana. Cocok bila printer tidak muncul di pilihan Bluetooth.',
}

/** Printer struk perangkat ini (tidak dikirim ke server). */
export function PrinterCard() {
  const { method, paper, deviceName, connected } = usePrinter()
  const settings = useSettings().data
  const [busy, setBusy] = useState(false)
  const blocked = method === 'bluetooth' ? bluetoothBlocked() : null
  const methods: { value: PrintMethod; label: string }[] = [
    { value: 'browser', label: 'Dialog cetak' },
    { value: 'bluetooth', label: 'Bluetooth' },
    ...(isAndroid() || method === 'rawbt' ? [{ value: 'rawbt' as const, label: 'RawBT' }] : []),
  ]

  const connect = async () => {
    setBusy(true)
    try {
      await connectPrinter()
      toast.success('Printer terhubung', usePrinter.getState().deviceName || undefined)
    } catch (e) {
      toast.error('Gagal menghubungkan', printerError(e))
    } finally {
      setBusy(false)
    }
  }

  return (
    <SectionCard title="Printer struk" subtitle="Hanya berlaku di perangkat ini" icon={<Printer />}>
      <div className="space-y-3.5">
        <Field label="Cara cetak" as="div">
          <Choice options={methods} value={method} onChange={(v) => setPrinterPrefs({ method: v })} />
        </Field>
        <p className="text-[12.5px] text-sub">{HINTS[method]}</p>
        {blocked ? (
          <p className="rounded-xl bg-warning-light px-3.5 py-2.5 text-[12.5px] font-semibold text-warning-dark">
            {blocked}
            {isAndroid() ? ' Pakai RawBT sebagai gantinya.' : ''}
          </p>
        ) : method === 'bluetooth' ? (
          <div className="flex flex-wrap items-center gap-2 rounded-xl bg-surface-alt p-3">
            <div className="min-w-0 flex-1">
              <p className="truncate text-[14px] font-bold">{deviceName || (connected ? 'Printer Bluetooth' : 'Belum ada printer')}</p>
              <Pill tone={connected ? 'success' : 'neutral'} dot>
                {connected ? 'Terhubung' : 'Tidak terhubung'}
              </Pill>
            </div>
            {connected ? (
              <Button variant="outline" size="sm" onClick={disconnectPrinter}>
                <BluetoothOff /> Putuskan
              </Button>
            ) : (
              <Button size="sm" loading={busy} onClick={() => void connect()}>
                <Bluetooth /> Hubungkan
              </Button>
            )}
          </div>
        ) : null}
        <Field label="Lebar kertas" as="div">
          <Choice options={PAPERS} value={paper} onChange={(v) => setPrinterPrefs({ paper: v })} />
        </Field>
        <Button variant="outline" className="w-full" disabled={!!blocked} onClick={() => printTest(settings)}>
          <Printer /> Tes cetak
        </Button>
      </div>
    </SectionCard>
  )
}

function Choice<T extends string | number>({ options, value, onChange }: { options: { value: T; label: string }[]; value: T; onChange: (v: T) => void }) {
  return (
    <div className="flex gap-1 rounded-xl bg-surface-alt p-1">
      {options.map((o) => (
        <button
          key={o.value}
          type="button"
          aria-pressed={value === o.value}
          onClick={() => onChange(o.value)}
          className={cn('flex-1 rounded-lg py-2 text-[13px] font-bold transition-all', value === o.value ? 'bg-white text-primary-dark shadow-sm' : 'text-sub hover:text-ink')}
        >
          {o.label}
        </button>
      ))}
    </div>
  )
}
