import * as React from 'react'
import { cn } from '@/lib/utils'

export function Card({ className, ...props }: React.HTMLAttributes<HTMLDivElement>) {
  return <div className={cn('rounded-[var(--radius-card)] border border-line bg-white shadow-[var(--shadow-card)]', className)} {...props} />
}

/** Kartu bagian dengan judul, subjudul, ikon, dan aksi di kanan. */
export function SectionCard({
  title,
  subtitle,
  icon,
  action,
  children,
  className,
  bodyClassName,
}: {
  title: React.ReactNode
  subtitle?: React.ReactNode
  icon?: React.ReactNode
  action?: React.ReactNode
  children: React.ReactNode
  className?: string
  bodyClassName?: string
}) {
  return (
    <Card className={cn('p-5', className)}>
      <div className="mb-4 flex items-start gap-3">
        {icon ? <div className="grid size-10 shrink-0 place-items-center rounded-xl bg-peach text-primary [&_svg]:size-5">{icon}</div> : null}
        <div className="min-w-0 flex-1">
          <h3 className="text-[15px] font-extrabold">{title}</h3>
          {subtitle ? <p className="text-[13px] text-sub">{subtitle}</p> : null}
        </div>
        {action}
      </div>
      <div className={bodyClassName}>{children}</div>
    </Card>
  )
}
