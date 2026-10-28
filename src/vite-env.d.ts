/// <reference types="vite/client" />

interface ImportMetaEnv {
  /** Server API bawaan untuk build ini (mis. https://apibilling.sissi.id). Kosong = origin halaman. */
  readonly VITE_API_URL?: string
  /** Tautan "Hubungi kami" untuk harga langganan (wa.me/… atau mailto:…). */
  readonly VITE_CONTACT_URL?: string
}
