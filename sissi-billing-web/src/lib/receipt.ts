import { Fmt } from '@/lib/format'
import type { Settings, Shift, Transaction } from '@/types/api'

// Cetak struk 80 mm lewat dialog cetak browser. Printer kasir Windows biasa
// terpasang sebagai printer sistem; pilih ukuran kertas 80 mm di dialognya.

const esc = (s: string) => s.replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]!)
const row = (a: string, b: string, bold = false) => `<div class="r${bold ? ' b' : ''}"><span>${esc(a)}</span><span>${esc(b)}</span></div>`

function printHtml(title: string, body: string) {
  const frame = document.createElement('iframe')
  frame.style.cssText = 'position:fixed;right:0;bottom:0;width:0;height:0;border:0'
  document.body.appendChild(frame)
  const doc = frame.contentDocument!
  doc.open()
  doc.write(`<!doctype html><html><head><meta charset="utf-8"><title>${esc(title)}</title><style>
    @page { size: 80mm auto; margin: 4mm; }
    * { box-sizing: border-box; }
    body { margin: 0; width: 72mm; font: 11px/1.35 ui-monospace, Menlo, Consolas, monospace; color: #000; }
    .c { text-align: center; } .h { font-size: 15px; font-weight: 700; }
    .r { display: flex; justify-content: space-between; gap: 8px; } .r span:last-child { text-align: right; white-space: nowrap; }
    .b { font-weight: 700; } hr { border: 0; border-top: 1px dashed #000; margin: 6px 0; }
    .i { padding-left: 8px; }
  </style></head><body>${body}</body></html>`)
  doc.close()
  const go = () => {
    frame.contentWindow?.focus()
    frame.contentWindow?.print()
    setTimeout(() => frame.remove(), 1000)
  }
  if (doc.readyState === 'complete') setTimeout(go, 50)
  else frame.onload = go
}

function header(s?: Settings | null) {
  return [
    `<div class="c h">${esc(s?.business_name || 'Sissi Billing')}</div>`,
    s?.address ? `<div class="c">${esc(s.address)}</div>` : '',
    s?.phone ? `<div class="c">${esc(s.phone)}</div>` : '',
    '<hr>',
  ].join('')
}

export function printReceipt(trx: Transaction, settings?: Settings | null) {
  const items = (trx.items ?? [])
    .map((it) => `<div>${esc(it.name)}</div>${row(`  ${it.qty} x ${Fmt.number(it.price)}`, Fmt.number(it.subtotal))}`)
    .join('')
  const body = [
    header(settings),
    row(trx.number, Fmt.dateTime(trx.created_at)),
    trx.station_name ? row('Stasiun', trx.station_name) : '',
    trx.customer_name ? row('Pelanggan', trx.customer_name) : '',
    trx.play_seconds > 0 ? row('Lama main', Fmt.duration(trx.play_seconds)) : '',
    row('Kasir', trx.cashier_name),
    '<hr>',
    items,
    '<hr>',
    trx.discount > 0 ? row('Diskon', `-${Fmt.number(trx.discount)}`) : '',
    trx.tax > 0 ? row('Pajak', Fmt.number(trx.tax)) : '',
    row('TOTAL', Fmt.rupiah(trx.total), true),
    row(Fmt.paymentMethod(trx.payment_method), Fmt.rupiah(trx.paid)),
    trx.change_amount > 0 ? row('Kembali', Fmt.rupiah(trx.change_amount)) : '',
    trx.member_balance != null ? row(`Sisa saldo ${trx.member_name}`, Fmt.rupiah(trx.member_balance)) : '',
    trx.status === 'void' ? '<hr><div class="c b">*** DIBATALKAN ***</div>' : '',
    `<div class="c" style="margin-top:8px">${esc(settings?.receipt_footer || 'Terima kasih!')}</div>`,
  ].join('')
  printHtml(trx.number, body)
}

export function printShift(shift: Shift, settings?: Settings | null) {
  const totalSales = shift.cash_sales + shift.non_cash_sales
  const body = [
    header(settings).replace('<hr>', '<div class="c">LAPORAN TUTUP KAS</div><hr>'),
    row('Kasir', shift.user_name),
    row('Buka', Fmt.dateTime(shift.opened_at)),
    shift.closed_at ? row('Tutup', Fmt.dateTime(shift.closed_at)) : '',
    shift.closed_by ? row('Ditutup oleh', shift.closed_by) : '',
    '<hr>',
    row('Transaksi', String(shift.transactions)),
    ...Object.entries(shift.by_method ?? {}).map(([k, v]) => row(Fmt.paymentMethod(k), Fmt.rupiah(v))),
    row('Total penjualan', Fmt.rupiah(totalSales), true),
    '<hr>',
    row('Modal awal', Fmt.rupiah(shift.opening_cash)),
    row('Penjualan tunai', Fmt.rupiah(shift.cash_sales)),
    shift.topup_cash > 0 ? row('Isi ulang saldo tunai', Fmt.rupiah(shift.topup_cash)) : '',
    shift.topup_non_cash > 0 ? row('Isi ulang non-tunai', Fmt.rupiah(shift.topup_non_cash)) : '',
    row('Kas seharusnya', Fmt.rupiah(shift.expected_cash), true),
    shift.closing_cash != null ? row('Kas dihitung', Fmt.rupiah(shift.closing_cash)) : '',
    shift.difference != null ? row('Selisih', `${shift.difference > 0 ? '+' : ''}${Fmt.rupiah(shift.difference)}`, true) : '',
    shift.note ? `<div style="margin-top:6px">Catatan: ${esc(shift.note)}</div>` : '',
  ].join('')
  printHtml(`tutup-kas-${shift.opened_at.slice(0, 10)}`, body)
}
