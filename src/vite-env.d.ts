/// <reference types="vite/client" />

interface ImportMetaEnv {
  /** Server API bawaan untuk build ini (mis. https://apibilling.sissi.id). Kosong = origin halaman. */
  readonly VITE_API_URL?: string
}
