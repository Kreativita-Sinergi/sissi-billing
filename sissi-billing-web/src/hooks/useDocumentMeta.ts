import { useEffect } from 'react'

function metaTag(name: string) {
  let el = document.querySelector<HTMLMetaElement>(`meta[name="${name}"]`)
  if (!el) {
    el = document.createElement('meta')
    el.name = name
    document.head.appendChild(el)
  }
  return el
}

/** Judul tab + meta description untuk halaman publik; dikembalikan saat keluar. */
export function useDocumentMeta(title: string, description?: string) {
  useEffect(() => {
    const prevTitle = document.title
    document.title = title
    if (!description) {
      return () => {
        document.title = prevTitle
      }
    }
    const meta = metaTag('description')
    const prevDesc = meta.content
    meta.content = description
    return () => {
      document.title = prevTitle
      meta.content = prevDesc
    }
  }, [title, description])
}
