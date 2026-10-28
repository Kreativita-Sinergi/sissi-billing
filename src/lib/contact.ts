// Kontak penjualan Sissi Kreatif Teknologi untuk harga langganan. Diisi saat
// build (`VITE_CONTACT_URL`, mis. https://wa.me/62812xxxx atau mailto:…).
// Kosong = tombol "Hubungi kami" tidak ditampilkan sebagai tautan.

export function contactHref(): string {
  return (import.meta.env.VITE_CONTACT_URL ?? '').trim()
}
