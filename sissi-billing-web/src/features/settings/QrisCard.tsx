import { useMutation, useQueryClient } from '@tanstack/react-query'
import { ImageUp, QrCode, Trash2 } from 'lucide-react'
import { useRef, useState } from 'react'
import { api, errorMessage } from '@/api/client'
import { qk, useQris } from '@/api/hooks'
import { Button } from '@/components/ui/button'
import { SectionCard } from '@/components/ui/card'
import { confirm } from '@/components/ui/confirm-store'
import { LoadingState } from '@/components/ui/states'
import { toast } from '@/components/ui/toast'
import { Fmt } from '@/lib/format'
import { fileToDataUrl } from '@/lib/image'
import { cn } from '@/lib/utils'
import { useIsOwner } from '@/store/auth'
import type { Qris } from '@/types/api'

/**
 * Gambar QRIS statis rental. Tampil di dialog bayar saat metode QRIS dipilih,
 * supaya pelanggan bisa memindai langsung dari layar kasir.
 */
export function QrisCard() {
  const owner = useIsOwner()
  const qc = useQueryClient()
  const q = useQris()
  const input = useRef<HTMLInputElement>(null)
  const [dragging, setDragging] = useState(false)

  const save = useMutation({
    mutationFn: (image: string) => (image ? api.put<Qris>('/settings/qris', { image }) : api.del<unknown>('/settings/qris')),
    onSuccess: (_, image) => {
      void qc.invalidateQueries({ queryKey: qk.settings })
      toast.success(image ? 'QRIS disimpan' : 'QRIS dihapus', image ? 'Tampil di dialog bayar saat memilih QRIS.' : undefined)
    },
    onError: (e) => toast.error('Gagal menyimpan QRIS', errorMessage(e)),
  })

  const pick = async (file?: File | null) => {
    if (!file) return
    try {
      save.mutate(await fileToDataUrl(file))
    } catch (e) {
      toast.error('Gambar tidak bisa dipakai', errorMessage(e))
    }
  }

  const remove = async () => {
    if (await confirm({ title: 'Hapus gambar QRIS?', message: 'Metode QRIS tetap bisa dipilih, tapi QR tidak tampil di dialog bayar.', confirmLabel: 'Hapus', danger: true })) save.mutate('')
  }

  const image = q.data?.image ?? ''
  return (
    <SectionCard title="QRIS pembayaran" subtitle="Ditampilkan ke pelanggan saat bayar dengan QRIS" icon={<QrCode />}>
      {q.isPending ? (
        <LoadingState className="py-8" />
      ) : (
        <div
          onDragOver={(e) => owner && (e.preventDefault(), setDragging(true))}
          onDragLeave={() => setDragging(false)}
          onDrop={(e) => {
            if (!owner) return
            e.preventDefault()
            setDragging(false)
            void pick(e.dataTransfer.files[0])
          }}
          className={cn('flex items-center gap-4 rounded-2xl border-2 border-dashed p-3 transition-colors', dragging ? 'border-primary bg-peach' : 'border-line')}
        >
          <div className="grid size-28 shrink-0 place-items-center overflow-hidden rounded-xl bg-surface-alt">
            {image ? <img src={image} alt="QRIS" className="size-full object-contain" /> : <QrCode className="size-10 text-muted" />}
          </div>
          <div className="min-w-0 flex-1">
            {image ? (
              <>
                <p className="text-[14px] font-extrabold">QRIS aktif</p>
                <p className="text-[12.5px] text-sub">{q.data?.updated_at ? `Diperbarui ${Fmt.ago(q.data.updated_at)}` : 'Siap dipakai'}</p>
              </>
            ) : (
              <>
                <p className="text-[14px] font-extrabold">Belum ada QRIS</p>
                <p className="text-[12.5px] text-sub">Upload gambar QRIS statis dari bank / e-wallet rental (PNG atau JPG).</p>
              </>
            )}
            {owner ? (
              <div className="mt-2.5 flex flex-wrap gap-2">
                <Button size="sm" variant={image ? 'outline' : 'primary'} loading={save.isPending} onClick={() => input.current?.click()}>
                  <ImageUp /> {image ? 'Ganti' : 'Upload QRIS'}
                </Button>
                {image ? (
                  <Button size="sm" variant="ghost" className="text-danger" disabled={save.isPending} onClick={remove}>
                    <Trash2 /> Hapus
                  </Button>
                ) : null}
              </div>
            ) : (
              <p className="mt-2 text-[12px] text-muted">Hanya pemilik yang bisa mengganti QRIS.</p>
            )}
          </div>
          <input ref={input} type="file" accept="image/png,image/jpeg,image/webp" className="hidden" onChange={(e) => (void pick(e.target.files?.[0]), (e.target.value = ''))} />
        </div>
      )}
    </SectionCard>
  )
}
