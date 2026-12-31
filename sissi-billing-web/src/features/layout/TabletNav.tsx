import * as RD from '@radix-ui/react-dialog'
import { Gauge, LayoutDashboard, Menu as MenuIcon, MonitorPlay, Receipt, ShoppingBag, X } from 'lucide-react'
import type { ReactNode } from 'react'
import { NavLink } from 'react-router-dom'
import { cn } from '@/lib/utils'
import { useRealtime } from '@/store/realtime'

/** Lebar di bawah ini memakai tampilan tablet/HP: drawer + menu bawah. */
export const TABLET_BELOW = 900

/** Menu utama di bilah bawah (tablet potret / HP). */
const TABS: { path: string; label: string; icon: ReactNode }[] = [
  { path: '/', label: 'Beranda', icon: <LayoutDashboard /> },
  { path: '/monitor', label: 'Monitor', icon: <MonitorPlay /> },
  { path: '/pos', label: 'Kasir F&B', icon: <ShoppingBag /> },
  { path: '/transaksi', label: 'Transaksi', icon: <Receipt /> },
]

/** Tombol hamburger di TopBar. */
export function MenuButton({ onClick }: { onClick: () => void }) {
  return (
    <button onClick={onClick} className="-ml-1 grid size-11 shrink-0 place-items-center rounded-xl text-ink hover:bg-surface-alt" aria-label="Buka menu">
      <MenuIcon className="size-[22px]" />
    </button>
  )
}

/** Sidebar lengkap sebagai laci geser dari kiri. */
export function NavDrawer({ open, onOpenChange, children }: { open: boolean; onOpenChange: (o: boolean) => void; children: ReactNode }) {
  return (
    <RD.Root open={open} onOpenChange={onOpenChange}>
      <RD.Portal>
        <RD.Overlay className="fixed inset-0 z-40 bg-charcoal-deep/45 backdrop-blur-[2px] data-[state=open]:animate-in data-[state=open]:fade-in" />
        <RD.Content className="fixed inset-y-0 left-0 z-50 flex w-[288px] max-w-[85vw] flex-col bg-white shadow-[var(--shadow-pop)] outline-none drawer-in">
          <RD.Title className="sr-only">Menu</RD.Title>
          <RD.Description className="sr-only">Navigasi Sissi Billing</RD.Description>
          <RD.Close className="absolute top-4 right-3 z-10 grid size-10 place-items-center rounded-lg text-sub hover:bg-surface-alt" aria-label="Tutup menu">
            <X className="size-5" />
          </RD.Close>
          {/* Pilih menu = tutup laci. */}
          <div className="flex min-h-0 flex-1 flex-col [&_aside]:w-full [&_aside]:border-r-0" onClick={(e) => (e.target as HTMLElement).closest('a') && onOpenChange(false)}>
            {children}
          </div>
        </RD.Content>
      </RD.Portal>
    </RD.Root>
  )
}

/** Bilah menu bawah: target sentuh besar, badge stasiun yang menunggu bayar. */
export function BottomTabs({ onMore, platformOnly }: { onMore: () => void; platformOnly: boolean }) {
  const ended = useRealtime((s) => Object.values(s.stations).filter((x) => x.status === 'ended').length)
  const tabs = platformOnly ? [{ path: '/admin', label: 'Admin', icon: <Gauge /> }] : TABS
  return (
    <nav className="flex shrink-0 border-t border-line bg-white pb-[env(safe-area-inset-bottom)]" aria-label="Menu utama">
      {tabs.map((t) => (
        <NavLink
          key={t.path}
          to={t.path}
          end={t.path === '/'}
          className={({ isActive }) =>
            cn(
              'relative flex min-h-[58px] flex-1 flex-col items-center justify-center gap-0.5 text-[11.5px] font-bold text-sub [&_svg]:size-[22px]',
              isActive && 'text-primary-dark',
            )
          }
        >
          {t.icon}
          {t.label}
          {t.path === '/monitor' && ended > 0 ? (
            <span className="absolute top-1.5 left-1/2 ml-2 grid h-[18px] min-w-[18px] place-items-center rounded-full bg-danger px-1 text-[10.5px] font-extrabold text-white">{ended}</span>
          ) : null}
        </NavLink>
      ))}
      <button onClick={onMore} className="flex min-h-[58px] flex-1 flex-col items-center justify-center gap-0.5 text-[11.5px] font-bold text-sub [&_svg]:size-[22px]">
        <MenuIcon />
        Lainnya
      </button>
    </nav>
  )
}
