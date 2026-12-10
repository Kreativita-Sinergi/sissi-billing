import { Inbox, Loader2, RefreshCw } from 'lucide-react'
import * as React from 'react'
import { cn } from '@/lib/utils'
import { Button } from './button'

export function Spinner({ className }: { className?: string }) {
  return <Loader2 className={cn('size-5 animate-spin text-primary', className)} />
}

export function LoadingState({ label = 'Memuat…', className }: { label?: string; className?: string }) {
  return (
    <div className={cn('flex flex-col items-center justify-center gap-3 py-16 text-sub', className)}>
      <Spinner className="size-7" />
      <span className="text-[13.5px] font-semibold">{label}</span>
    </div>
  )
}

export function EmptyState({ icon, title, message, action, className }: { icon?: React.ReactNode; title: string; message?: string; action?: React.ReactNode; className?: string }) {
  return (
    <div className={cn('flex flex-col items-center justify-center px-6 py-14 text-center', className)}>
      <div className="mb-3 grid size-14 place-items-center rounded-2xl bg-peach text-primary [&_svg]:size-7">{icon ?? <Inbox />}</div>
      <p className="text-[15px] font-extrabold">{title}</p>
      {message ? <p className="mt-1 max-w-sm text-[13.5px] text-sub">{message}</p> : null}
      {action ? <div className="mt-4">{action}</div> : null}
    </div>
  )
}

export function ErrorState({ message, onRetry, className }: { message: string; onRetry?: () => void; className?: string }) {
  return (
    <div className={cn('flex flex-col items-center justify-center gap-3 py-14 text-center', className)}>
      <p className="max-w-sm text-[14px] font-semibold text-danger">{message}</p>
      {onRetry ? (
        <Button variant="outline" size="sm" onClick={onRetry}>
          <RefreshCw /> Coba lagi
        </Button>
      ) : null}
    </div>
  )
}
