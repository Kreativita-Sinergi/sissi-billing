import { AlertTriangle, HelpCircle } from 'lucide-react'
import { Button } from './button'
import { useConfirmStore } from './confirm-store'
import { Dialog } from './dialog'

/** Pasang sekali di root aplikasi; dipanggil lewat `confirm()` dari confirm-store. */
export function ConfirmHost() {
  const current = useConfirmStore((s) => s.current)
  const close = (ok: boolean) => {
    current?.resolve(ok)
    useConfirmStore.setState({ current: null })
  }
  return (
    <Dialog
      open={!!current}
      onOpenChange={(o) => !o && close(false)}
      title={current?.title ?? ''}
      icon={current?.danger ? <AlertTriangle /> : <HelpCircle />}
      tone={current?.danger ? 'danger' : 'primary'}
      width={440}
      actions={
        <>
          <Button variant="outline" onClick={() => close(false)}>Batal</Button>
          <Button variant={current?.danger ? 'danger' : 'primary'} onClick={() => close(true)}>
            {current?.confirmLabel ?? 'Ya, lanjutkan'}
          </Button>
        </>
      }
    >
      {current?.message ? <p className="pb-2 text-[14px] leading-relaxed text-sub">{current.message}</p> : null}
    </Dialog>
  )
}
