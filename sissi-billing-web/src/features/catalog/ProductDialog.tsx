import { useQueryClient } from '@tanstack/react-query'
import { Coffee, Trash2 } from 'lucide-react'
import { AnimatePresence, motion } from 'motion/react'
import { useState } from 'react'
import { api, errorMessage } from '@/api/client'
import { qk } from '@/api/hooks'
import { Button } from '@/components/ui/button'
import { confirm } from '@/components/ui/confirm-store'
import { Dialog } from '@/components/ui/dialog'
import { Field, Input, MoneyInput } from '@/components/ui/input'
import { toast } from '@/components/ui/toast'
import type { Product } from '@/types/api'
import { PRODUCT_CATEGORIES, toInt } from './catalog'
import { ChoiceChips, FieldGroup, SwitchRow } from './parts'

interface Props {
  open: boolean
  onClose: () => void
  product: Product | null
}

export function ProductDialog(props: Props) {
  return props.open ? <ProductBody {...props} /> : null
}

function ProductBody({ onClose, product }: Props) {
  const qc = useQueryClient()
  const [name, setName] = useState(product?.name ?? '')
  const [category, setCategory] = useState(product?.category || 'Makanan')
  const [price, setPrice] = useState(product?.price ?? 0)
  const [trackStock, setTrackStock] = useState(!product || product.stock != null)
  const [stock, setStock] = useState(product?.stock != null ? String(product.stock) : '')
  const [active, setActive] = useState(product?.is_active ?? true)
  const [saving, setSaving] = useState(false)
  const [error, setError] = useState<string | null>(null)
  // Kategori lama di luar daftar baku tetap bisa dipilih.
  const categories = PRODUCT_CATEGORIES.includes(category) ? PRODUCT_CATEGORIES : [...PRODUCT_CATEGORIES, category]

  const done = (msg: string) => {
    void qc.invalidateQueries({ queryKey: qk.products })
    toast.success(msg)
    onClose()
  }

  const save = async () => {
    if (!name.trim()) return setError('Nama produk wajib diisi.')
    setSaving(true)
    setError(null)
    const body = { name: name.trim(), category, price, stock: trackStock ? (toInt(stock) ?? 0) : null, is_active: active }
    try {
      if (product) await api.put(`/products/${product.id}`, body)
      else await api.post('/products', body)
      done('Produk disimpan')
    } catch (e) {
      toast.error('Gagal menyimpan', errorMessage(e))
    } finally {
      setSaving(false)
    }
  }

  const remove = async () => {
    if (!product) return
    if (!(await confirm({ title: 'Hapus produk?', message: 'Riwayat penjualan tetap tersimpan.', danger: true, confirmLabel: 'Hapus' }))) return
    setSaving(true)
    try {
      await api.del(`/products/${product.id}`)
      done('Produk dihapus')
    } catch (e) {
      toast.error('Gagal', errorMessage(e))
    } finally {
      setSaving(false)
    }
  }

  return (
    <Dialog
      open
      onOpenChange={(o) => !o && onClose()}
      title={product ? `Ubah ${product.name}` : 'Produk baru'}
      subtitle={product ? `${product.sold_today} terjual hari ini` : 'Tampil di menu TV dan kasir F&B.'}
      icon={<Coffee />}
      closable={!saving}
      actions={
        <>
          {product ? (
            <Button variant="danger-soft" onClick={remove} disabled={saving}>
              <Trash2 /> Hapus
            </Button>
          ) : (
            <Button variant="outline" onClick={onClose} disabled={saving}>Batal</Button>
          )}
          <Button onClick={save} loading={saving}>Simpan</Button>
        </>
      }
    >
      <form className="space-y-4 pb-2" onSubmit={(e) => (e.preventDefault(), void save())}>
        <Field label="Nama">
          <Input value={name} onChange={(e) => setName(e.target.value)} autoFocus placeholder="Indomie Goreng" />
        </Field>
        <FieldGroup label="Kategori">
          <ChoiceChips value={category} onChange={setCategory} options={categories.map((c) => ({ value: c, label: c }))} />
        </FieldGroup>
        <Field label="Harga">
          <MoneyInput value={price} onChange={setPrice} placeholder="0" />
        </Field>
        <div>
          <SwitchRow checked={trackStock} onChange={setTrackStock} title="Hitung stok" subtitle="Matikan untuk menu yang dibuat sendiri (nasi goreng, es teh)." />
          <AnimatePresence initial={false}>
            {trackStock ? (
              <motion.div initial={{ height: 0, opacity: 0 }} animate={{ height: 'auto', opacity: 1 }} exit={{ height: 0, opacity: 0 }} className="overflow-hidden">
                <Field label="Stok saat ini" className="pt-1 pb-1">
                  <Input value={stock} onChange={(e) => setStock(e.target.value.replace(/\D/g, ''))} inputMode="numeric" placeholder="0" />
                </Field>
              </motion.div>
            ) : null}
          </AnimatePresence>
        </div>
        <SwitchRow checked={active} onChange={setActive} title="Aktif · tampil di menu TV dan kasir" />
        {error ? <p className="text-[13px] font-semibold text-danger">{error}</p> : null}
        <button type="submit" className="hidden" />
      </form>
    </Dialog>
  )
}
