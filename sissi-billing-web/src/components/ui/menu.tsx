import * as DM from '@radix-ui/react-dropdown-menu'
import * as React from 'react'
import { cn } from '@/lib/utils'

/** Menu titik-tiga / dropdown sederhana. */
export function Menu({ trigger, items, align = 'end' }: { trigger: React.ReactNode; items: ({ label: React.ReactNode; onSelect: () => void; danger?: boolean; icon?: React.ReactNode; disabled?: boolean } | false | null | undefined)[]; align?: 'start' | 'end' }) {
  return (
    <DM.Root>
      <DM.Trigger asChild>{trigger}</DM.Trigger>
      <DM.Portal>
        <DM.Content align={align} sideOffset={6} className="z-50 min-w-56 rounded-xl border border-line bg-white p-1.5 shadow-[var(--shadow-pop)]">
          {items.filter(Boolean).map((it, i) => {
            const item = it as Exclude<typeof it, false | null | undefined>
            return (
              <DM.Item
                key={i}
                disabled={item.disabled}
                onSelect={item.onSelect}
                className={cn(
                  'flex cursor-pointer items-center gap-2.5 rounded-lg px-3 py-2 text-[13.5px] font-semibold outline-none data-[disabled]:opacity-40 data-[highlighted]:bg-surface-alt [&_svg]:size-4',
                  item.danger ? 'text-danger' : 'text-ink',
                )}
              >
                {item.icon}
                {item.label}
              </DM.Item>
            )
          })}
        </DM.Content>
      </DM.Portal>
    </DM.Root>
  )
}
