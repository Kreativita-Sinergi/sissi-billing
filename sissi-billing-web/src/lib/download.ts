// Aplikasi yang bisa diunduh dari landing page (bagian #unduh). Berkasnya
// disajikan server billing (nginx /download/); alamat pendek billing.sissi.id/tv,
// /pemilik, /pc, dan /server diarahkan ke sana lewat vercel.json — mudah diketik.
// Terbitkan berkas baru dengan:
//   TV     : sissi-billing-tv/scripts/publish_apk.sh
//   Pemilik: sissi-billing-owner/scripts/publish_apk.sh
//   PC     : sissi-billing-pc/scripts/publish_windows.sh
//   Server : sissi-billing-service/deploy/windows/publish.sh
// lalu perbarui versi & ukuran di bawah bila berubah.

const DOWNLOAD_BASE = 'https://apibilling.sissi.id/download'

export const TV_APK = {
  url: (import.meta.env.VITE_TV_APK_URL ?? '').trim() || `${DOWNLOAD_BASE}/sissi-billing-tv.apk`,
  shortUrl: 'billing.sissi.id/tv',
  version: '1.3.0',
  size: '53 MB',
  minAndroid: 'Android 7.0',
}

/** Aplikasi Android pemilik & kasir (HP dan tablet): isi kasir web. */
export const OWNER_APK = {
  url: `${DOWNLOAD_BASE}/sissi-billing-owner.apk`,
  shortUrl: 'billing.sissi.id/pemilik',
  version: '1.1.0',
  size: '60 MB',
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

/** Server lokal: satu Setup.exe (server, kasir web, PostgreSQL bawaan, ikon tray). */
export const SERVER_PKG = {
  url: `${DOWNLOAD_BASE}/Setup-Sissi-Billing-Server.exe`,
  shortUrl: 'billing.sissi.id/server',
  version: '1.1.0',
  size: '59 MB',
  platform: 'Windows 10/11 64-bit',
}

// Panduan pemakaian untuk pemilik & kasir (PDF, tanpa bagian Admin Sissi) di public/. billing.sissi.id/panduan diarahkan ke
// berkas ini lewat vercel.json. Sumbernya scripts/guide/panduan.html; buat ulang
// dengan `node scripts/guide/render.mjs`, lalu perbarui halaman & ukuran di bawah.
export const GUIDE_PDF = {
  url: '/panduan-sissi-billing.pdf',
  shortUrl: 'billing.sissi.id/panduan',
  pages: 29,
  size: '4,0 MB',
}
