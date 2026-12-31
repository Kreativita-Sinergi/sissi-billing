import { AlertTriangle, BellRing, CheckCircle2, Info, X, XCircle } from 'lucide-react'
import toastLib from 'react-hot-toast'
import { cn } from '@/lib/utils'

type Kind = 'success' | 'error' | 'warning' | 'info' | 'call'

const styles: Record<Kind, { icon: React.ReactNode; tile: string }> = {
  success: { icon: <CheckCircle2 />, tile: 'bg-success-light text-success' },
  error: { icon: <XCircle />, tile: 'bg-danger-light text-danger' },
  warning: { icon: <AlertTriangle />, tile: 'bg-warning-light text-warning-dark' },
  info: { icon: <Info />, tile: 'bg-info-light text-info' },
  call: { icon: <BellRing />, tile: 'bg-peach text-primary' },
}

interface ShowOptions {
  durationMs?: number
  /** Toast dengan id sama tidak ditumpuk. */
  id?: string
}

function show(kind: Kind, title: string, message?: string, { durationMs, id }: ShowOptions = {}) {
  return toastLib.custom(
    (t) => (
      <div
        className={cn(
          'pointer-events-auto flex w-[340px] items-start gap-3 rounded-2xl border border-line bg-white p-3.5 shadow-[var(--shadow-pop)] transition-all duration-300',
          t.visible ? 'translate-x-0 opacity-100' : 'translate-x-6 opacity-0',
        )}
      >
        <div className={cn('grid size-9 shrink-0 place-items-center rounded-xl [&_svg]:size-[18px]', styles[kind].tile)}>{styles[kind].icon}</div>
        <div className="min-w-0 flex-1 pt-0.5">
          <p className="text-[14px] font-extrabold leading-snug">{title}</p>
          {message ? <p className="mt-0.5 text-[13px] leading-snug text-sub">{message}</p> : null}
        </div>
        <button className="rounded-md p-1 text-muted hover:bg-surface-alt" onClick={() => toastLib.dismiss(t.id)} aria-label="Tutup">
          <X className="size-4" />
        </button>
      </div>
    ),
    { id, duration: durationMs ?? (kind === 'error' ? 6000 : kind === 'call' ? 8000 : 3500) },
  )
}

export const toast = {
  success: (title: string, message?: string) => show('success', title, message),
  error: (title: string, message?: string, opts?: ShowOptions) => show('error', title, message, opts),
  warning: (title: string, message?: string, ms?: number) => show('warning', title, message, { durationMs: ms }),
  info: (title: string, message?: string) => show('info', title, message),
  call: (title: string, message?: string) => show('call', title, message),
}
