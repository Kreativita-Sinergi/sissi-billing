import { CloudOff, KeyRound, Link2, RefreshCw, Unlink } from 'lucide-react'
import { useState } from 'react'
import { api } from '@/api/client'
import { Button } from '@/components/ui/button'
import { confirm } from '@/components/ui/confirm-store'
import { Field, Input } from '@/components/ui/input'
import { Fmt } from '@/lib/format'
import type { SyncCloudStatus, SyncLocalStatus, SyncStatus } from '@/types/sync'
import { KeyBox, Line } from './cloudSyncParts'
import type { SyncActions as Actions } from './useCloudSync'

/** Server LOKAL yang sedang mengirim datanya ke cloud. */
export function LocalView({ local, actions }: { local: SyncLocalStatus; actions: Actions }) {
  const { busy, run } = actions
  const disconnect = async () => {
    const ok = await confirm({
      title: 'Putuskan sinkron cloud?',
      message: 'Server ini berhenti mengirim data. Data di cloud tetap ada sampai disambungkan lagi.',
      confirmLabel: 'Putuskan',
      danger: true,
    })
    if (ok) await run(() => api.post<SyncStatus>('/sync/disconnect'), 'Sinkron cloud diputus')
  }
  return (
    <div className="space-y-3">
      <div className="rounded-xl bg-surface-alt px-3 py-2.5 text-[13px]">
        <Line k="Dikirim ke" v={local.cloud_url} />
        <Line k="Antrean" v={local.pending === 0 ? 'Kosong — semua terkirim' : `${local.pending} perubahan`} />
        <Line k="Terakhir terkirim" v={local.last_push_at ? Fmt.ago(local.last_push_at) : 'Belum'} />
        <Line k="Total terkirim" v={String(local.pushed_total)} />
      </div>
      {local.last_error && !local.online ? (
        <p className="rounded-xl bg-warning-light px-3 py-2 text-[12.5px] font-semibold text-warning-dark">
          {local.last_error}. Data aman di server lokal dan dikirim otomatis begitu cloud terjangkau.
        </p>
      ) : null}
      <div className="grid grid-cols-2 gap-2">
        <Button variant="outline" loading={busy} onClick={() => void run(() => api.post<SyncStatus>('/sync/resync'), 'Salinan penuh dikirim ulang')}>
          <RefreshCw /> Kirim ulang
        </Button>
        <Button variant="danger-soft" disabled={busy} onClick={disconnect}>
          <Unlink /> Putuskan
        </Button>
      </div>
    </div>
  )
}

/** Server CLOUD yang menerima data dari server lokal (mode pantau). */
export function CloudView({ cloud, actions }: { cloud: SyncCloudStatus; actions: Actions }) {
  const { busy, run, key, createKey } = actions
  const unlink = async () => {
    const ok = await confirm({
      title: 'Lepas server lokal?',
      message: 'Kunci dihapus dan rental di cloud kembali bisa diubah langsung. Server lokal tidak bisa mengirim lagi.',
      confirmLabel: 'Lepas',
      danger: true,
    })
    if (ok) await run(() => api.post('/sync/unlink'), 'Server lokal dilepas')
  }
  return (
    <div className="space-y-3">
      <div className="rounded-xl bg-info-light px-3 py-2.5 text-info">
        <p className="text-[13px] font-extrabold">{cloud.mirror ? 'Rental ini dipantau dari server lokal' : 'Kunci dibuat, menunggu server lokal'}</p>
        <p className="mt-0.5 text-[12.5px]">
          {cloud.mirror ? 'Data hanya bisa dilihat di sini. Ubah data lewat kasir di rental.' : 'Masukkan kunci di Pengaturan → Sinkron cloud pada server di rental.'}
        </p>
      </div>
      <div className="rounded-xl bg-surface-alt px-3 py-2.5 text-[13px]">
        <Line k="Terakhir menerima" v={cloud.last_push_at ? Fmt.ago(cloud.last_push_at) : 'Belum'} />
        <Line k="Dari IP" v={cloud.last_ip || '-'} />
        <Line k="Total diterima" v={String(cloud.pushed_total)} />
        <Line k="Kunci dibuat" v={cloud.created_at ? `${Fmt.ago(cloud.created_at)} · ${cloud.created_by}` : '-'} />
      </div>
      <KeyBox value={key} />
      <div className="grid grid-cols-2 gap-2">
        <Button variant="outline" loading={busy} onClick={() => void createKey(true)}>
          <KeyRound /> Kunci baru
        </Button>
        <Button variant="danger-soft" disabled={busy} onClick={unlink}>
          <CloudOff /> Lepas
        </Button>
      </div>
    </div>
  )
}

/** Belum disambungkan: buat kunci (cloud) atau masukkan kunci (lokal). */
export function SetupView({ actions }: { actions: Actions }) {
  const { busy, run, key, createKey } = actions
  const [url, setUrl] = useState('billing.sissi.id')
  const [input, setInput] = useState('')
  return (
    <div className="space-y-4">
      <div>
        <p className="text-[13.5px] font-extrabold">Ini server cloud?</p>
        <p className="mb-2 text-[12.5px] text-sub">Buat kunci, lalu masukkan di server lokal di rental.</p>
        <KeyBox value={key} />
        <Button variant="outline" className="w-full" loading={busy} onClick={() => void createKey(false)}>
          <KeyRound /> Buat kunci sinkron
        </Button>
      </div>
      <div className="border-t border-line pt-4">
        <p className="text-[13.5px] font-extrabold">Ini server lokal di rental?</p>
        <p className="mb-2 text-[12.5px] text-sub">Tempel kunci dari cloud. Semua data disalin, lalu setiap perubahan dikirim otomatis.</p>
        <div className="space-y-2.5">
          <Field label="Alamat server cloud">
            <Input value={url} onChange={(e) => setUrl(e.target.value)} placeholder="apibilling.sissi.id" />
          </Field>
          <Field label="Kunci sinkron">
            <Input value={input} onChange={(e) => setInput(e.target.value.trim())} placeholder="sbs_…" className="font-mono" />
          </Field>
          <Button
            className="w-full"
            loading={busy}
            disabled={!url || input.length < 10}
            onClick={() => void run(() => api.post<SyncStatus>('/sync/connect', { cloud_url: url, sync_key: input }), 'Tersambung ke cloud')}
          >
            <Link2 /> Sambungkan ke cloud
          </Button>
        </div>
      </div>
    </div>
  )
}
