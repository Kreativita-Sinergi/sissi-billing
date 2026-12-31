import { Search, UserRound, X } from 'lucide-react'
import { useMemo, useState } from 'react'
import { useMembers } from '@/api/hooks'
import { Input } from '@/components/ui/input'
import { Fmt } from '@/lib/format'
import { cn } from '@/lib/utils'
import type { Member } from '@/types/api'

/**
 * Pilih member (cari nama / kode / no. HP). Dipakai saat mulai sesi, booking,
 * dan bayar pakai saldo. `value` = id member atau null.
 */
export function MemberPicker({ value, onChange, className, minBalance }: { value: string | null; onChange: (member: Member | null) => void; className?: string; minBalance?: number }) {
  const { data: members = [] } = useMembers()
  const [q, setQ] = useState('')
  const selected = members.find((m) => m.id === value) ?? null

  const results = useMemo(() => {
    const s = q.trim().toLowerCase()
    const active = members.filter((m) => m.is_active)
    if (!s) return active.slice(0, 6)
    return active.filter((m) => m.name.toLowerCase().includes(s) || m.code.toLowerCase().includes(s) || m.phone.includes(s)).slice(0, 8)
  }, [members, q])

  if (selected) {
    const short = minBalance != null && selected.balance < minBalance
    return (
      <div className={cn('flex items-center gap-3 rounded-xl border border-primary-soft bg-peach px-3.5 py-2.5', className)}>
        <div className="grid size-9 place-items-center rounded-full bg-white text-primary"><UserRound className="size-[18px]" /></div>
        <div className="min-w-0 flex-1">
          <p className="truncate text-[14px] font-extrabold">{selected.name} · {selected.code}</p>
          <p className={cn('text-[12.5px] font-semibold', short ? 'text-danger' : 'text-sub')}>Saldo {Fmt.rupiah(selected.balance)}{short ? ' — tidak cukup' : ''}
            {selected.time_minutes ? ` · Waktu ${Fmt.minutes(selected.time_minutes)}` : ''}
          </p>
        </div>
        <button type="button" onClick={() => onChange(null)} className="rounded-lg p-1.5 text-sub hover:bg-white" aria-label="Ganti member">
          <X className="size-4" />
        </button>
      </div>
    )
  }

  return (
    <div className={className}>
      <Input icon={<Search />} placeholder="Cari nama, kode, atau no. HP" value={q} onChange={(e) => setQ(e.target.value)} />
      <div className="thin-scroll mt-2 max-h-56 overflow-y-auto rounded-xl border border-line">
        {results.length === 0 ? (
          <p className="px-3.5 py-4 text-center text-[13px] text-sub">{members.length === 0 ? 'Belum ada member.' : 'Member tidak ditemukan.'}</p>
        ) : (
          results.map((m) => (
            <button key={m.id} type="button" onClick={() => onChange(m)} className="flex w-full items-center gap-3 border-b border-line px-3.5 py-2.5 text-left last:border-0 hover:bg-surface-alt">
              <div className="min-w-0 flex-1">
                <p className="truncate text-[13.5px] font-bold">{m.name}</p>
                <p className="truncate text-[12px] text-sub">
                  {m.code}
                  {m.phone ? ` · ${m.phone}` : ''}
                  {m.time_minutes ? ` · Waktu ${Fmt.minutes(m.time_minutes)}` : ''}
                </p>
              </div>
              <span className="tabular text-[13.5px] font-extrabold text-primary-dark">{Fmt.rupiah(m.balance)}</span>
            </button>
          ))
        )}
      </div>
    </div>
  )
}
