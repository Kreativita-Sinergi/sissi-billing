import { useQueryClient } from '@tanstack/react-query'
import { Ban, CalendarPlus, CheckCircle2, Pencil } from 'lucide-react'
import { useState } from 'react'
import { errorMessage } from '@/api/client'
import { Button } from '@/components/ui/button'
import { confirm } from '@/components/ui/confirm-store'
import { Input } from '@/components/ui/input'
import { Chip } from '@/components/ui/misc'
import { toast } from '@/components/ui/toast'
import { Fmt } from '@/lib/format'
import type { AdminTenantDetail, AdminTenantUpdate } from '@/types/api'
import { adminKeys, endOfDayIso, isoToDateInput, updateTenant } from './admin'

const EXTEND_DAYS = [7, 14, 30]

/** Tindakan status rental: aktifkan, perpanjang trial, ganti nama, nonaktifkan. */
export function TenantActions({ tenant: t }: { tenant: AdminTenantDetail }) {
  const qc = useQueryClient()
  const [busy, setBusy] = useState<string | null>(null)
  // null = belum diubah (pakai nilai dari server), jadi tidak perlu menyalin data ke state lewat effect.
  const [nameDraft, setNameDraft] = useState<string | null>(null)
  const [dateDraft, setDateDraft] = useState<string | null>(null)
  const name = nameDraft ?? t.name
  const date = dateDraft ?? isoToDateInput(t.trial_ends_at)

  const run = async (key: string, body: AdminTenantUpdate, done: (name: string, trialEnd: string | null) => [string, string?]) => {
    setBusy(key)
    try {
      const res = await updateTenant(t.id, body)
      const [title, message] = done(res.name, res.trial_ends_at)
      toast.success(title, message)
      setNameDraft(null)
      setDateDraft(null)
      await qc.invalidateQueries({ queryKey: adminKeys.root })
    } catch (e) {
      toast.error('Gagal menyimpan', errorMessage(e))
    } finally {
      setBusy(null)
    }
  }

  const activate = () => run('activate', { status: 'active' }, (n) => ['Rental diaktifkan', `${n} sekarang berstatus aktif.`])
  const extend = (days: number) =>
    run(`extend-${days}`, { status: 'trial', extend_trial_days: days }, (n, end) => ['Trial diperpanjang', `${n}: +${days} hari${end ? `, sampai ${Fmt.date(end)}` : ''}.`])
  const setTrialDate = () => {
    const iso = endOfDayIso(date)
    if (!iso) return toast.error('Tanggal tidak valid', 'Pilih tanggal akhir masa trial.')
    void run('date', { status: 'trial', trial_ends_at: iso }, (n, end) => ['Tanggal trial disimpan', `${n}: trial sampai ${end ? Fmt.date(end) : '-'}.`])
  }
  const rename = () => {
    const v = name.trim()
    if (!v) return toast.error('Nama rental wajib diisi')
    if (v === t.name) return
    void run('rename', { name: v }, (n) => ['Nama rental diganti', n])
  }
  const suspend = async () => {
    const ok = await confirm({
      title: `Nonaktifkan ${t.name}?`,
      message: 'Semua akun rental ini langsung keluar dan tidak bisa login, TV-nya berhenti tersambung. Data tidak dihapus dan rental bisa diaktifkan lagi kapan saja.',
      confirmLabel: 'Nonaktifkan',
      danger: true,
    })
    if (ok) void run('suspend', { status: 'suspended' }, (n) => ['Rental dinonaktifkan', `${n} tidak bisa memakai Sissi Billing sampai diaktifkan lagi.`])
  }

  const today = isoToDateInput(new Date().toISOString())
  const paid = !!t.paid_until

  return (
    <div className="space-y-3">
      {t.status !== 'active' ? (
        <div className="flex flex-col gap-2 rounded-xl border border-success/30 bg-success-light/50 p-3 sm:flex-row sm:items-center">
          <div className="min-w-0 flex-1">
            <p className="text-[14px] font-extrabold">{t.status === 'suspended' ? 'Aktifkan kembali' : 'Aktifkan tanpa pembayaran'}</p>
            <p className="text-[12.5px] text-sub">
              {paid ? 'Status kembali aktif; masa langganan tetap mengikuti pembayaran.' : 'Status jadi aktif tanpa batas waktu. Untuk langganan berbayar, catat pembayaran di atas.'}
            </p>
          </div>
          <Button variant="success" loading={busy === 'activate'} disabled={!!busy} onClick={() => void activate()}>
            <CheckCircle2 /> Aktifkan
          </Button>
        </div>
      ) : null}

      {t.status !== 'active' ? (
        <div className="rounded-xl border border-line p-3">
          <p className="flex items-center gap-1.5 text-[14px] font-extrabold">
            <CalendarPlus className="size-4 text-primary" /> Perpanjang trial
          </p>
          <p className="text-[12.5px] text-sub">
            {t.status === 'suspended' ? 'Rental nonaktif akan aktif lagi sebagai trial. ' : ''}
            Dihitung dari akhir trial bila masih berjalan, dari hari ini bila sudah habis.
          </p>
          <div className="mt-2.5 flex flex-wrap items-center gap-2">
            {EXTEND_DAYS.map((d) => (
              <Chip key={d} disabled={!!busy} onClick={() => void extend(d)}>
                {busy === `extend-${d}` ? '…' : `+${d} hari`}
              </Chip>
            ))}
          </div>
          <div className="mt-2.5 flex flex-wrap items-center gap-2">
            <Input type="date" className="h-9 w-[170px] text-[13.5px]" min={today} value={date} onChange={(e) => setDateDraft(e.target.value)} aria-label="Tanggal akhir trial" />
            <Button variant="soft" size="sm" loading={busy === 'date'} disabled={!!busy || !date} onClick={setTrialDate}>
              Atur tanggal
            </Button>
          </div>
        </div>
      ) : null}

      <div className="rounded-xl border border-line p-3">
        <p className="flex items-center gap-1.5 text-[14px] font-extrabold">
          <Pencil className="size-4 text-primary" /> Ganti nama rental
        </p>
        <div className="mt-2 flex flex-col gap-2 sm:flex-row">
          <div className="min-w-0 flex-1">
            <Input className="h-9 text-[13.5px]" value={name} maxLength={100} onChange={(e) => setNameDraft(e.target.value)} onKeyDown={(e) => e.key === 'Enter' && rename()} aria-label="Nama rental" />
          </div>
          <Button variant="outline" size="sm" className="h-9" loading={busy === 'rename'} disabled={!!busy || !name.trim() || name.trim() === t.name} onClick={rename}>
            Simpan nama
          </Button>
        </div>
      </div>

      {t.status !== 'suspended' ? (
        <div className="flex flex-col gap-2 rounded-xl border border-danger/25 bg-danger-light/40 p-3 sm:flex-row sm:items-center">
          <div className="min-w-0 flex-1">
            <p className="text-[14px] font-extrabold text-danger">Nonaktifkan rental</p>
            <p className="text-[12.5px] text-sub">{t.is_own ? 'Tidak bisa menonaktifkan rental Anda sendiri.' : 'Akun & TV rental ini langsung berhenti. Data tetap tersimpan.'}</p>
          </div>
          <Button variant="danger" loading={busy === 'suspend'} disabled={!!busy || t.is_own} onClick={() => void suspend()}>
            <Ban /> Nonaktifkan
          </Button>
        </div>
      ) : null}
    </div>
  )
}
