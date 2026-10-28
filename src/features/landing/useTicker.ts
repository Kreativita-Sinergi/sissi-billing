import { useEffect, useState } from 'react'

/** Detik sejak komponen tampil — untuk jam tiruan di halaman depan. */
export function useTicker() {
  const [n, setN] = useState(0)
  useEffect(() => {
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return
    const id = setInterval(() => setN((v) => v + 1), 1000)
    return () => clearInterval(id)
  }, [])
  return n
}

/** 2538 → "00:42:18"; `hours=false` → "42:18". */
export function clock(total: number, hours = true) {
  const s = Math.max(0, Math.floor(total))
  const pad = (v: number) => String(v).padStart(2, '0')
  const h = Math.floor(s / 3600)
  const m = Math.floor((s % 3600) / 60)
  return hours ? `${pad(h)}:${pad(m)}:${pad(s % 60)}` : `${pad(m + h * 60)}:${pad(s % 60)}`
}
