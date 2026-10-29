import { useQueryClient } from '@tanstack/react-query'
import { Megaphone, Pencil, Plus, Trash2 } from 'lucide-react'
import { useState } from 'react'
import { errorMessage } from '@/api/client'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { Card } from '@/components/ui/card'
import { confirm } from '@/components/ui/confirm-store'
import { Dialog } from '@/components/ui/dialog'
import { Field, Input, Textarea } from '@/components/ui/input'
import { PageHeader, Segmented, Switch } from '@/components/ui/misc'
import { EmptyState, ErrorState, LoadingState } from '@/components/ui/states'
import { toast } from '@/components/ui/toast'
import { AnnouncementStrip } from '@/features/layout/AnnouncementBanner'
import { useDocumentMeta } from '@/hooks/useDocumentMeta'
import { Fmt } from '@/lib/format'
import type { AdminAnnouncement, AnnouncementLevel } from '@/types/api'
import { ANNOUNCEMENT_LEVELS, ANNOUNCEMENT_STATE, adminKeys, createAnnouncement, deleteAnnouncement, isoToLocalInput, localInputToIso, updateAnnouncement, useAdminAnnouncements } from './admin'

/** Pengumuman untuk semua rental: tampil sebagai pita di atas aplikasi kasir. */
export default function AnnouncementsPage() {
  useDocumentMeta('Pengumuman — Admin Sissi')
  const qc = useQueryClient()
  const q = useAdminAnnouncements()
  const [editing, setEditing] = useState<AdminAnnouncement | 'new' | null>(null)
  const [deleting, setDeleting] = useState<string | null>(null)
  const items = q.data ?? []

  const remove = async (a: AdminAnnouncement) => {
    if (!(await confirm({ title: `Hapus pengumuman "${a.title}"?`, message: 'Pengumuman langsung hilang dari aplikasi semua rental.', confirmLabel: 'Hapus', danger: true }))) return
    setDeleting(a.id)
    try {
      await deleteAnnouncement(a.id)
      toast.success('Pengumuman dihapus')
      await qc.invalidateQueries({ queryKey: adminKeys.root })
    } catch (e) {
      toast.error('Gagal menghapus', errorMessage(e))
    } finally {
      setDeleting(null)
    }
  }

  return (
    <div className="min-w-0">
      <PageHeader
        title="Pengumuman"
        subtitle="Pesan untuk semua rental — tampil sebagai pita di atas aplikasi kasir selama jadwalnya, dan bisa ditutup pengguna."
        actions={
          <Button onClick={() => setEditing('new')}>
            <Plus /> Pengumuman baru
          </Button>
        }
      />
      <Card className="overflow-hidden">
        {q.isPending ? (
          <LoadingState className="h-[220px]" />
        ) : q.isError ? (
          <ErrorState message={errorMessage(q.error)} onRetry={() => void q.refetch()} />
        ) : items.length === 0 ? (
          <EmptyState icon={<Megaphone />} title="Belum ada pengumuman" message="Buat pengumuman untuk memberi tahu rental soal pemeliharaan, fitur baru, atau promo langganan." />
        ) : (
          <ul className="divide-y divide-line">
            {items.map((a) => {
              const st = ANNOUNCEMENT_STATE[a.state] ?? { label: a.state, tone: 'neutral' as const }
              const lv = ANNOUNCEMENT_LEVELS.find((l) => l.value === a.level)
              return (
                <li key={a.id} className="flex flex-col gap-2 p-4 sm:flex-row sm:items-start">
                  <div className="min-w-0 flex-1">
                    <div className="flex flex-wrap items-center gap-1.5">
                      <Pill tone={st.tone} dot={a.state === 'active'}>{st.label}</Pill>
                      <Pill tone={a.level === 'danger' ? 'danger' : a.level === 'warning' ? 'warning' : 'info'}>{lv?.label ?? a.level}</Pill>
                      <p className="min-w-0 text-[14.5px] font-extrabold break-words">{a.title}</p>
                    </div>
                    {a.body ? <p className="mt-1 text-[13.5px] break-words whitespace-pre-wrap text-sub">{a.body}</p> : null}
                    <p className="mt-1 text-[12px] text-muted">
                      {Fmt.dateTime(a.starts_at)} – {a.ends_at ? Fmt.dateTime(a.ends_at) : 'tanpa batas'} · oleh {a.created_by || '-'}
                    </p>
                  </div>
                  <div className="flex shrink-0 gap-1.5">
                    <Button variant="outline" size="sm" onClick={() => setEditing(a)}>
                      <Pencil /> Ubah
                    </Button>
                    <Button variant="danger-soft" size="sm" loading={deleting === a.id} disabled={!!deleting} onClick={() => void remove(a)}>
                      {deleting === a.id ? null : <Trash2 />} Hapus
                    </Button>
                  </div>
                </li>
              )
            })}
          </ul>
        )}
      </Card>
      <AnnouncementDialog editing={editing} onClose={() => setEditing(null)} />
    </div>
  )
}

function AnnouncementDialog({ editing, onClose }: { editing: AdminAnnouncement | 'new' | null; onClose: () => void }) {
  return editing ? <AnnouncementForm item={editing === 'new' ? null : editing} onClose={onClose} /> : null
}

function AnnouncementForm({ item, onClose }: { item: AdminAnnouncement | null; onClose: () => void }) {
  const qc = useQueryClient()
  const [title, setTitle] = useState(item?.title ?? '')
  const [body, setBody] = useState(item?.body ?? '')
  const [level, setLevel] = useState<AnnouncementLevel>(item?.level ?? 'info')
  const [startsAt, setStartsAt] = useState(isoToLocalInput(item?.starts_at ?? new Date().toISOString()))
  const [endsAt, setEndsAt] = useState(isoToLocalInput(item?.ends_at))
  const [active, setActive] = useState(item?.is_active ?? true)
  const [error, setError] = useState<string | null>(null)
  const [saving, setSaving] = useState(false)

  const submit = async () => {
    const t = title.trim()
    if (!t) return setError('Judul wajib diisi')
    const start = startsAt ? localInputToIso(startsAt) : null
    if (startsAt && !start) return setError('Waktu mulai tidak valid')
    const end = endsAt ? localInputToIso(endsAt) : null
    if (endsAt && !end) return setError('Waktu selesai tidak valid')
    if (start && end && Date.parse(end) <= Date.parse(start)) return setError('Waktu selesai harus setelah waktu mulai')
    setSaving(true)
    setError(null)
    const payload = { title: t, body: body.trim(), level, starts_at: start ?? undefined, ends_at: end, is_active: active }
    try {
      if (item) await updateAnnouncement(item.id, payload)
      else await createAnnouncement(payload)
      toast.success(item ? 'Pengumuman diperbarui' : 'Pengumuman dibuat')
      await qc.invalidateQueries({ queryKey: adminKeys.root })
      onClose()
    } catch (e) {
      setError(errorMessage(e))
    } finally {
      setSaving(false)
    }
  }

  return (
    <Dialog
      open
      onOpenChange={(o) => !o && onClose()}
      title={item ? 'Ubah pengumuman' : 'Pengumuman baru'}
      icon={<Megaphone />}
      width={600}
      actions={
        <>
          <Button variant="outline" onClick={onClose}>Batal</Button>
          <Button loading={saving} onClick={() => void submit()}>{item ? 'Simpan' : 'Terbitkan'}</Button>
        </>
      }
    >
      <form className="space-y-3.5 pb-2" onSubmit={(e) => { e.preventDefault(); void submit() }}>
        <Field label="Judul">
          <Input value={title} maxLength={120} placeholder="Mis. Pemeliharaan server Minggu 02.00–03.00" onChange={(e) => setTitle(e.target.value)} autoFocus />
        </Field>
        <Field label="Isi (opsional)">
          <Textarea value={body} maxLength={1000} rows={3} onChange={(e) => setBody(e.target.value)} />
        </Field>
        <Field label="Tingkat" as="div">
          <Segmented value={level} onChange={setLevel} options={ANNOUNCEMENT_LEVELS.map((l) => ({ value: l.value, label: l.label }))} />
        </Field>
        <div className="grid gap-3.5 sm:grid-cols-2">
          <Field label="Mulai tayang">
            <Input type="datetime-local" value={startsAt} onChange={(e) => setStartsAt(e.target.value)} />
          </Field>
          <Field label="Selesai (opsional)" hint="Kosong = tayang sampai dihapus/dinonaktifkan">
            <Input type="datetime-local" value={endsAt} onChange={(e) => setEndsAt(e.target.value)} />
          </Field>
        </div>
        <div className="flex items-center justify-between gap-3 rounded-xl border border-line px-3 py-2.5">
          <div>
            <p className="text-[13.5px] font-bold">Aktif</p>
            <p className="text-[12px] text-sub">Matikan untuk menyembunyikan tanpa menghapus.</p>
          </div>
          <Switch checked={active} onCheckedChange={setActive} />
        </div>
        <div>
          <p className="mb-1.5 text-[13px] font-bold">Pratinjau</p>
          <div className="overflow-hidden rounded-xl border border-line">
            <AnnouncementStrip item={{ title: title.trim(), body: body.trim(), level }} onDismiss={() => {}} />
          </div>
        </div>
        {error ? <p className="text-[13px] font-semibold text-danger">{error}</p> : null}
        <button type="submit" className="hidden" />
      </form>
    </Dialog>
  )
}
