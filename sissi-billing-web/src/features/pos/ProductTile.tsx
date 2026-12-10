import { Minus, Plus } from 'lucide-react'
import { AnimatePresence, motion } from 'motion/react'
import { Pill } from '@/components/ui/badges'
import { ProductIcon } from '@/features/catalog/parts'
import { Fmt } from '@/lib/format'
import { cn } from '@/lib/utils'
import type { Product } from '@/types/api'

/** Ubin produk di kasir F&B: klik = tambah satu, stepper muncul setelah dipilih. */
export function ProductTile({ product: p, qty, onChange }: { product: Product; qty: number; onChange: (qty: number) => void }) {
  const stock = p.stock
  const soldOut = stock != null && stock <= 0
  const maxQty = stock ?? 999
  const canAdd = !soldOut && qty < maxQty
  return (
    <div
      role="button"
      tabIndex={soldOut ? -1 : 0}
      aria-disabled={soldOut}
      onClick={() => canAdd && onChange(qty + 1)}
      onKeyDown={(e) => (e.key === 'Enter' || e.key === ' ') && (e.preventDefault(), canAdd && onChange(qty + 1))}
      className={cn(
        'relative rounded-[14px] border bg-white p-3 text-left transition-all select-none',
        qty > 0 ? 'border-primary bg-primary-light shadow-[inset_0_0_0_1px_var(--color-primary)]' : 'border-line hover:-translate-y-0.5 hover:border-primary-soft hover:shadow-[0_10px_24px_-16px_rgb(241_112_44/0.6)]',
        soldOut ? 'cursor-not-allowed opacity-45 hover:translate-y-0' : 'cursor-pointer active:scale-[0.98]',
      )}
    >
      <div className="flex items-start gap-2">
        <div className={cn('grid size-[34px] place-items-center rounded-[10px] text-primary', qty > 0 ? 'bg-white' : 'bg-surface-alt')}>
          <ProductIcon category={p.category} className="size-[18px]" />
        </div>
        <div className="flex-1" />
        {stock != null ? <Pill tone={soldOut ? 'danger' : stock <= 5 ? 'warning' : 'neutral'}>{soldOut ? 'Habis' : `Stok ${stock}`}</Pill> : null}
      </div>
      <p className="mt-2.5 truncate text-[13.5px] font-bold">{p.name}</p>
      <p className="tabular text-[12.5px] font-semibold text-sub">{Fmt.rupiah(p.price)}</p>
      <AnimatePresence initial={false}>
        {qty > 0 ? (
          <motion.div initial={{ height: 0, opacity: 0 }} animate={{ height: 'auto', opacity: 1 }} exit={{ height: 0, opacity: 0 }} transition={{ duration: 0.18 }} className="overflow-hidden">
            <div className="flex items-center pt-2" onClick={(e) => e.stopPropagation()}>
              <Step onClick={() => onChange(qty - 1)} label="Kurangi"><Minus /></Step>
              <motion.span key={qty} initial={{ scale: 1.35 }} animate={{ scale: 1 }} className="tabular flex-1 text-center text-[15px] font-extrabold">{qty}</motion.span>
              <Step onClick={() => onChange(qty + 1)} disabled={!canAdd} label="Tambah"><Plus /></Step>
            </div>
          </motion.div>
        ) : null}
      </AnimatePresence>
    </div>
  )
}

function Step({ onClick, disabled, label, children }: { onClick: () => void; disabled?: boolean; label: string; children: React.ReactNode }) {
  return (
    <button type="button" aria-label={label} disabled={disabled} onClick={onClick} className="grid size-7 place-items-center rounded-full border border-line bg-white text-primary transition-colors hover:border-primary disabled:opacity-35 [&_svg]:size-3.5">
      {children}
    </button>
  )
}
