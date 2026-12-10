import { Copy } from 'lucide-react'
import { Button } from '@/components/ui/button'
import { toast } from '@/components/ui/toast'

export function Line({ k, v }: { k: string; v: string }) {
  return (
    <div className="flex items-center gap-3 py-[3px]">
      <span className="text-sub">{k}</span>
      <span className="min-w-0 flex-1 truncate text-right font-bold">{v}</span>
    </div>
  )
}

/** Kunci sinkron yang baru dibuat (hanya tampil sekali). */
export function KeyBox({ value }: { value: string | null }) {
  if (!value) return null
  return (
    <div className="mb-2 rounded-xl border border-primary-soft bg-peach p-3">
      <p className="text-[12px] font-bold text-primary-dark">Salin sekarang — kunci hanya tampil sekali</p>
      <div className="mt-1.5 flex items-center gap-2">
        <code className="min-w-0 flex-1 truncate font-mono text-[13px] font-bold">{value}</code>
        <Button size="sm" variant="outline" onClick={() => void navigator.clipboard.writeText(value).then(() => toast.success('Kunci disalin'))}>
          <Copy /> Salin
        </Button>
      </div>
    </div>
  )
}
