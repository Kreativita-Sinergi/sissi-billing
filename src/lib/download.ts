// Aplikasi TV (APK) yang bisa diunduh dari landing page. Berkasnya disajikan
// server billing (nginx /download/), alamat pendek billing.sissi.id/tv
// diarahkan ke sana lewat vercel.json — mudah diketik di browser TV.

export const TV_APK = {
  url: (import.meta.env.VITE_TV_APK_URL ?? '').trim() || 'https://apibilling.sissi.id/download/sissi-billing-tv.apk',
  shortUrl: 'billing.sissi.id/tv',
  version: '1.0.0',
  size: '51 MB',
  minAndroid: 'Android 7.0',
}

// Panduan pemakaian untuk pemilik & kasir (PDF, tanpa bagian Admin Sissi) di public/. billing.sissi.id/panduan diarahkan ke
// berkas ini lewat vercel.json.
export const GUIDE_PDF = {
  url: '/panduan-sissi-billing.pdf',
  shortUrl: 'billing.sissi.id/panduan',
  pages: 14,
  size: '2,2 MB',
}
