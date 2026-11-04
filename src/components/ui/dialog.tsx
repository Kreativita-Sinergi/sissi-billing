import * as RD from '@radix-ui/react-dialog'
import { X } from 'lucide-react'
import * as React from 'react'
import { cn } from '@/lib/utils'

/**
 * Dialog standar kasir: ikon + judul + subjudul, isi yang bisa digulir, dan
 * baris aksi di bawah (padanan AppDialog di Flutter).
 */
export function Dialog({
  open,
  onOpenChange,
  title,
  subtitle,
  icon,
  tone = 'primary',
  actions,
  children,
  width = 520,
  closable = true,
}: {
  open: boolean
  onOpenChange: (open: boolean) => void
  title: React.ReactNode
  subtitle?: React.ReactNode
  icon?: React.ReactNode
  tone?: 'primary' | 'danger' | 'success' | 'info'
  actions?: React.ReactNode
  children?: React.ReactNode
  width?: number
  closable?: boolean
}) {
  const toneClass = {
    primary: 'bg-peach text-primary',
    danger: 'bg-danger-light text-danger',
    success: 'bg-success-light text-success',
    info: 'bg-info-light text-info',
  }[tone]
  return (
    <RD.Root open={open} onOpenChange={(o) => (closable || o) && onOpenChange(o)}>
      <RD.Portal>
        <RD.Overlay className="fixed inset-0 z-50 bg-charcoal-deep/45 backdrop-blur-[2px] data-[state=open]:animate-in data-[state=open]:fade-in" />
        <RD.Content
          onEscapeKeyDown={(e) => !closable && e.preventDefault()}
          onPointerDownOutside={(e) => !closable && e.preventDefault()}
          style={{ maxWidth: width }}
          className="fixed inset-x-0 bottom-0 z-50 mx-auto flex max-h-[92dvh] w-full flex-col rounded-t-[22px] bg-white pb-[env(safe-area-inset-bottom)] shadow-[var(--shadow-pop)] outline-none sm:inset-x-auto sm:top-1/2 sm:bottom-auto sm:left-1/2 sm:max-h-[88vh] sm:w-[calc(100vw-32px)] sm:-translate-x-1/2 sm:-translate-y-1/2 sm:rounded-[22px] sm:pb-0"
        >
          <div className="flex items-start gap-3 px-6 pt-6 pb-4">
            {icon ? <div className={cn('grid size-11 shrink-0 place-items-center rounded-xl [&_svg]:size-5', toneClass)}>{icon}</div> : null}
            <div className="min-w-0 flex-1">
              <RD.Title className="text-[18px] font-extrabold leading-tight">{title}</RD.Title>
              {subtitle ? <RD.Description className="mt-1 text-[13.5px] text-sub">{subtitle}</RD.Description> : <RD.Description className="sr-only">{title}</RD.Description>}
            </div>
            {closable ? (
              <RD.Close className="rounded-lg p-1.5 text-sub hover:bg-surface-alt" aria-label="Tutup">
                <X className="size-5" />
              </RD.Close>
            ) : null}
          </div>
          {children ? <div className="thin-scroll min-h-0 flex-1 overflow-y-auto px-6 pb-2">{children}</div> : null}
          {actions ? <div className="flex gap-3 px-6 pt-3 pb-6 [&>*]:flex-1">{actions}</div> : null}
        </RD.Content>
      </RD.Portal>
    </RD.Root>
  )
}
