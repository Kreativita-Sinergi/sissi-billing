import { useQueryClient } from '@tanstack/react-query'
import { AlertTriangle, Coffee, Plus, Search, ShoppingBag, X } from 'lucide-react'
import { motion } from 'motion/react'
import { useMemo, useState } from 'react'
import { errorMessage } from '@/api/client'
import { qk, useProducts } from '@/api/hooks'
import { Pill, type Tone } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { Card } from '@/components/ui/card'
import { Input } from '@/components/ui/input'
import { Chip, PageHeader, StatCard } from '@/components/ui/misc'
import { EmptyState, ErrorState, LoadingState } from '@/components/ui/states'
import { Fmt } from '@/lib/format'
import { cn } from '@/lib/utils'
import { useIsOwner } from '@/store/auth'
import type { Product } from '@/types/api'
import { stockLevel } from './catalog'
import { CardGrid, ProductIcon } from './parts'
import { ProductDialog } from './ProductDialog'

const ALL = 'Semua'

export default function ProductsPage() {
  const owner = useIsOwner()
  const qc = useQueryClient()
  const q = useProducts()
  const [category, setCategory] = useState(ALL)
  const [search, setSearch] = useState('')
  const [lowOnly, setLowOnly] = useState(false)
  const [editing, setEditing] = useState<{ product: Product | null } | null>(null)

  const products = useMemo(() => q.data ?? [], [q.data])
  const categories = useMemo(() => [ALL, ...new Set(products.map((p) => p.category))], [products])
  const lowStock = products.filter((p) => p.stock != null && p.stock <= 5).length
  const soldToday = products.reduce((a, p) => a + p.sold_today, 0)
  const visible = products.filter(
    (p) =>
      (category === ALL || p.category === category) &&
      p.name.toLowerCase().includes(search.trim().toLowerCase()) &&
      (!lowOnly || (p.stock != null && p.stock <= 5)),
  )

  return (
    <>
      <PageHeader
        title="Produk F&B"
        subtitle="Menu yang bisa dipesan pemain dari TV maupun dijual di kasir."
        actions={
          owner ? (
            <Button onClick={() => setEditing({ product: null })}>
              <Plus /> Tambah produk
            </Button>
          ) : null
        }
      />
      {q.isPending ? (
        <LoadingState />
      ) : q.isError ? (
        <ErrorState message={errorMessage(q.error)} onRetry={() => qc.invalidateQueries({ queryKey: qk.products })} />
      ) : (
        <>
          <div className="grid gap-4 sm:grid-cols-3">
            <StatCard label="Jumlah produk" value={Fmt.number(products.length)} icon={<Coffee />} hint={`${products.filter((p) => p.is_active).length} aktif di menu`} />
            <StatCard label="Terjual hari ini" value={`${Fmt.number(soldToday)} item`} icon={<ShoppingBag />} tone="bg-success-light text-success" />
            <button type="button" onClick={() => setLowOnly((v) => !v)} className="text-left" disabled={lowStock === 0 && !lowOnly}>
              <StatCard
                label="Stok menipis (≤5)"
                value={`${lowStock} produk`}
                icon={<AlertTriangle />}
                tone={lowStock > 0 ? 'bg-danger-light text-danger' : 'bg-surface-alt text-sub'}
                className={cn('h-full transition-all', lowStock > 0 && 'hover:border-danger/40', lowOnly && 'border-danger ring-2 ring-danger/15')}
                hint={lowStock > 0 ? (lowOnly ? 'Menampilkan stok menipis · klik untuk semua' : 'Klik untuk lihat produknya') : 'Semua stok aman'}
              />
            </button>
          </div>

          <div className="mt-5 mb-4 flex flex-wrap items-center gap-3">
            <div className="w-full max-w-[320px]">
              <Input icon={<Search />} placeholder="Cari produk…" value={search} onChange={(e) => setSearch(e.target.value)} />
            </div>
            <div className="flex flex-wrap gap-2">
              {categories.map((c) => (
                <Chip key={c} selected={category === c} onClick={() => setCategory(c)}>
                  {c}
                  <span className={cn('text-[11.5px]', category === c ? 'text-white/70' : 'text-muted')}>{c === ALL ? products.length : products.filter((p) => p.category === c).length}</span>
                </Chip>
              ))}
              {lowOnly ? (
                <Chip selected onClick={() => setLowOnly(false)} className="border-danger bg-danger">
                  Stok menipis <X />
                </Chip>
              ) : null}
            </div>
          </div>

          {visible.length === 0 ? (
            <Card>
              <EmptyState icon={<Coffee />} title="Produk tidak ditemukan" message={products.length === 0 && owner ? 'Tambahkan menu makanan & minuman pertama.' : 'Coba kata kunci atau kategori lain.'} />
            </Card>
          ) : (
            <CardGrid min={250}>
              {visible.map((p, i) => (
                <motion.div key={p.id} initial={{ opacity: 0, scale: 0.97 }} animate={{ opacity: 1, scale: 1 }} transition={{ delay: Math.min(i, 20) * 0.025, duration: 0.2 }}>
                  <ProductCard product={p} onClick={owner ? () => setEditing({ product: p }) : undefined} />
                </motion.div>
              ))}
            </CardGrid>
          )}
        </>
      )}
      <ProductDialog open={!!editing} onClose={() => setEditing(null)} product={editing?.product ?? null} />
    </>
  )
}

const STOCK_PILL: Record<ReturnType<typeof stockLevel>, Tone> = { free: 'info', out: 'danger', low: 'warning', ok: 'success' }

function ProductCard({ product: p, onClick }: { product: Product; onClick?: () => void }) {
  const level = stockLevel(p.stock)
  return (
    <Card
      onClick={onClick}
      className={cn(
        'flex h-full items-center gap-3.5 p-4 transition-all',
        onClick && 'cursor-pointer hover:-translate-y-0.5 hover:border-primary-soft hover:shadow-[0_14px_32px_-18px_rgb(241_112_44/0.55)]',
        !p.is_active && 'opacity-60',
      )}
    >
      <div className="grid size-[52px] shrink-0 place-items-center rounded-[14px] bg-primary-light text-primary">
        <ProductIcon category={p.category} className="size-6" />
      </div>
      <div className="min-w-0 flex-1">
        <p className="truncate text-[14.5px] font-extrabold">{p.name}</p>
        <p className="tabular text-[14px] font-bold text-primary-dark">{Fmt.rupiah(p.price)}</p>
        <div className="mt-1.5 flex flex-wrap gap-1.5">
          <Pill>{p.category || 'Lainnya'}</Pill>
          <Pill tone={STOCK_PILL[level]}>{level === 'free' ? 'Stok bebas' : level === 'out' ? 'Habis' : `Stok ${p.stock}`}</Pill>
          {p.sold_today > 0 ? <Pill tone="purple">{p.sold_today} terjual</Pill> : null}
          {!p.is_active ? <Pill>Nonaktif</Pill> : null}
        </div>
      </div>
    </Card>
  )
}
