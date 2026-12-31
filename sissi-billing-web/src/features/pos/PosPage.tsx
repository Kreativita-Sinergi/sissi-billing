import { useQueryClient } from '@tanstack/react-query'
import { ChevronUp, Coffee, Minus, Plus, Search, ShoppingBag, Trash2, UserRound, Wallet, X } from 'lucide-react'
import { AnimatePresence, motion } from 'motion/react'
import { useMemo, useRef, useState } from 'react'
import { api, errorMessage } from '@/api/client'
import { qk, useProducts } from '@/api/hooks'
import { PaymentDialog, type BillLine, type PayInput } from '@/components/PaymentDialog'
import { Button } from '@/components/ui/button'
import { Card } from '@/components/ui/card'
import { Dialog } from '@/components/ui/dialog'
import { Input } from '@/components/ui/input'
import { Chip, PageHeader } from '@/components/ui/misc'
import { EmptyState, ErrorState, LoadingState } from '@/components/ui/states'
import { toast } from '@/components/ui/toast'
import { Fmt } from '@/lib/format'
import type { Product, Transaction } from '@/types/api'
import { ProductTile } from './ProductTile'

const ALL = 'Semua'

/** `md` ke atas: panel pesanan di samping produk. Di bawahnya (HP): bilah + lembar. */
const isWide = () => window.matchMedia('(min-width: 768px)').matches

/**
 * Kasir F&B: jual makanan & minuman ke pembeli yang tidak sedang main
 * (pesanan untuk pemain dimasukkan lewat Monitor → Pesan F&B).
 */
export default function PosPage() {
  const qc = useQueryClient()
  const q = useProducts()
  const [cart, setCart] = useState<Record<string, number>>({})
  const [customer, setCustomer] = useState('')
  const [category, setCategory] = useState(ALL)
  const [search, setSearch] = useState('')
  const [paying, setPaying] = useState(false)
  const [cartOpen, setCartOpen] = useState(false)
  const searchRef = useRef<HTMLInputElement>(null)

  const products = useMemo(() => (q.data ?? []).filter((p) => p.is_active), [q.data])
  const byId = useMemo(() => new Map(products.map((p) => [p.id, p])), [products])
  const categories = useMemo(() => [ALL, ...new Set(products.map((p) => p.category))], [products])
  const visible = products.filter((p) => (category === ALL || p.category === category) && p.name.toLowerCase().includes(search.trim().toLowerCase()))

  const entries = Object.entries(cart).flatMap(([id, qty]) => {
    const p = byId.get(id)
    return p ? [{ product: p, qty }] : []
  })
  const total = entries.reduce((a, e) => a + e.product.price * e.qty, 0)
  const count = entries.reduce((a, e) => a + e.qty, 0)

  const setQty = (id: string, qty: number) =>
    setCart((c) => {
      const next = { ...c }
      if (qty <= 0) delete next[id]
      else next[id] = qty
      return next
    })

  const addFirstMatch = () => {
    const p = visible.find((x) => x.stock == null || x.stock > (cart[x.id] ?? 0))
    if (visible.length === 1 && p) {
      setQty(p.id, (cart[p.id] ?? 0) + 1)
      setSearch('')
    }
  }

  const lines: BillLine[] = entries.map((e) => ({ label: `${e.qty}× ${e.product.name}`, amount: e.product.price * e.qty, caption: `@ ${Fmt.rupiah(e.product.price)}` }))

  const pay = (input: PayInput) =>
    api.post<Transaction>('/transactions/sale', {
      items: entries.map((e) => ({ product_id: e.product.id, qty: e.qty })),
      customer_name: customer.trim(),
      discount: input.discount,
      payment_method: input.method,
      paid: input.paid,
      ...(input.memberId ? { member_id: input.memberId } : {}),
      ...(input.redeemPoints && input.redeemPoints > 0 ? { redeem_points: input.redeemPoints } : {}),
    })

  const onDone = (trx: Transaction) => {
    toast.success(`Penjualan ${Fmt.rupiah(trx.total)} tersimpan`, trx.number)
    setCart({})
    setCustomer('')
    void qc.invalidateQueries({ queryKey: qk.products })
    // Di HP fokus otomatis membuka keyboard layar dan menutupi produk.
    if (isWide()) searchRef.current?.focus()
  }

  return (
    <div className="flex h-[calc(100dvh-128px)] min-h-[560px] flex-col">
      <PageHeader title="Kasir F&B" subtitle="Jual makanan & minuman langsung. Untuk pemain, tambahkan lewat Monitor agar masuk tagihan sesi." />
      {q.isPending ? (
        <LoadingState />
      ) : q.isError ? (
        <ErrorState message={errorMessage(q.error)} onRetry={() => qc.invalidateQueries({ queryKey: qk.products })} />
      ) : (
        <div className="flex min-h-0 flex-1 gap-[22px]">
          <div className="flex min-w-0 flex-1 flex-col">
            <Input
              ref={searchRef}
              icon={<Search />}
              placeholder="Cari menu…"
              value={search}
              autoFocus={isWide()}
              onChange={(e) => setSearch(e.target.value)}
              onKeyDown={(e) => {
                if (e.key === 'Enter') addFirstMatch()
                if (e.key === 'Escape') setSearch('')
              }}
            />
            <div className="mt-3 flex flex-wrap gap-2">
              {categories.map((c) => (
                <Chip key={c} selected={category === c} onClick={() => setCategory(c)}>
                  {c}
                </Chip>
              ))}
            </div>
            <div className="thin-scroll -mx-1 mt-3.5 min-h-0 flex-1 overflow-y-auto px-1 pt-1 pb-4">
              {visible.length === 0 ? (
                <EmptyState icon={<Coffee />} title="Produk tidak ditemukan" message={products.length === 0 ? 'Belum ada produk aktif. Tambahkan di menu Produk F&B.' : 'Coba kata kunci atau kategori lain.'} />
              ) : (
                <div className="grid grid-cols-[repeat(auto-fill,minmax(145px,1fr))] gap-2.5 md:grid-cols-[repeat(auto-fill,minmax(170px,1fr))]">
                  {visible.map((p, i) => (
                    <motion.div key={p.id} initial={{ opacity: 0, scale: 0.96 }} animate={{ opacity: 1, scale: 1 }} transition={{ delay: Math.min(i, 24) * 0.02, duration: 0.2 }}>
                      <ProductTile product={p} qty={cart[p.id] ?? 0} onChange={(qty) => setQty(p.id, qty)} />
                    </motion.div>
                  ))}
                </div>
              )}
            </div>
          </div>

          <Card className="mb-4 hidden w-[320px] shrink-0 flex-col p-[18px] md:flex lg:w-[360px]">
            <div className="flex items-center gap-2.5">
              <ShoppingBag className="size-5 text-primary" />
              <p className="flex-1 text-[16px] font-extrabold">Pesanan</p>
              {entries.length > 0 ? <ClearButton onClick={() => setCart({})} /> : null}
            </div>
            <div className="mt-3">
              <CustomerInput value={customer} onChange={setCustomer} />
            </div>
            <div className="thin-scroll -mx-1 mt-3 min-h-0 flex-1 overflow-y-auto px-1">
              <CartItems entries={entries} onQty={setQty} />
            </div>
            <div className="my-3 border-t border-line" />
            <CartTotal count={count} total={total} />
            <Button size="lg" className="mt-3.5 h-[52px] w-full" disabled={entries.length === 0} onClick={() => setPaying(true)}>
              <Wallet /> Bayar
            </Button>
          </Card>
        </div>
      )}
      {count > 0 ? (
        <Button size="lg" className="sticky bottom-0 z-10 h-14 w-full justify-between md:hidden" aria-haspopup="dialog" onClick={() => setCartOpen(true)}>
          <span className="flex items-center gap-2">
            <ShoppingBag /> {count} item
          </span>
          <span className="flex items-center gap-2">
            <span className="tabular">{Fmt.rupiah(total)}</span> <ChevronUp />
          </span>
        </Button>
      ) : null}
      <Dialog
        open={cartOpen}
        onOpenChange={setCartOpen}
        title="Pesanan"
        subtitle={`${count} item`}
        icon={<ShoppingBag />}
        actions={
          <Button
            size="lg"
            disabled={entries.length === 0}
            onClick={() => {
              setCartOpen(false)
              setPaying(true)
            }}
          >
            <Wallet /> Bayar {Fmt.rupiah(total)}
          </Button>
        }
      >
        <CustomerInput value={customer} onChange={setCustomer} />
        <div className="mt-2">
          <CartItems entries={entries} onQty={setQty} />
        </div>
        {entries.length > 0 ? (
          <div className="mt-1 flex justify-end">
            <ClearButton onClick={() => setCart({})} />
          </div>
        ) : null}
      </Dialog>
      <PaymentDialog
        open={paying}
        onOpenChange={setPaying}
        title="Bayar pesanan F&B"
        subtitle={customer.trim() || 'Pembeli umum'}
        lines={lines}
        onPay={pay}
        onDone={onDone}
      />
    </div>
  )
}

function ClearButton({ onClick }: { onClick: () => void }) {
  return (
    <Button variant="ghost" size="sm" onClick={onClick}>
      <Trash2 /> Kosongkan
    </Button>
  )
}

function CustomerInput({ value, onChange }: { value: string; onChange: (v: string) => void }) {
  return <Input icon={<UserRound />} placeholder="Nama pembeli (opsional)" aria-label="Nama pembeli (opsional)" value={value} onChange={(e) => onChange(e.target.value)} maxLength={60} />
}

function CartTotal({ count, total }: { count: number; total: number }) {
  return (
    <div className="flex items-baseline">
      <span className="flex-1 text-[13.5px] text-sub">{count} item</span>
      <motion.span key={total} initial={{ opacity: 0.4, y: -4 }} animate={{ opacity: 1, y: 0 }} className="tabular text-[24px] font-extrabold text-primary-dark">
        {Fmt.rupiah(total)}
      </motion.span>
    </div>
  )
}

/** Isi keranjang: dipakai panel samping dan lembar pesanan di HP. */
function CartItems({ entries, onQty }: { entries: { product: Product; qty: number }[]; onQty: (id: string, qty: number) => void }) {
  if (entries.length === 0) return <EmptyState icon={<ShoppingBag />} title="Belum ada item" message="Pilih produk untuk menambahkan." className="py-10" />
  return (
    <AnimatePresence initial={false}>
      {entries.map(({ product: p, qty }) => {
        const max = p.stock ?? 999
        return (
          <motion.div
            key={p.id}
            layout
            initial={{ opacity: 0, x: 16 }}
            animate={{ opacity: 1, x: 0 }}
            exit={{ opacity: 0, x: 16, height: 0 }}
            transition={{ duration: 0.18 }}
            className="flex items-center gap-2.5 border-b border-line py-2 last:border-0"
          >
            <div className="min-w-0 flex-1">
              <p className="truncate text-[13.5px] font-semibold">{p.name}</p>
              <p className="tabular text-[12px] text-muted">@ {Fmt.rupiah(p.price)}</p>
            </div>
            <div className="flex items-center rounded-full bg-primary-light p-0.5">
              <QtyBtn label="Kurangi" onClick={() => onQty(p.id, qty - 1)}><Minus /></QtyBtn>
              <span className="tabular w-7 text-center text-[13.5px] font-extrabold text-primary-dark">{qty}</span>
              <QtyBtn label="Tambah" disabled={qty >= max} onClick={() => onQty(p.id, qty + 1)}><Plus /></QtyBtn>
            </div>
            <span className="tabular w-[76px] text-right text-[13.5px] font-bold">{Fmt.rupiah(p.price * qty)}</span>
            <button type="button" aria-label={`Hapus ${p.name}`} onClick={() => onQty(p.id, 0)} className="rounded-md p-1 text-muted hover:bg-surface-alt hover:text-danger max-md:hidden">
              <X className="size-[15px]" />
            </button>
          </motion.div>
        )
      })}
    </AnimatePresence>
  )
}

function QtyBtn({ onClick, disabled, label, children }: { onClick: () => void; disabled?: boolean; label: string; children: React.ReactNode }) {
  return (
    <button type="button" aria-label={label} disabled={disabled} onClick={onClick} className="grid size-6 max-md:size-9 place-items-center rounded-full bg-white text-primary-dark shadow-sm disabled:opacity-35 [&_svg]:size-3 max-md:[&_svg]:size-4">
      {children}
    </button>
  )
}
