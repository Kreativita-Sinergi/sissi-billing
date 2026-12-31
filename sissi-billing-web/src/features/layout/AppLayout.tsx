import { Clock3, KeyRound, LogOut, PanelLeftClose, PanelLeftOpen, Store } from 'lucide-react'
import { motion } from 'motion/react'
import { useEffect, useMemo, useState } from 'react'
import { NavLink, Outlet, useLocation, useNavigate } from 'react-router-dom'
import { useSettings } from '@/api/hooks'
import { confirm } from '@/components/ui/confirm-store'
import { Pill } from '@/components/ui/badges'
import { SissiLogo } from '@/components/ui/logo'
import { Tooltip } from '@/components/ui/misc'
import { ShiftPill } from '@/features/shift/ShiftDialogs'
import { ChangePasswordDialog } from '@/features/settings/ChangePasswordDialog'
import { Fmt } from '@/lib/format'
import { cn } from '@/lib/utils'
import { useAuth, useIsOwner, useIsPlatformAdmin, useIsPlatformOnly } from '@/store/auth'
import { isOccupied, useRealtime } from '@/store/realtime'
import { AnnouncementBanner } from './AnnouncementBanner'
import { CallsBell } from './CallsBell'
import { MirrorBanner } from './MirrorBanner'
import { OutageBanner } from './OutageBanner'
import { BottomTabs, MenuButton, NavDrawer, TABLET_BELOW } from './TabletNav'
import { TenantBanner } from './TenantBanner'
import { NAV, navFor, navVisible, type NavItem } from './nav'

const COLLAPSE_KEY = 'sissi.sidebar_collapsed'

function useViewport() {
  const [size, setSize] = useState({ w: window.innerWidth, h: window.innerHeight })
  useEffect(() => {
    const on = () => setSize({ w: window.innerWidth, h: window.innerHeight })
    window.addEventListener('resize', on)
    return () => window.removeEventListener('resize', on)
  }, [])
  return size
}

/** F1–F8 membuka halaman yang sering dipakai tanpa mouse (tidak untuk sesi khusus Admin Sissi). */
function useShortcuts(isOwner: boolean, enabled: boolean) {
  const navigate = useNavigate()
  useEffect(() => {
    if (!enabled) return
    const on = (e: KeyboardEvent) => {
      if (!/^F[1-8]$/.test(e.key) || e.altKey || e.ctrlKey || e.metaKey) return
      const item = NAV.find((n) => n.shortcut === e.key && (!n.ownerOnly || isOwner))
      if (!item) return
      e.preventDefault()
      navigate(item.path)
    }
    window.addEventListener('keydown', on)
    return () => window.removeEventListener('keydown', on)
  }, [navigate, isOwner, enabled])
}

export function AppLayout() {
  const isOwner = useIsOwner()
  const platformOnly = useIsPlatformOnly()
  const mustChange = useAuth((s) => s.mustChangePassword)
  const { w, h } = useViewport()
  const [pref, setPref] = useState(() => localStorage.getItem(COLLAPSE_KEY) === '1')
  const collapsed = pref || w < 1180
  const dense = h < 820
  // Tablet potret / HP: sidebar jadi laci, menu utama di bawah.
  const tablet = w < TABLET_BELOW
  const [drawer, setDrawer] = useState(false)
  useShortcuts(isOwner, !platformOnly)

  const toggle = () => {
    setPref((v) => {
      localStorage.setItem(COLLAPSE_KEY, v ? '0' : '1')
      return !v
    })
  }

  return (
    <div className="flex h-full">
      {tablet ? (
        <NavDrawer open={drawer} onOpenChange={setDrawer}>
          <Sidebar collapsed={false} dense={false} onToggle={toggle} canToggle={false} />
        </NavDrawer>
      ) : (
        <Sidebar collapsed={collapsed} dense={dense} onToggle={toggle} canToggle={w >= 1180} />
      )}
      <div className="flex min-w-0 flex-1 flex-col">
        <TenantBanner />
        {!platformOnly ? <MirrorBanner /> : null}
        {!platformOnly ? <OutageBanner /> : null}
        {!platformOnly ? <AnnouncementBanner /> : null}
        <TopBar onMenu={tablet ? () => setDrawer(true) : undefined} />
        <main className="thin-scroll min-h-0 flex-1 overflow-y-auto overscroll-contain">
          <div className="mx-auto max-w-[1600px] p-4 sm:p-7">
            <Outlet />
          </div>
        </main>
        {tablet ? <BottomTabs onMore={() => setDrawer(true)} platformOnly={platformOnly} /> : null}
      </div>
      <ChangePasswordDialog open={mustChange} onOpenChange={() => {}} forced />
    </div>
  )
}

/** Kartu rental di sidebar (nama rental & stasiun terpakai). */
function TenantCard() {
  const settings = useSettings().data
  const stations = useRealtime((s) => s.stations)
  const list = Object.values(stations)
  const busy = list.filter(isOccupied).length
  return (
    <div className="mx-4 mb-3 flex items-center gap-3 rounded-2xl border border-primary-soft bg-peach p-3">
      <div className="grid size-9 place-items-center rounded-xl bg-white text-primary"><Store className="size-[18px]" /></div>
      <div className="min-w-0">
        <p className="truncate text-[13.5px] font-extrabold text-primary-dark">{settings?.business_name || 'Sissi Billing'}</p>
        <p className="text-[12px] font-semibold text-primary-dark">{busy} dari {list.length} stasiun terpakai</p>
      </div>
    </div>
  )
}

function Sidebar({ collapsed, dense, onToggle, canToggle }: { collapsed: boolean; dense: boolean; onToggle: () => void; canToggle: boolean }) {
  const isOwner = useIsOwner()
  const isPlatformAdmin = useIsPlatformAdmin()
  const platformOnly = useIsPlatformOnly()
  const user = useAuth((s) => s.user)
  const signOut = useAuth((s) => s.signOut)
  const navigate = useNavigate()
  const [changePassword, setChangePassword] = useState(false)
  const stations = useRealtime((s) => s.stations)
  const calls = useRealtime((s) => s.openCalls.length)
  const ended = Object.values(stations).filter((s) => s.status === 'ended').length

  const groups = useMemo(() => {
    // Grup "Sissi" (Admin Sissi) paling atas supaya admin platform langsung
    // melihatnya tanpa menggulir sidebar. Sesi khusus Admin Sissi: hanya grup ini.
    const out: Record<string, NavItem[]> = isPlatformAdmin ? { Sissi: [] } : {}
    for (const n of NAV) if (navVisible(n, isOwner, isPlatformAdmin, platformOnly)) (out[n.group] ??= []).push(n)
    if (out.Sissi?.length === 0) delete out.Sissi
    return out
  }, [isOwner, isPlatformAdmin, platformOnly])

  const logout = async () => {
    if (await confirm({ title: 'Keluar dari Sissi Billing?', message: 'Sesi main di TV tetap berjalan. Login lagi kapan saja.', confirmLabel: 'Keluar' })) {
      signOut()
      navigate('/masuk', { replace: true })
    }
  }

  return (
    <aside className={cn('flex shrink-0 flex-col border-r border-line bg-white transition-[width] duration-300', collapsed ? 'w-[76px]' : 'w-[264px]')}>
      <div className={cn('flex h-[72px] items-center gap-2 px-5', collapsed && 'justify-center px-0')}>
        {collapsed ? (
          <SissiLogo mark height={30} />
        ) : (
          <>
            <SissiLogo height={28} />
            <Pill tone="primary">BILLING</Pill>
            <div className="flex-1" />
          </>
        )}
        {canToggle && !collapsed ? (
          <button onClick={onToggle} className="rounded-lg p-1.5 text-sub hover:bg-surface-alt" aria-label="Ciutkan menu">
            <PanelLeftClose className="size-[18px]" />
          </button>
        ) : null}
      </div>
      {canToggle && collapsed ? (
        <button onClick={onToggle} className="mx-auto mb-2 rounded-lg p-1.5 text-sub hover:bg-surface-alt" aria-label="Lebarkan menu">
          <PanelLeftOpen className="size-[18px]" />
        </button>
      ) : null}

      {!collapsed && !dense && !platformOnly ? <TenantCard /> : null}

      <nav className="thin-scroll min-h-0 flex-1 overflow-y-auto px-3 pb-3">
        {Object.entries(groups).map(([group, items]) => (
          <div key={group} className={dense ? 'mt-2' : 'mt-3'}>
            {!collapsed ? <p className="px-3 pb-1.5 text-[11px] font-extrabold tracking-[0.08em] text-muted uppercase">{group}</p> : <div className="mx-3 mb-2 border-t border-line" />}
            {items.map((item) => (
              <NavRow key={item.path} item={item} collapsed={collapsed} dense={dense} badge={item.path === '/monitor' ? ended : item.path === '/perangkat' ? calls : 0} />
            ))}
          </div>
        ))}
      </nav>

      <div className={cn('flex items-center gap-3 border-t border-line p-4', collapsed && 'flex-col p-3')}>
        <div className="grid size-9 shrink-0 place-items-center rounded-full bg-charcoal text-[13px] font-extrabold text-white">{(user?.name ?? '?').slice(0, 2).toUpperCase()}</div>
        {!collapsed ? (
          <div className="min-w-0 flex-1">
            <p className="truncate text-[13.5px] font-extrabold">{user?.name}</p>
            <p className="text-[12px] text-sub">{platformOnly ? 'Admin Sissi' : user?.role === 'owner' ? 'Pemilik' : 'Kasir'}</p>
          </div>
        ) : null}
        {platformOnly ? (
          <Tooltip content="Ganti password">
            <button onClick={() => setChangePassword(true)} className="rounded-lg p-2 text-sub hover:bg-surface-alt hover:text-ink" aria-label="Ganti password">
              <KeyRound className="size-[18px]" />
            </button>
          </Tooltip>
        ) : null}
        <Tooltip content="Keluar">
          <button onClick={logout} className="rounded-lg p-2 text-sub hover:bg-surface-alt hover:text-danger" aria-label="Keluar">
            <LogOut className="size-[18px]" />
          </button>
        </Tooltip>
      </div>
      <ChangePasswordDialog open={changePassword} onOpenChange={setChangePassword} />
    </aside>
  )
}

function NavRow({ item, collapsed, dense, badge }: { item: NavItem; collapsed: boolean; dense: boolean; badge: number }) {
  const link = (
    <NavLink
      to={item.path}
      end={item.path === '/' || item.exact}
      className={({ isActive }) =>
        cn(
          'group relative flex items-center gap-3 rounded-xl px-3 font-semibold text-sub transition-colors hover:bg-surface-alt hover:text-ink [&_svg]:size-[19px] [&_svg]:shrink-0',
          dense ? 'h-9 text-[13.5px]' : 'h-11 text-[14px]',
          collapsed && 'justify-center px-0',
          isActive && 'bg-peach font-extrabold text-primary-dark hover:bg-peach hover:text-primary-dark',
        )
      }
    >
      {({ isActive }) => (
        <>
          {isActive ? <motion.span layoutId="nav-active" className="absolute top-2 bottom-2 -left-3 w-1 rounded-r-full bg-primary" /> : null}
          {item.icon}
          {!collapsed ? <span className="min-w-0 flex-1 truncate">{item.label}</span> : null}
          {badge > 0 ? (
            <span className={cn('grid h-5 min-w-5 place-items-center rounded-full bg-danger px-1.5 text-[11px] font-extrabold text-white', collapsed && 'absolute -top-1 -right-1')}>{badge}</span>
          ) : !collapsed && item.shortcut ? (
            <span className="text-[11px] font-bold text-muted opacity-0 transition-opacity group-hover:opacity-100">{item.shortcut}</span>
          ) : null}
        </>
      )}
    </NavLink>
  )
  // Tooltip (Radix Slot) menggabungkan className sebagai teks, padahal className
  // NavLink berupa fungsi; bungkus dengan span supaya gaya menu tetap terpakai.
  return collapsed ? (
    <Tooltip content={item.shortcut ? `${item.label} (${item.shortcut})` : item.label}>
      <span className="block">{link}</span>
    </Tooltip>
  ) : (
    link
  )
}

function TopBar({ onMenu }: { onMenu?: () => void }) {
  const { pathname } = useLocation()
  const item = navFor(pathname)
  // Sesi khusus Admin Sissi: tanpa shift, status real-time, dan panggilan TV.
  const platformOnly = useIsPlatformOnly()
  const connected = useRealtime((s) => s.connected)
  const [now, setNow] = useState(() => new Date())
  useEffect(() => {
    const id = setInterval(() => setNow(new Date()), 1000)
    return () => clearInterval(id)
  }, [])
  const pad = (n: number) => String(n).padStart(2, '0')
  return (
    <header className="flex h-[72px] shrink-0 items-center gap-2 border-b border-line bg-white px-4 sm:gap-3 sm:px-7">
      {onMenu ? <MenuButton onClick={onMenu} /> : null}
      <div className="min-w-0 flex-1">
        <p className="truncate text-[12.5px] font-semibold text-sub">{Fmt.dayLong(now)}</p>
        <p className="truncate text-[17px] font-extrabold">{item?.label ?? ''}</p>
      </div>
      {!platformOnly ? (
        <>
          <ShiftPill />
          <Tooltip content={connected ? 'Tersambung real-time ke server. Perubahan dari TV & kasir lain langsung tampil.' : 'Koneksi real-time terputus. Menyambung ulang otomatis…'}>
            <span className="hidden sm:inline-flex">
              <Pill tone={connected ? 'success' : 'danger'} dot>
                {connected ? 'Live' : 'Menyambung…'}
              </Pill>
            </span>
          </Tooltip>
          <CallsBell />
        </>
      ) : null}
      <div className="hidden items-center gap-2 rounded-xl bg-charcoal px-3.5 py-2.5 text-white sm:flex">
        <Clock3 className="size-4 text-primary" />
        <span className="tabular text-[14px] font-extrabold">{`${pad(now.getHours())}:${pad(now.getMinutes())}:${pad(now.getSeconds())}`}</span>
      </div>
    </header>
  )
}
