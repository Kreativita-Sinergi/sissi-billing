import { toast } from '@/components/ui/toast'
import { toEscPos, toHtml, type PaperWidth, type ReceiptLine } from '@/lib/escpos'
import { Fmt } from '@/lib/format'
import { printerError, sendToPrinter, usePrinter } from '@/lib/printer'
import type { Settings, Shift, Transaction } from '@/types/api'

// Cetak struk 58/80 mm ke printer yang dipilih di Pengaturan → Printer struk.
// Bawaannya dialog cetak browser: printer kasir Windows biasa terpasang
// sebagai printer sistem; pilih ukuran kertas yang sama di dialognya.

const row = (left: string, right: string, bold = false): ReceiptLine => ({ kind: 'row', left, right, bold })
const center = (text: string, bold = false): ReceiptLine => ({ kind: 'text', text, center: true, bold })
const hr: ReceiptLine = { kind: 'hr' }
const when = (cond: unknown, ...lines: ReceiptLine[]) => (cond ? lines : [])

function printHtml(title: string, body: string, paper: PaperWidth) {
  const frame = document.createElement('iframe')
  frame.style.cssText = 'position:fixed;right:0;bottom:0;width:0;height:0;border:0'
  document.body.appendChild(frame)
  const doc = frame.contentDocument!
  const [margin, width, font] = paper === 58 ? [4, 50, 10] : [4, 72, 11]
  doc.open()
  doc.write(`<!doctype html><html><head><meta charset="utf-8"><title></title><style>
    @page { size: ${paper}mm auto; margin: ${margin}mm; }
    * { box-sizing: border-box; }
    body { margin: 0; width: ${width}mm; font: ${font}px/1.35 ui-monospace, Menlo, Consolas, monospace; color: #000; }
    .c { text-align: center; } .b { font-weight: 700; } .h { font-size: 15px; }
    .r { display: flex; justify-content: space-between; gap: 8px; } .r span:last-child { text-align: right; white-space: nowrap; }
    hr { border: 0; border-top: 1px dashed #000; margin: 6px 0; }
  </style></head><body>${body}</body></html>`)
  doc.close()
  doc.title = title
  const go = () => {
    frame.contentWindow?.focus()
    frame.contentWindow?.print()
    setTimeout(() => frame.remove(), 1000)
  }
  if (doc.readyState === 'complete') setTimeout(go, 50)
  else frame.onload = go
}

function print(title: string, lines: ReceiptLine[]) {
  const { method, paper } = usePrinter.getState()
  if (method === 'browser') return printHtml(title, toHtml(lines), paper)
  sendToPrinter(toEscPos(lines, paper)).catch((e: unknown) => toast.error('Gagal mencetak', printerError(e)))
}

function header(s?: Settings | null): ReceiptLine[] {
  return [
    { kind: 'text', text: s?.business_name || 'Sissi Billing', center: true, bold: true, big: true },
    ...when(s?.address, center(s?.address ?? '')),
    ...when(s?.phone, center(s?.phone ?? '')),
  ]
}

export function receiptLines(trx: Transaction, settings?: Settings | null): ReceiptLine[] {
  return [
    ...header(settings),
    hr,
    row(trx.number, Fmt.dateTime(trx.created_at)),
    ...when(trx.station_name, row('Stasiun', trx.station_name)),
    ...when(trx.customer_name, row('Pelanggan', trx.customer_name)),
    ...when(trx.play_seconds > 0, row('Lama main', Fmt.duration(trx.play_seconds))),
    row('Kasir', trx.cashier_name),
    hr,
    ...(trx.items ?? []).flatMap((it): ReceiptLine[] => [
      { kind: 'text', text: it.name },
      row(`  ${it.qty} x ${Fmt.number(it.price)}`, Fmt.number(it.subtotal)),
    ]),
    hr,
    ...when(trx.discount > 0, row('Diskon', `-${Fmt.number(trx.discount)}`)),
    ...when(trx.tax > 0, row('Pajak', Fmt.number(trx.tax))),
    row('TOTAL', Fmt.rupiah(trx.total), true),
    row(Fmt.paymentMethod(trx.payment_method), Fmt.rupiah(trx.paid)),
    ...when(trx.change_amount > 0, row('Kembali', Fmt.rupiah(trx.change_amount))),
    ...when(trx.member_balance != null, row(`Sisa saldo ${trx.member_name}`, Fmt.rupiah(trx.member_balance ?? 0))),
    ...when(trx.status === 'void', hr, center('*** DIBATALKAN ***', true)),
    { kind: 'gap' },
    center(settings?.receipt_footer || 'Terima kasih!'),
  ]
}

export function printReceipt(trx: Transaction, settings?: Settings | null) {
  print(trx.number, receiptLines(trx, settings))
}

export function printShift(shift: Shift, settings?: Settings | null) {
  const diff = shift.difference
  print(`tutup-kas-${shift.opened_at.slice(0, 10)}`, [
    ...header(settings),
    center('LAPORAN TUTUP KAS'),
    hr,
    row('Kasir', shift.user_name),
    row('Buka', Fmt.dateTime(shift.opened_at)),
    ...when(shift.closed_at, row('Tutup', Fmt.dateTime(shift.closed_at ?? shift.opened_at))),
    ...when(shift.closed_by, row('Ditutup oleh', shift.closed_by)),
    hr,
    row('Transaksi', String(shift.transactions)),
    ...Object.entries(shift.by_method ?? {}).map(([k, v]) => row(Fmt.paymentMethod(k), Fmt.rupiah(v))),
    row('Total penjualan', Fmt.rupiah(shift.cash_sales + shift.non_cash_sales), true),
    hr,
    row('Modal awal', Fmt.rupiah(shift.opening_cash)),
    row('Penjualan tunai', Fmt.rupiah(shift.cash_sales)),
    ...when(shift.topup_cash > 0, row('Isi ulang saldo tunai', Fmt.rupiah(shift.topup_cash))),
    ...when(shift.topup_non_cash > 0, row('Isi ulang non-tunai', Fmt.rupiah(shift.topup_non_cash))),
    row('Kas seharusnya', Fmt.rupiah(shift.expected_cash), true),
    ...when(shift.closing_cash != null, row('Kas dihitung', Fmt.rupiah(shift.closing_cash ?? 0))),
    ...when(diff != null, row('Selisih', `${(diff ?? 0) > 0 ? '+' : ''}${Fmt.rupiah(diff ?? 0)}`, true)),
    ...when(shift.note, { kind: 'gap' }, { kind: 'text', text: `Catatan: ${shift.note}` }),
  ])
}

/** Struk contoh dari Pengaturan → Printer struk. */
export function printTest(settings?: Settings | null) {
  print('tes-cetak', [
    ...header(settings),
    hr,
    center('TES CETAK', true),
    row('Waktu', Fmt.dateTime(new Date())),
    row('Kertas', `${usePrinter.getState().paper} mm`),
    row('TOTAL', Fmt.rupiah(12000), true),
    hr,
    center('Bila garis & angka rapi, printer siap.'),
  ])
}
