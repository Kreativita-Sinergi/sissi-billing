import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { Check, ImageUp, Save, Sparkles, Trash2, Tv } from 'lucide-react'
import { useRef, useState, type CSSProperties } from 'react'
import { api, errorMessage } from '@/api/client'
import { qk, useSettings } from '@/api/hooks'
import { Button } from '@/components/ui/button'
import { SectionCard } from '@/components/ui/card'
import { confirm } from '@/components/ui/confirm-store'
import { ErrorState, LoadingState } from '@/components/ui/states'
import { toast } from '@/components/ui/toast'
import { Fmt } from '@/lib/format'
import { fileToTvBackground } from '@/lib/image'
import { cn } from '@/lib/utils'
import { useIsOwner } from '@/store/auth'
import type { TvBackground } from '@/types/api'

const CUSTOM = 'custom'

/** Nama gambar bawaan (id dari server; berkasnya public/tv-backgrounds/<id>.jpg). */
const PRESET_LABELS: Record<string, string> = {
  nebula: 'Nebula',
  retro: 'Retro',
  senja: 'Senja',
  samudra: 'Samudra',
  pegunungan: 'Pegunungan',
  kota: 'Kota malam',
  karbon: 'Karbon',
  aurora: 'Aurora',
}
const presetLabel = (id: string) => PRESET_LABELS[id] ?? id.charAt(0).toUpperCase() + id.slice(1)
const presetUrl = (id: string) => `/tv-backgrounds/${id}.jpg`

/** Padanan animasi bawaan TV: arang dengan pendar jingga. */
const DEFAULT_LOOK: CSSProperties = {
  background:
    'radial-gradient(ellipse 60% 70% at 22% 28%, color-mix(in srgb, var(--color-primary) 32%, transparent), transparent 70%),' +
    'radial-gradient(ellipse 50% 60% at 80% 76%, color-mix(in srgb, var(--color-primary) 20%, transparent), transparent 70%),' +
    'linear-gradient(135deg, var(--color-charcoal), var(--color-charcoal-deep))',
}

/**
 * Background layar TV: animasi bawaan, gambar bawaan Sissi, atau gambar
 * upload rental. Berlaku untuk semua TV dan langsung berganti saat disimpan.
 */
export function TvBackgroundCard() {
  const q = useQuery({ queryKey: qk.tvBackground, queryFn: () => api.get<TvBackground>('/settings/tv-background'), staleTime: 10 * 60_000 })
  return (
    <SectionCard title="Background TV" subtitle="Tampil di layar TV semua stasiun" icon={<Tv />}>
      {q.isPending ? (
        <LoadingState className="py-10" />
      ) : q.isError ? (
        <ErrorState message={errorMessage(q.error)} onRetry={() => void q.refetch()} />
      ) : (
        <TvBackgroundBody key={`${q.data.background}|${q.data.dim}|${q.data.image_updated_at ?? ''}`} data={q.data} />
      )}
    </SectionCard>
  )
}

function TvBackgroundBody({ data }: { data: TvBackground }) {
  const owner = useIsOwner()
  const qc = useQueryClient()
  const input = useRef<HTMLInputElement>(null)
  const [selected, setSelected] = useState(data.background)
  const [dim, setDim] = useState(data.dim)
  // Gambar baru yang belum disimpan.
  const [pending, setPending] = useState('')
  const [reading, setReading] = useState(false)
  const image = pending || data.image
  const dirty = selected !== data.background || dim !== data.dim || pending !== ''

  const done = (res: TvBackground) => {
    qc.setQueryData(qk.tvBackground, res)
    void qc.invalidateQueries({ queryKey: qk.settings, exact: true })
  }
  const save = useMutation({
    mutationFn: () => api.put<TvBackground>('/settings/tv-background', { background: selected, dim, image: pending }),
    onSuccess: (res) => {
      done(res)
      toast.success('Background TV disimpan', 'TV yang menyala langsung berganti.')
    },
    onError: (e) => toast.error('Gagal menyimpan background', errorMessage(e)),
  })
  const removeImage = useMutation({
    mutationFn: () => api.del<TvBackground>('/settings/tv-background/image'),
    onSuccess: (res) => {
      done(res)
      toast.success('Gambar background dihapus')
    },
    onError: (e) => toast.error('Gagal menghapus gambar', errorMessage(e)),
  })

  const pick = async (file?: File | null) => {
    if (!file) return
    setReading(true)
    try {
      setPending(await fileToTvBackground(file))
      setSelected(CUSTOM)
    } catch (e) {
      toast.error('Gambar tidak bisa dipakai', errorMessage(e))
    } finally {
      setReading(false)
    }
  }

  const choose = (id: string) => {
    if (!owner) return
    if (id === CUSTOM && !image) input.current?.click()
    else setSelected(id)
  }

  const remove = async () => {
    if (pending && !data.image) {
      setPending('')
      setSelected(data.background === CUSTOM ? '' : data.background)
      return
    }
    const using = data.background === CUSTOM
    if (
      await confirm({
        title: 'Hapus gambar background?',
        message: using ? 'TV yang memakainya kembali ke animasi bawaan.' : 'Gambar upload dihapus dari server.',
        confirmLabel: 'Hapus',
        danger: true,
      })
    )
      removeImage.mutate()
  }

  const previewUrl = selected === CUSTOM ? image : selected ? presetUrl(selected) : ''
  const busy = save.isPending || removeImage.isPending

  return (
    <div className="@container space-y-4">
      <TvPreview url={previewUrl} dim={previewUrl ? dim : 0} />

      <div className="grid grid-cols-3 gap-2.5 @md:grid-cols-5">
        <Tile label="Animasi" active={selected === ''} disabled={!owner} onClick={() => choose('')}>
          <div className="size-full" style={DEFAULT_LOOK} />
          <Sparkles className="absolute top-1.5 left-1.5 size-3.5 text-white/80" />
        </Tile>
        {data.presets.map((id) => (
          <Tile key={id} label={presetLabel(id)} active={selected === id} disabled={!owner} onClick={() => choose(id)}>
            <img src={presetUrl(id)} alt="" className="size-full object-cover" loading="lazy" draggable={false} />
          </Tile>
        ))}
        <Tile label="Gambar sendiri" active={selected === CUSTOM} disabled={!owner && !image} onClick={() => choose(CUSTOM)}>
          {image ? (
            <img src={image} alt="" className="size-full object-cover" draggable={false} />
          ) : (
            <div className="grid size-full place-items-center border-2 border-dashed border-line-strong bg-surface-alt text-sub">
              <ImageUp className="size-5" />
            </div>
          )}
        </Tile>
      </div>

      <div className={cn('rounded-xl border border-line px-4 py-3', !previewUrl && 'opacity-60')}>
        <div className="flex items-center justify-between gap-3">
          <div>
            <p className="text-[14px] font-bold">Gelapkan gambar</p>
            <p className="text-[12.5px] text-sub">Supaya tulisan di TV tetap terbaca. Tidak berlaku untuk animasi.</p>
          </div>
          <span className="tabular shrink-0 text-[14px] font-extrabold">{dim}%</span>
        </div>
        <input
          type="range"
          min={0}
          max={80}
          step={5}
          value={dim}
          disabled={!owner || !previewUrl}
          onChange={(e) => setDim(Number(e.target.value))}
          aria-label="Gelapkan gambar"
          style={{ background: `linear-gradient(to right, var(--color-primary) ${(dim * 100) / 80}%, var(--color-line) ${(dim * 100) / 80}%)` }}
          className="mt-3 h-1.5 w-full cursor-pointer appearance-none rounded-full accent-primary disabled:cursor-default [&::-webkit-slider-thumb]:size-[18px] [&::-webkit-slider-thumb]:appearance-none [&::-webkit-slider-thumb]:rounded-full [&::-webkit-slider-thumb]:border-[3px] [&::-webkit-slider-thumb]:border-white [&::-webkit-slider-thumb]:bg-primary [&::-webkit-slider-thumb]:shadow-[0_1px_4px_rgb(41_46_49/0.35)]"
        />
      </div>

      {owner ? (
        <div className="flex flex-wrap items-center gap-2">
          <Button variant="outline" size="sm" loading={reading} disabled={busy} onClick={() => input.current?.click()}>
            <ImageUp /> {image ? 'Ganti gambar' : 'Upload gambar'}
          </Button>
          {image ? (
            <Button variant="ghost" size="sm" className="text-danger" disabled={busy || reading} onClick={remove}>
              <Trash2 /> Hapus gambar
            </Button>
          ) : null}
          <span className="min-w-0 flex-1 truncate text-[12px] text-muted">
            {pending ? 'Gambar baru belum disimpan' : data.image_updated_at ? `Gambar diunggah ${Fmt.ago(data.image_updated_at)}` : 'JPG / PNG, sebaiknya mendatar 16:9'}
          </span>
          <Button size="sm" loading={save.isPending} disabled={!dirty || removeImage.isPending || reading} onClick={() => save.mutate()}>
            <Save /> Simpan
          </Button>
        </div>
      ) : (
        <p className="text-[12px] text-muted">Hanya pemilik yang bisa mengganti background TV.</p>
      )}
      <input
        ref={input}
        type="file"
        accept="image/png,image/jpeg,image/webp"
        className="hidden"
        onChange={(e) => (void pick(e.target.files?.[0]), (e.target.value = ''))}
      />
    </div>
  )
}

function Tile({ label, active, disabled, onClick, children }: { label: string; active: boolean; disabled?: boolean; onClick: () => void; children: React.ReactNode }) {
  return (
    <button type="button" disabled={disabled} onClick={onClick} className="group min-w-0 text-left disabled:cursor-default" aria-pressed={active}>
      <div
        className={cn(
          'relative aspect-video overflow-hidden rounded-lg ring-2 ring-offset-2 transition-all',
          active ? 'ring-primary' : 'ring-transparent group-enabled:group-hover:ring-line-strong',
        )}
      >
        {children}
        {active ? (
          <span className="absolute right-1 bottom-1 grid size-5 place-items-center rounded-full bg-primary-dark text-white">
            <Check className="size-3.5" strokeWidth={3} />
          </span>
        ) : null}
      </div>
      <p className={cn('mt-1.5 truncate text-[12px]', active ? 'font-extrabold text-ink' : 'font-semibold text-sub')}>{label}</p>
    </button>
  )
}

/** Tiruan kasar layar TV "Siap dimainkan" untuk menilai keterbacaan. */
function TvPreview({ url, dim }: { url: string; dim: number }) {
  const name = useSettings().data?.business_name || 'Rental Anda'
  return (
    <div className="@container relative aspect-video overflow-hidden rounded-xl bg-charcoal-deep text-white shadow-[0_8px_24px_rgb(28_32_35/0.25)]">
      {url ? <img src={url} alt="" className="absolute inset-0 size-full object-cover" draggable={false} /> : <div className="absolute inset-0" style={DEFAULT_LOOK} />}
      <div className="absolute inset-0 bg-black" style={{ opacity: dim / 100 }} />
      <div className="absolute inset-0 flex flex-col p-[4.5%]">
        <div className="flex items-center justify-between text-[clamp(8px,1.6cqw,12px)] font-bold">
          <span className="truncate">
            <span className="text-primary">sissi</span>
            <span className="mx-2 text-white/40">|</span>
            {name}
          </span>
          <span className="tabular text-white/80">20:40</span>
        </div>
        <div className="flex flex-1 items-center justify-between gap-4">
          <div>
            <p className="text-[clamp(7px,1.2cqw,10px)] font-bold tracking-[0.2em] text-white/60">STASIUN</p>
            <p className="text-[clamp(22px,6.5cqw,52px)] leading-none font-extrabold tracking-tight">TV 01</p>
            <span className="mt-2 inline-block rounded-full bg-primary/90 px-2.5 py-0.5 text-[clamp(7px,1.2cqw,10px)] font-bold">Siap dimainkan</span>
          </div>
          <div className="rounded-xl border border-white/15 bg-white/10 px-3 py-2 backdrop-blur-md">
            <p className="text-[clamp(7px,1.1cqw,9px)] text-white/70">Main bebas</p>
            <p className="tabular text-[clamp(10px,2cqw,16px)] font-extrabold">{Fmt.rupiah(8000)}/jam</p>
          </div>
        </div>
      </div>
    </div>
  )
}
