import { useEffect, useState } from 'react'
import { serverNow } from '@/lib/clock'

/** Jam server yang berdetak (default tiap detik) untuk hitung mundur. */
export function useNow(intervalMs = 1000) {
  const [now, setNow] = useState(serverNow)
  useEffect(() => {
    const id = setInterval(() => setNow(serverNow()), intervalMs)
    return () => clearInterval(id)
  }, [intervalMs])
  return now
}
