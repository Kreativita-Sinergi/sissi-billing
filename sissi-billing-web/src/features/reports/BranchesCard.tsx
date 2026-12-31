import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { api, errorMessage } from '@/api/client'
import { qk } from '@/api/hooks'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { SectionCard } from '@/components/ui/card'
import { Dialog } from '@/components/ui/dialog'
import { Field, Input } from '@/components/ui/input'
import { toast } from '@/components/ui/toast'
import { Fmt } from '@/lib/format'
import type { BranchesSummary } from '@/types/api'
import { Link, Store } from 'lucide-react'

/** Ringkasan Multi-Cabang untuk Pemilik (Dashboard & Laporan). */
export function BranchesCard() {
  const [linkOpen, setLinkOpen] = useState(false)
  const q = useQuery({
    queryKey: qk.branches,
    queryFn: () => api.get<BranchesSummary>('/branches/summary'),
    staleTime: 60_000,
  })
  if (q.isError || !q.data) return null
  const data = q.data
  const multi = data.branches.length > 1

  return (
    <>
      <SectionCard
        title={data.group_name ? `Multi-Cabang · ${data.group_name}` : 'Ringkasan Multi-Cabang'}
        subtitle={
          multi
            ? `${data.total_branches} cabang · Okupansi ${data.stations_busy}/${data.stations_total} · Omzet hari ini ${Fmt.rupiah(data.revenue_today)}`
            : 'Punya lebih dari satu rental? Tautkan cabang Anda untuk memantau okupansi & omzet dalam satu layar.'
        }
        icon={<Store />}
        action={
          <Button size="sm" variant="outline" onClick={() => setLinkOpen(true)}>
            <Link /> Tautkan Cabang
          </Button>
        }
      >
        <div className="overflow-x-auto">
          <table className="w-full text-left text-[13.5px]">
            <thead>
              <tr className="border-b border-line text-[12px] text-sub">
                <th className="py-2 pr-3 font-semibold">Cabang</th>
                <th className="py-2 pr-3 font-semibold">Okupansi</th>
                <th className="py-2 pr-3 text-right font-semibold">Sesi Hari Ini</th>
                <th className="py-2 pr-3 text-right font-semibold">Omzet Hari Ini</th>
                <th className="py-2 text-right font-semibold">Omzet 30 Hari</th>
              </tr>
            </thead>
            <tbody>
              {data.branches.map((b) => (
                <tr key={b.tenant_id} className="border-b border-line/70 last:border-b-0">
                  <td className="py-2.5 pr-3">
                    <div className="flex items-center gap-2">
                      <span className="font-bold text-ink">{b.name}</span>
                      {b.is_current ? <Pill tone="primary">Cabang ini</Pill> : null}
                    </div>
                  </td>
                  <td className="py-2.5 pr-3">
                    <div className="flex items-center gap-2">
                      <div className="h-1.5 w-20 overflow-hidden rounded-full bg-surface-alt">
                        <div className="h-full rounded-full bg-primary" style={{ width: `${b.occupancy_percent}%` }} />
                      </div>
                      <span className="tabular text-[12.5px] font-semibold text-sub">
                        {b.stations_busy + b.stations_ended}/{b.stations_total} ({b.occupancy_percent}%)
                      </span>
                    </div>
                  </td>
                  <td className="tabular py-2.5 pr-3 text-right font-semibold">{Fmt.number(b.sessions_today)}</td>
                  <td className="tabular py-2.5 pr-3 text-right font-bold text-primary-dark">{Fmt.rupiah(b.revenue_today)}</td>
                  <td className="tabular py-2.5 text-right font-semibold">{Fmt.rupiah(b.revenue_30d)}</td>
                </tr>
              ))}
              {multi ? (
                <tr className="bg-surface-alt/70 font-bold">
                  <td className="py-2.5 pr-3 pl-2">Total {data.total_branches} Cabang</td>
                  <td className="tabular py-2.5 pr-3">{data.stations_busy}/{data.stations_total} unit</td>
                  <td className="tabular py-2.5 pr-3 text-right">{Fmt.number(data.sessions_today)}</td>
                  <td className="tabular py-2.5 pr-3 text-right text-primary-dark">{Fmt.rupiah(data.revenue_today)}</td>
                  <td className="tabular py-2.5 pr-2 text-right">{Fmt.rupiah(data.revenue_30d)}</td>
                </tr>
              ) : null}
            </tbody>
          </table>
        </div>
      </SectionCard>
      <LinkBranchDialog open={linkOpen} onClose={() => setLinkOpen(false)} defaultGroupName={data.group_name} />
    </>
  )
}

function LinkBranchDialog({ open, onClose, defaultGroupName }: { open: boolean; onClose: () => void; defaultGroupName: string }) {
  const qc = useQueryClient()
  const [username, setUsername] = useState('')
  const [password, setPassword] = useState('')
  const [groupName, setGroupName] = useState(defaultGroupName)

  const link = useMutation({
    mutationFn: () => api.post<BranchesSummary>('/branches/link', { username: username.trim(), password, group_name: groupName.trim() }),
    onSuccess: (res) => {
      qc.setQueryData(qk.branches, res)
      toast.success('Cabang berhasil ditautkan', `${res.total_branches} cabang kini tergabung.`)
      setUsername('')
      setPassword('')
      onClose()
    },
    onError: (e) => toast.error('Gagal menautkan cabang', errorMessage(e)),
  })

  if (!open) return null

  return (
    <Dialog
      open
      onOpenChange={(o) => !o && onClose()}
      title="Tautkan Cabang Lain"
      subtitle="Masukkan username/email & password akun Pemilik di cabang lain milik Anda untuk verifikasi."
      icon={<Store />}
      width={460}
      actions={
        <>
          <Button variant="outline" onClick={onClose}>Batal</Button>
          <Button loading={link.isPending} disabled={!username.trim() || !password} onClick={() => link.mutate()}>
            <Link /> Tautkan Cabang
          </Button>
        </>
      }
    >
      <form
        className="space-y-4 pb-2"
        onSubmit={(e) => {
          e.preventDefault()
          if (username.trim() && password) link.mutate()
        }}
      >
        <Field label="Nama grup cabang (opsional)">
          <Input value={groupName} onChange={(e) => setGroupName(e.target.value)} placeholder="mis. Sissi Game Group" />
        </Field>
        <Field label="Email / username pemilik cabang lain">
          <Input value={username} onChange={(e) => setUsername(e.target.value)} placeholder="owner@cabang2.com" autoFocus />
        </Field>
        <Field label="Password pemilik cabang lain">
          <Input type="password" value={password} onChange={(e) => setPassword(e.target.value)} placeholder="••••••••" />
        </Field>
        <button type="submit" hidden />
      </form>
    </Dialog>
  )
}
