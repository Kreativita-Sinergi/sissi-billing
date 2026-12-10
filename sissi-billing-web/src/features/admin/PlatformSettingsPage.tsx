import { useQueryClient } from '@tanstack/react-query'
import { AlertTriangle, Clock3, Lock, MessageCircle, Save, Tag } from 'lucide-react'
import { useState, type ReactNode } from 'react'
import { errorMessage } from '@/api/client'
import { Button } from '@/components/ui/button'
import { Card, SectionCard } from '@/components/ui/card'
import { confirm } from '@/components/ui/confirm-store'
import { Field, Input, Textarea } from '@/components/ui/input'
import { PageHeader, Switch } from '@/components/ui/misc'
import { ErrorState, LoadingState } from '@/components/ui/states'
import { toast } from '@/components/ui/toast'
import { useDocumentMeta } from '@/hooks/useDocumentMeta'
import { whatsappUrl } from '@/lib/contact'
import { Fmt } from '@/lib/format'
import type { PlatformSettings } from '@/types/api'
import { adminKeys, savePlatformSettings, usePlatformSettings, validContactWhatsapp } from './admin'

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/

/** Pengaturan platform: masa trial, kontak, harga di halaman depan, dan pemblokiran. */
export default function PlatformSettingsPage() {
  useDocumentMeta('Pengaturan platform — Admin Sissi')
  const q = usePlatformSettings()
  return (
    <div className="min-w-0">
      <PageHeader title="Pengaturan platform" subtitle="Berlaku untuk semua rental dan halaman depan billing.sissi.id." />
      {q.isPending ? (
        <LoadingState className="h-[260px]" />
      ) : q.isError && !q.data ? (
        <Card>
          <ErrorState message={errorMessage(q.error)} onRetry={() => void q.refetch()} />
        </Card>
      ) : q.data ? (
        // key: isian mulai ulang dari data server setiap kali tersimpan.
        <SettingsForm key={q.data.updated_at ?? 'baru'} initial={q.data} />
      ) : null}
    </div>
  )
}

function Row({ title, hint, children }: { title: string; hint?: ReactNode; children: ReactNode }) {
  return (
    <div className="flex items-start justify-between gap-4 rounded-xl border border-line px-3.5 py-3">
      <div className="min-w-0">
        <p className="text-[14px] font-bold">{title}</p>
        {hint ? <div className="mt-0.5 text-[12.5px] text-sub">{hint}</div> : null}
      </div>
      <div className="shrink-0 pt-0.5">{children}</div>
    </div>
  )
}

function SettingsForm({ initial }: { initial: PlatformSettings }) {
  const qc = useQueryClient()
  const [trialDays, setTrialDays] = useState(String(initial.trial_days))
  const [wa, setWa] = useState(initial.contact_whatsapp)
  const [email, setEmail] = useState(initial.contact_email)
  const [note, setNote] = useState(initial.pricing_note)
  const [showPricing, setShowPricing] = useState(initial.show_pricing)
  const [enforce, setEnforce] = useState(initial.enforce_expiry)
  const [saving, setSaving] = useState(false)
  const [error, setError] = useState<string | null>(null)

  const days = Number(trialDays)
  const daysOk = Number.isInteger(days) && days >= 1 && days <= 365
  const waOk = validContactWhatsapp(wa)
  const emailOk = !email.trim() || EMAIL_RE.test(email.trim())
  const dirty =
    trialDays !== String(initial.trial_days) || wa !== initial.contact_whatsapp || email !== initial.contact_email ||
    note !== initial.pricing_note || showPricing !== initial.show_pricing || enforce !== initial.enforce_expiry
  const waLinkPreview = whatsappUrl(wa)

  const toggleEnforce = async (v: boolean) => {
    if (v) {
      const ok = await confirm({
        title: 'Blokir rental yang trial/langganannya habis?',
        message: 'Setelah disimpan, rental dengan trial habis atau langganan habis tidak bisa lagi memulai sesi, mencatat transaksi, atau mengubah data (402). Mereka tetap bisa login dan melihat data.',
        confirmLabel: 'Ya, nyalakan',
        danger: true,
      })
      if (!ok) return
    }
    setEnforce(v)
  }

  const submit = async () => {
    if (!daysOk) return setError('Lama trial harus 1–365 hari')
    if (!waOk) return setError('Nomor WhatsApp harus diawali 08 atau 62 (9–15 angka)')
    if (!emailOk) return setError('Email kontak tidak valid')
    setSaving(true)
    setError(null)
    try {
      await savePlatformSettings({
        trial_days: days, contact_whatsapp: wa.trim(), contact_email: email.trim(), pricing_note: note.trim(), show_pricing: showPricing, enforce_expiry: enforce,
      })
      toast.success('Pengaturan disimpan', 'Halaman depan memakai nilai baru dalam beberapa menit.')
      await qc.invalidateQueries({ queryKey: adminKeys.root })
    } catch (e) {
      setError(errorMessage(e))
    } finally {
      setSaving(false)
    }
  }

  return (
    <form
      className="grid gap-4 xl:grid-cols-2"
      onSubmit={(e) => {
        e.preventDefault()
        void submit()
      }}
    >
      <SectionCard title="Masa uji coba" subtitle="Untuk rental yang baru mendaftar" icon={<Clock3 />}>
        <Field label="Lama trial (hari)" hint="Tidak mengubah rental yang sudah terdaftar. Juga dipakai di teks halaman depan." error={trialDays && !daysOk ? 'Isi 1–365' : undefined}>
          <Input type="number" min={1} max={365} className="max-w-[160px]" value={trialDays} onChange={(e) => setTrialDays(e.target.value)} />
        </Field>
      </SectionCard>

      <SectionCard title="Kontak Sissi" subtitle="Tombol “Hubungi kami” di halaman depan dan banner rental" icon={<MessageCircle />}>
        <div className="space-y-3.5">
          <Field label="WhatsApp" hint={waLinkPreview ? `Tautan: ${waLinkPreview}` : 'Format 08… atau 62…; kosong = tidak ditampilkan'} error={!waOk ? 'Harus diawali 08 atau 62, 9–15 angka' : undefined}>
            <Input value={wa} inputMode="tel" placeholder="0812xxxxxxx" onChange={(e) => setWa(e.target.value)} />
          </Field>
          <Field label="Email" error={!emailOk ? 'Email tidak valid' : undefined}>
            <Input type="email" value={email} placeholder="halo@sissi.id" onChange={(e) => setEmail(e.target.value)} />
          </Field>
        </div>
      </SectionCard>

      <SectionCard title="Harga di halaman depan" subtitle="Bagian “Harga” billing.sissi.id" icon={<Tag />}>
        <div className="space-y-3.5">
          <Row title="Tampilkan catatan harga" hint="Mati = pengunjung diminta menghubungi kami untuk harga.">
            <Switch checked={showPricing} onCheckedChange={setShowPricing} />
          </Row>
          <Field label="Catatan harga" hint={`${note.length}/1000 · mis. "Mulai Rp99.000/bulan per rental, bebas jumlah stasiun."`}>
            <Textarea value={note} maxLength={1000} rows={3} onChange={(e) => setNote(e.target.value)} />
          </Field>
        </div>
      </SectionCard>

      <SectionCard title="Pemblokiran" subtitle="Apa yang terjadi saat trial atau langganan habis" icon={<Lock />}>
        <Row
          title="Blokir trial & langganan habis"
          hint={
            <>
              Menyala: rental yang habis hanya bisa melihat data (kode 402 <code>TRIAL_EXPIRED</code> / <code>SUBSCRIPTION_EXPIRED</code> untuk perubahan).
              Mati (bawaan): hanya ditandai di aplikasi.
            </>
          }
        >
          <Switch checked={enforce} onCheckedChange={(v) => void toggleEnforce(v)} />
        </Row>
        {enforce && !initial.enforce_expiry ? (
          <p className="mt-3 flex gap-2 rounded-xl bg-danger-light px-3 py-2.5 text-[13px] font-semibold text-danger">
            <AlertTriangle className="mt-0.5 size-4 shrink-0" /> Rental yang sudah habis langsung terblokir setelah disimpan. Pastikan pembayaran yang masuk sudah dicatat.
          </p>
        ) : null}
        {initial.enforce_env_override ? (
          <p className="mt-3 flex gap-2 rounded-xl bg-warning-light px-3 py-2.5 text-[13px] font-semibold text-[#8A5A12]">
            <AlertTriangle className="mt-0.5 size-4 shrink-0" /> Server dijalankan dengan TRIAL_ENFORCE=true, jadi pemblokiran selalu menyala apa pun pilihan di sini.
          </p>
        ) : null}
      </SectionCard>

      <div className="flex flex-col gap-3 xl:col-span-2 sm:flex-row sm:items-center">
        <p className="min-w-0 flex-1 text-[12.5px] text-sub">
          {initial.updated_at ? `Terakhir diubah ${Fmt.dateTime(initial.updated_at)}${initial.updated_by ? ` oleh ${initial.updated_by}` : ''}.` : 'Belum pernah diubah — memakai nilai bawaan server.'}
        </p>
        {error ? <p className="text-[13px] font-semibold text-danger">{error}</p> : null}
        <Button type="submit" loading={saving} disabled={!dirty}>
          {saving ? null : <Save />} Simpan pengaturan
        </Button>
      </div>
    </form>
  )
}
