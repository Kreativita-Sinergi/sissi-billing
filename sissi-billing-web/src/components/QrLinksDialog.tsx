import { useMemo, useState } from 'react'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { Dialog } from '@/components/ui/dialog'
import { toast } from '@/components/ui/toast'
import { generateQrSvg } from '@/lib/qrcode'
import { useAuth } from '@/store/auth'
import { sortStations, useRealtime } from '@/store/realtime'
import { Check, Copy, ExternalLink, Globe, Printer, QrCode } from 'lucide-react'

function QrSvgBox({ value, size = 148 }: { value: string; size?: number }) {
  const svg = useMemo(() => generateQrSvg(value, size), [value, size])
  return <div className="inline-block overflow-hidden rounded-xl border border-line bg-white p-1.5" dangerouslySetInnerHTML={{ __html: svg }} />
}

/**
 * Dialog QR Meja & Link Booking Publik:
 * - Tautan halaman publik rental `/p/:slug` untuk cek ketersediaan & booking mandiri
 * - QR Code SVG per stasiun `/q/:slug/:code` siap cetak untuk ditaruh di meja.
 */
export function QrLinksDialog({ open, onOpenChange }: { open: boolean; onOpenChange: (o: boolean) => void }) {
  return open ? <QrLinksBody onClose={() => onOpenChange(false)} /> : null
}

function QrLinksBody({ onClose }: { onClose: () => void }) {
  const tenant = useAuth((s) => s.tenant)
  const stationsMap = useRealtime((s) => s.stations)
  const stations = useMemo(() => sortStations(stationsMap).filter((s) => s.is_active), [stationsMap])
  const [copied, setCopied] = useState<string | null>(null)

  const slug = tenant?.slug?.trim() || ''
  const origin = typeof window !== 'undefined' ? window.location.origin : 'https://billing.sissi.id'
  const publicUrl = slug ? `${origin}/p/${slug}` : ''
  const tableUrl = (code: string) => (slug ? `${origin}/q/${slug}/${encodeURIComponent(code)}` : '')

  const copy = async (text: string, label: string) => {
    try {
      await navigator.clipboard.writeText(text)
      setCopied(text)
      toast.success('Tautan disalin', label)
      setTimeout(() => setCopied((c) => (c === text ? null : c)), 2000)
    } catch {
      toast.error('Gagal menyalin', 'Salin tautan secara manual.')
    }
  }

  const printAllQr = () => {
    if (!slug || stations.length === 0) return
    const cards = stations
      .map((s) => {
        const url = tableUrl(s.code)
        const svg = generateQrSvg(url, 180)
        return `<div class="card"><div class="brand">${tenant?.name ?? 'Sissi Billing'}</div><div class="title">${s.name}</div><div class="sub">${s.code} · ${s.console_type}</div><div class="qr">${svg}</div><div class="cta">Scan untuk lihat sisa waktu, pesan F&amp;B &amp; tambah waktu</div><div class="url">${url}</div></div>`
      })
      .join('')
    const win = window.open('', '_blank', 'width=900,height=720')
    if (!win) {
      toast.error('Pop-up diblokir', 'Izinkan pop-up browser untuk mencetak QR meja.')
      return
    }
    win.document.write(`<!doctype html><html lang="id"><head><meta charset="utf-8"><title>QR Meja · ${tenant?.name ?? 'Rental'}</title><style>
      body{font-family:system-ui,-apple-system,sans-serif;margin:24px;color:#292E31;background:#fff}
      h1{font-size:18px;margin:0 0 16px}
      .grid{display:grid;grid-template-columns:repeat(3,1fr);gap:16px}
      .card{border:1.5px solid #D9D3CC;border-radius:16px;padding:16px;text-align:center;break-inside:avoid}
      .brand{font-size:11px;font-weight:700;text-transform:uppercase;letter-spacing:.08em;color:#F1702C}
      .title{font-size:18px;font-weight:800;margin-top:4px}
      .sub{font-size:12px;color:#6B6661;margin-bottom:10px}
      .qr svg{width:168px;height:168px}
      .cta{font-size:11.5px;font-weight:600;margin-top:8px;color:#292E31}
      .url{font-size:9.5px;color:#6F6A65;margin-top:4px;word-break:break-all}
      @media print{body{margin:10mm}.grid{gap:10px}}
    </style></head><body><h1>QR Meja · ${tenant?.name ?? ''}</h1><div class="grid">${cards}</div><script>window.onload=function(){window.print()}</script></body></html>`)
    win.document.close()
  }

  return (
    <Dialog
      open
      onOpenChange={(o) => !o && onClose()}
      title="QR Meja & Link Booking Publik"
      subtitle="Bagikan halaman ketersediaan & booking ke pelanggan, atau cetak QR khusus tiap meja."
      icon={<QrCode />}
      width={780}
      actions={
        <>
          {slug && stations.length > 0 ? (
            <Button variant="outline" onClick={printAllQr}>
              <Printer /> Cetak Semua QR Meja
            </Button>
          ) : null}
          <Button onClick={onClose}>Tutup</Button>
        </>
      }
    >
      {!slug ? (
        <div className="rounded-2xl bg-warning-light p-4 text-[13.5px] font-semibold text-warning-dark">
          Slug publik rental belum tersedia di sesi login ini. Silakan muat ulang halaman atau login ulang setelah pembaruan server.
        </div>
      ) : (
        <div className="space-y-5 pb-2">
          <div className="flex flex-col gap-4 rounded-2xl border border-line bg-surface-alt p-4 sm:flex-row sm:items-center">
            <QrSvgBox value={publicUrl} size={136} />
            <div className="min-w-0 flex-1 space-y-2">
              <div className="flex items-center gap-2">
                <Pill tone="primary" icon={<Globe />}>Halaman Publik Rental</Pill>
                <span className="text-[12px] text-sub">Tanpa login · real-time</span>
              </div>
              <p className="text-[14px] font-bold">Cek unit kosong & booking mandiri</p>
              <p className="truncate rounded-xl border border-line bg-white px-3 py-2 font-mono text-[12.5px] text-ink">{publicUrl}</p>
              <div className="flex flex-wrap gap-2">
                <Button size="sm" variant="outline" onClick={() => void copy(publicUrl, publicUrl)}>
                  {copied === publicUrl ? <Check /> : <Copy />} {copied === publicUrl ? 'Tersalin' : 'Salin link'}
                </Button>
                <a
                  href={publicUrl}
                  target="_blank"
                  rel="noreferrer"
                  className="inline-flex h-8 items-center gap-1.5 rounded-[10px] border border-line-strong bg-white px-3 text-[13px] font-semibold text-ink hover:border-primary hover:text-primary-dark [&_svg]:size-4"
                >
                  <ExternalLink /> Buka halaman
                </a>
              </div>
            </div>
          </div>

          <div>
            <div className="mb-3 flex items-center justify-between gap-2">
              <div>
                <p className="text-[15px] font-bold">QR Meja per Stasiun ({stations.length})</p>
                <p className="text-[12.5px] text-sub">Pemain scan QR di meja untuk cek sisa waktu, pesan F&B, atau minta tambah waktu.</p>
              </div>
            </div>
            {stations.length === 0 ? (
              <p className="rounded-xl border border-dashed border-line-strong p-6 text-center text-[13.5px] text-sub">
                Belum ada stasiun aktif. Tambahkan stasiun di menu Stasiun & Tarif.
              </p>
            ) : (
              <div className="grid grid-cols-2 gap-3 sm:grid-cols-3">
                {stations.map((s) => {
                  const url = tableUrl(s.code)
                  return (
                    <div key={s.id} className="flex flex-col items-center rounded-2xl border border-line bg-white p-3.5 text-center">
                      <p className="truncate text-[14px] font-bold">{s.name}</p>
                      <p className="mb-2 text-[12px] text-sub">{s.code} · {s.console_type}</p>
                      <QrSvgBox value={url} size={132} />
                      <div className="mt-2.5 flex w-full gap-1.5">
                        <Button size="sm" variant="outline" className="flex-1" onClick={() => void copy(url, `QR ${s.name}`)}>
                          <Copy /> Salin
                        </Button>
                        <a
                          href={url}
                          target="_blank"
                          rel="noreferrer"
                          className="inline-flex h-8 items-center justify-center rounded-[10px] border border-line-strong bg-white px-2.5 text-[12.5px] font-semibold text-ink hover:border-primary hover:text-primary-dark [&_svg]:size-4"
                          title={`Buka QR ${s.name}`}
                        >
                          <ExternalLink />
                        </a>
                      </div>
                    </div>
                  )
                })}
              </div>
            )}
          </div>
        </div>
      )}
    </Dialog>
  )
}
