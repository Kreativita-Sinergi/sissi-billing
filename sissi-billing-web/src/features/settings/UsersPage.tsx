import { useQuery } from '@tanstack/react-query'
import { SCOPE_LABEL } from '@/hooks/useStationAccess'
import { UserPlus } from 'lucide-react'
import { motion } from 'motion/react'
import { useState } from 'react'
import { api, errorMessage, list } from '@/api/client'
import { qk } from '@/api/hooks'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { PageHeader } from '@/components/ui/misc'
import { ErrorState, LoadingState } from '@/components/ui/states'
import { Fmt } from '@/lib/format'
import { cn } from '@/lib/utils'
import { useAuth } from '@/store/auth'
import type { User } from '@/types/api'
import { UserFormDialog } from './UserFormDialog'

export default function UsersPage() {
  const me = useAuth((s) => s.user)
  const q = useQuery({ queryKey: qk.users, queryFn: async () => list(await api.get<User[]>('/users')) })
  const [edit, setEdit] = useState<{ user: User | null } | null>(null)

  // Pemilik dulu, lalu nama.
  const users = [...(q.data ?? [])].sort((a, b) => (a.role === b.role ? a.name.localeCompare(b.name) : a.role === 'owner' ? -1 : 1))

  return (
    <div>
      <PageHeader
        title="Pengguna"
        subtitle="Pemilik bisa melihat laporan dan mengubah data master; kasir mengurus sesi dan pembayaran."
        actions={
          <Button onClick={() => setEdit({ user: null })}>
            <UserPlus /> Tambah pengguna
          </Button>
        }
      />
      {q.isPending ? (
        <LoadingState className="h-[240px]" />
      ) : q.isError && !q.data ? (
        <ErrorState message={errorMessage(q.error)} onRetry={() => void q.refetch()} />
      ) : (
        <div className="grid grid-cols-[repeat(auto-fill,minmax(300px,1fr))] gap-4">
          {users.map((u, i) => {
            const owner = u.role === 'owner'
            return (
              <motion.button
                key={u.id}
                initial={{ opacity: 0, y: 10 }}
                animate={{ opacity: 1, y: 0 }}
                transition={{ delay: i * 0.04 }}
                onClick={() => setEdit({ user: u })}
                className={cn(
                  'flex items-center gap-3.5 rounded-[var(--radius-card)] border border-line bg-white p-4 text-left shadow-[var(--shadow-card)] transition-all hover:-translate-y-0.5 hover:border-primary-soft hover:shadow-[0_14px_30px_-18px_rgb(41_46_49/0.35)]',
                  !u.is_active && 'opacity-70',
                )}
              >
                <div
                  className={cn(
                    'grid size-12 shrink-0 place-items-center rounded-full text-[18px] font-extrabold text-white',
                    owner ? 'bg-gradient-to-br from-primary-dark to-primary-deep' : 'bg-gradient-to-br from-[#353B3F] to-charcoal-deep',
                  )}
                >
                  {(u.name || '?').charAt(0).toUpperCase()}
                </div>
                <div className="min-w-0 flex-1">
                  <div className="flex items-center gap-1.5">
                    <span className="truncate text-[15px] font-extrabold">{u.name}</span>
                    {u.id === me?.id ? <Pill tone="info">Anda</Pill> : null}
                  </div>
                  <p className="truncate text-[13px] text-sub">@{u.username}</p>
                  <div className="mt-1.5 flex flex-wrap gap-1.5">
                    <Pill tone={owner ? 'primary' : 'dark'}>{owner ? 'Pemilik' : 'Kasir'}</Pill>
                    {!owner && u.station_scope && u.station_scope !== 'all' ? <Pill tone="info">{SCOPE_LABEL[u.station_scope]}</Pill> : null}
                    {!u.is_active ? <Pill tone="danger">Nonaktif</Pill> : null}
                  </div>
                </div>
                <span className="shrink-0 self-start text-right text-[12px] text-muted">{u.last_login_at ? `Login ${Fmt.ago(u.last_login_at)}` : 'Belum login'}</span>
              </motion.button>
            )
          })}
        </div>
      )}
      <UserFormDialog open={edit != null} onOpenChange={(o) => !o && setEdit(null)} user={edit?.user ?? null} />
    </div>
  )
}
