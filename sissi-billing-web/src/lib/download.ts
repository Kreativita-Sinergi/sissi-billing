// Aplikasi yang bisa diunduh dari landing page (bagian #unduh). Berkasnya
// disajikan server billing (nginx /download/); alamat pendek billing.sissi.id/tv,
// /pc, dan /server diarahkan ke sana lewat vercel.json — mudah diketik.
// Terbitkan berkas baru dengan:
//   TV     : sissi-billing-tv/scripts/publish_apk.sh
//   PC     : sissi-billing-pc/scripts/publish_windows.sh
//   Server : sissi-billing-service/deploy/windows/publish.sh
// lalu perbarui versi & ukuran di bawah bila berubah.

const DOWNLOAD_BASE = 'https://apibilling.sissi.id/download'

export const TV_APK = {
  url: (import.meta.env.VITE_TV_APK_URL ?? '').trim() || `${DOWNLOAD_BASE}/sissi-billing-tv.apk`,
  shortUrl: 'billing.sissi.id/tv',
  version: '1.0.0',
  size: '51 MB',
  minAndroid: 'Android 7.0',
}

/** Klien PC warnet (layar kunci + timer), zip siap pakai hasil GitHub Actions. */
export const PC_APP = {
  url: `${DOWNLOAD_BASE}/sissi-billing-pc-windows.zip`,
  shortUrl: 'billing.sissi.id/pc',
  version: '1.0.0',
  size: '13 MB',
  platform: 'Windows 10/11 64-bit',
}

/** Server lokal (server + kasir web + skrip pasang) agar rental jalan tanpa internet. */
export const SERVER_PKG = {
  url: `${DOWNLOAD_BASE}/sissi-billing-server-windows.zip`,
  shortUrl: 'billing.sissi.id/server',
  version: '1.0.0',
  size: '12 MB',
  platform: 'Windows 10/11 64-bit + PostgreSQL 15',
}

// Panduan pemakaian untuk pemilik & kasir (PDF, tanpa bagian Admin Sissi) di public/. billing.sissi.id/panduan diarahkan ke
// berkas ini lewat vercel.json. Sumbernya scripts/guide/panduan.html; buat ulang
// dengan `node scripts/guide/render.mjs`, lalu perbarui halaman & ukuran di bawah.
export const GUIDE_PDF = {
  url: '/panduan-sissi-billing.pdf',
  shortUrl: 'billing.sissi.id/panduan',
  pages: 27,
  size: '3,5 MB',
}
