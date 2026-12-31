// Warna & skala grafik bersama (Beranda + Laporan). Padanan AppColors.chart
// dan _niceMax di shared/widgets/charts.dart kasir Flutter.

/** Urutan tetap: oranye brand dulu, lalu charcoal, teal, ungu, amber, biru, pink. */
export const CHART_COLORS = ['#F1702C', '#292E31', '#0EA5A4', '#7C3AED', '#E5A50B', '#2563EB', '#DB2777'] as const

export const chartColor = (i: number) => CHART_COLORS[i % CHART_COLORS.length]

export const AXIS_TICK = { fill: 'var(--color-muted)', fontSize: 11, fontWeight: 600 } as const
export const GRID_STROKE = '#EAE6E1'

/** Batas atas sumbu yang "bulat" (1, 2, 2,5, 4, 5 × 10ⁿ) dengan ruang 15%. */
export function niceMax(max: number) {
  if (max <= 0) return 1000
  const target = max * 1.15
  const mag = 10 ** Math.floor(Math.log10(target))
  for (const m of [1, 2, 2.5, 4, 5, 10]) if (m * mag >= target) return m * mag
  return 10 * mag
}

/** Empat garis bantu: 0, ¼, ½, ¾, penuh. */
export const quarterTicks = (max: number) => [0, max / 4, max / 2, (max * 3) / 4, max]

/** Tanggal "YYYY-MM-DD" → Date lokal (bukan tengah malam UTC). */
export function parseDay(s: string) {
  const [y, m, d] = s.split('-').map(Number)
  return new Date(y, (m || 1) - 1, d || 1)
}
