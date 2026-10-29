import { useQuery } from '@tanstack/react-query'
import { AlertOctagon, AlertTriangle, Megaphone, X } from 'lucide-react'
import { useState, type ReactNode } from 'react'
import { api, list } from '@/api/client'
import { useNow } from '@/hooks/useNow'
import { dismissAnnouncement, dismissedAnnouncementIds, visibleAnnouncements } from '@/lib/announcements'
import { cn } from '@/lib/utils'
import type { Announcement, AnnouncementLevel } from '@/types/api'

const LEVEL: Record<AnnouncementLevel, { box: string; button: string; icon: ReactNode }> = {
  info: { box: 'border-b border-info/20 bg-info-light text-[#1E4E8C]', button: 'hover:bg-info/10', icon: <Megaphone className="size-4 shrink-0" /> },
  warning: { box: 'border-b border-warning/30 bg-warning-light text-[#7A4E0E]', button: 'hover:bg-warning/15', icon: <AlertTriangle className="size-4 shrink-0" /> },
  danger: { box: 'bg-danger text-white', button: 'hover:bg-white/15', icon: <AlertOctagon className="size-4 shrink-0" /> },
}

/** Satu pita pengumuman (dipakai juga untuk pratinjau di Admin Sissi). */
export function AnnouncementStrip({ item, onDismiss }: { item: Pick<Announcement, 'title' | 'body' | 'level'>; onDismiss?: () => void }) {
  const lv = LEVEL[item.level] ?? LEVEL.info
  return (
    <div role="status" className={cn('flex shrink-0 items-start gap-2.5 px-4 py-2 text-[13px] font-semibold sm:px-7', lv.box)}>
      <span className="mt-0.5">{lv.icon}</span>
      <p className="min-w-0 flex-1 break-words">
        <b className="font-extrabold">{item.title || 'Judul pengumuman'}</b>
        {item.body ? <span className="ml-1.5 font-medium opacity-90">{item.body}</span> : null}
      </p>
      {onDismiss ? (
        <button type="button" onClick={onDismiss} className={cn('shrink-0 rounded-md p-1', lv.button)} aria-label={`Tutup pengumuman: ${item.title}`}>
          <X className="size-4" />
        </button>
      ) : null}
    </div>
  )
}

/**
 * Pengumuman dari tim Sissi untuk semua rental (`GET /announcements`). Yang
 * ditutup diingat per id di browser ini. Hanya untuk sesi rental (bukan
 * Admin Sissi) — pemanggil yang memastikan.
 */
export function AnnouncementBanner() {
  const q = useQuery({
    queryKey: ['announcements'],
    queryFn: async () => list(await api.get<Announcement[] | null>('/announcements')),
    staleTime: 5 * 60_000,
    refetchInterval: 10 * 60_000,
    retry: 1,
  })
  const now = useNow(60_000)
  const [dismissed, setDismissed] = useState<string[]>(() => dismissedAnnouncementIds())
  const items = visibleAnnouncements(q.data ?? [], dismissed, now).slice(0, 3)
  if (items.length === 0) return null
  return (
    <div className="shrink-0" aria-label="Pengumuman Sissi">
      {items.map((a) => (
        <AnnouncementStrip key={a.id} item={a} onDismiss={() => setDismissed(dismissAnnouncement(a.id))} />
      ))}
    </div>
  )
}
