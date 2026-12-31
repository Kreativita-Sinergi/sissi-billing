import { Hourglass, Search, UserRoundPlus, UsersRound, UserRoundCheck, Wallet } from 'lucide-react'
import { motion } from 'motion/react'
import { useMemo, useState } from 'react'
import { errorMessage } from '@/api/client'
import { useMembers } from '@/api/hooks'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { Card } from '@/components/ui/card'
import { Input } from '@/components/ui/input'
import { Chip, PageHeader, StatCard } from '@/components/ui/misc'
import { EmptyState, ErrorState, LoadingState } from '@/components/ui/states'
import { useNow } from '@/hooks/useNow'
import { Fmt } from '@/lib/format'
import { cn } from '@/lib/utils'
import type { Member } from '@/types/api'
import { KpiHighlight } from './KpiHighlight'
import { MemberDetailDialog, MemberFormDialog } from './MemberDialogs'
import { filterMembers, initials, SORTS, type MemberSort } from './member-utils'

export default function MembersPage() {
  const q = useMembers()
  const now = useNow(60_000)
  const [search, setSearch] = useState('')
  const [sort, setSort] = useState<MemberSort>('name')
  const [creating, setCreating] = useState(false)
  const [detailId, setDetailId] = useState<string | null>(null)
  const all = useMemo(() => q.data ?? [], [q.data])
  const members = useMemo(() => filterMembers(all, search, sort), [all, search, sort])

  const totalBalance = all.reduce((a, m) => a + m.balance, 0)
  const activeMonth = all.filter((m) => m.last_visit && now - Date.parse(m.last_visit) < 30 * 86400_000).length
  const withBalance = all.filter((m) => m.balance > 0).length
  const totalTime = all.reduce((a, m) => a + (m.time_minutes ?? 0), 0)
  const withTime = all.filter((m) => (m.time_minutes ?? 0) > 0).length

  return (
    <div>
      <PageHeader
        title="Member & Saldo"
        subtitle="Pelanggan tetap dengan saldo deposit & saldo waktu main. Sisa waktu yang belum terpakai bisa dipakai kapan saja."
        actions={
          <Button onClick={() => setCreating(true)}>
            <UserRoundPlus /> Member baru
          </Button>
        }
      />

      {q.isPending ? (
        <LoadingState className="h-[300px]" />
      ) : q.isError ? (
        <ErrorState message={errorMessage(q.error)} onRetry={() => void q.refetch()} />
      ) : (
        <>
          <div className="mb-5 grid grid-cols-[repeat(auto-fit,minmax(230px,1fr))] gap-4">
            <KpiHighlight label="Saldo member beredar" value={Fmt.rupiah(totalBalance)} icon={<Wallet />} hint={`Uang titipan pelanggan · ${withBalance} member punya saldo`} />
            <StatCard label="Saldo waktu member" value={Fmt.minutes(totalTime)} icon={<Hourglass />} tone="bg-peach text-primary" hint={`${withTime} member punya sisa waktu main`} />
            <StatCard label="Jumlah member" value={Fmt.number(all.length)} icon={<UsersRound />} tone="bg-info-light text-info" hint={`${all.filter((m) => !m.is_active).length} nonaktif`} />
            <StatCard label="Member aktif bulan ini" value={Fmt.number(activeMonth)} icon={<UserRoundCheck />} tone="bg-success-light text-success" hint="Datang dalam 30 hari terakhir" progress={all.length ? activeMonth / all.length : 0} />
          </div>

          <div className="mb-4 flex flex-wrap items-center gap-3">
            <div className="w-[340px] max-w-full">
              <Input icon={<Search />} placeholder="Cari nama, kode, atau no. HP…" value={search} onChange={(e) => setSearch(e.target.value)} />
            </div>
            <div className="flex flex-wrap gap-2">
              {SORTS.map(([k, l]) => (
                <Chip key={k} selected={sort === k} onClick={() => setSort(k)}>
                  {l}
                </Chip>
              ))}
            </div>
            <div className="flex-1" />
            {search ? <span className="text-[13px] text-sub">{members.length} dari {all.length} member</span> : null}
          </div>

          {members.length === 0 ? (
            <Card>
              <EmptyState
                icon={<UsersRound />}
                title={all.length === 0 ? 'Belum ada member' : 'Member tidak ditemukan'}
                message={all.length === 0 ? 'Daftarkan pelanggan tetap supaya bisa deposit saldo dan dapat bonus isi ulang.' : `Tidak ada member yang cocok dengan "${search}".`}
                action={
                  all.length === 0 ? (
                    <Button onClick={() => setCreating(true)}>
                      <UserRoundPlus /> Member baru
                    </Button>
                  ) : undefined
                }
              />
            </Card>
          ) : (
            <div className="grid grid-cols-[repeat(auto-fill,minmax(300px,1fr))] gap-4">
              {members.map((m, i) => (
                <motion.div key={m.id} layout="position" initial={{ opacity: 0, y: 8 }} animate={{ opacity: 1, y: 0 }} transition={{ delay: Math.min(i, 20) * 0.02 }}>
                  <MemberCard member={m} onOpen={() => setDetailId(m.id)} />
                </motion.div>
              ))}
            </div>
          )}
        </>
      )}

      <MemberFormDialog open={creating} onOpenChange={setCreating} onSaved={(m, created) => created && setDetailId(m.id)} />
      <MemberDetailDialog memberId={detailId} onClose={() => setDetailId(null)} />
    </div>
  )
}

function MemberCard({ member: m, onOpen }: { member: Member; onOpen: () => void }) {
  const meta = [`${Fmt.number(m.visits)} kunjungan`, Fmt.rupiahCompact(m.total_spent), m.last_visit ? Fmt.ago(m.last_visit) : ''].filter(Boolean).join(' · ')
  return (
    <button
      onClick={onOpen}
      className={cn(
        'group flex w-full items-center gap-3.5 rounded-[var(--radius-card)] border border-line bg-white p-4 text-left shadow-[var(--shadow-card)] transition-all hover:-translate-y-0.5 hover:border-primary-soft hover:shadow-[0_14px_30px_-16px_rgb(241_112_44/0.45)]',
        !m.is_active && 'opacity-70',
      )}
    >
      <div className={cn('grid size-12 shrink-0 place-items-center rounded-full text-[18px] font-extrabold text-white', m.is_active ? 'bg-gradient-to-br from-primary-dark to-primary-deep' : 'bg-muted')}>{initials(m.name)}</div>
      <div className="min-w-0 flex-1">
        <p className="truncate text-[15px] font-extrabold" title={m.name}>{m.name}</p>
        <div className="mt-0.5 flex min-w-0 items-center gap-1.5">
          <Pill className="px-2 py-0 text-[11px]">{m.code}</Pill>
          {!m.is_active ? <Pill tone="danger" className="px-2 py-0 text-[11px]">Nonaktif</Pill> : null}
          <span className="truncate text-[12.5px] text-sub">{meta}</span>
        </div>
      </div>
      <div className="shrink-0 text-right">
        <p className="text-[11.5px] text-sub">Saldo</p>
        <p className={cn('tabular text-[16px] font-extrabold', m.balance > 0 ? 'text-primary-dark' : 'text-muted')}>{Fmt.rupiah(m.balance)}</p>
        {(m.time_minutes ?? 0) > 0 ? <p className="tabular mt-0.5 text-[11.5px] font-bold text-info">⏱ {Fmt.minutes(m.time_minutes ?? 0)}</p> : null}
        {(m.loyalty_points ?? 0) > 0 ? (
          <p className="tabular mt-0.5 text-[11.5px] font-bold text-purple">{Fmt.number(m.loyalty_points ?? 0)} poin</p>
        ) : null}
      </div>
    </button>
  )
}
