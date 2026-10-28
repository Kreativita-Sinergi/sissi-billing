import { QueryClientProvider } from '@tanstack/react-query'
import * as RT from '@radix-ui/react-tooltip'
import { lazy, Suspense, type ReactNode } from 'react'
import { BrowserRouter, Navigate, Route, Routes, useLocation } from 'react-router-dom'
import { ConfirmHost } from '@/components/ui/confirm'
import { LoadingState } from '@/components/ui/states'
import { ToastHost } from '@/components/ui/toast-host'
import { LoginPage } from '@/features/auth/LoginPage'
import { RegisterPage } from '@/features/auth/RegisterPage'
import { LandingPage } from '@/features/landing/LandingPage'
import { AppLayout } from '@/features/layout/AppLayout'
import { afterLoginPath, NAV, PLATFORM_HOME } from '@/features/layout/nav'
import { RealtimeBridge } from '@/features/layout/RealtimeBridge'
import { queryClient } from '@/lib/queryClient'
import { useAuth, useIsOwner, useIsPlatformAdmin, useIsPlatformOnly } from '@/store/auth'

const DashboardPage = lazy(() => import('@/features/dashboard/DashboardPage'))
const MonitorPage = lazy(() => import('@/features/monitor/MonitorPage'))
const BookingsPage = lazy(() => import('@/features/bookings/BookingsPage'))
const PosPage = lazy(() => import('@/features/pos/PosPage'))
const TransactionsPage = lazy(() => import('@/features/transactions/TransactionsPage'))
const ShiftsPage = lazy(() => import('@/features/shift/ShiftsPage'))
const MembersPage = lazy(() => import('@/features/members/MembersPage'))
const StationsPricingPage = lazy(() => import('@/features/catalog/StationsPricingPage'))
const ProductsPage = lazy(() => import('@/features/catalog/ProductsPage'))
const DevicesPage = lazy(() => import('@/features/devices/DevicesPage'))
const ReportsPage = lazy(() => import('@/features/reports/ReportsPage'))
const UsersPage = lazy(() => import('@/features/settings/UsersPage'))
const SettingsPage = lazy(() => import('@/features/settings/SettingsPage'))
const AdminPage = lazy(() => import('@/features/admin/AdminPage'))

function OwnerOnly({ children }: { children: ReactNode }) {
  return useIsOwner() ? children : <Navigate to="/" replace />
}

/** Halaman Admin Sissi: hanya akun tim Sissi; akun lain dikembalikan ke beranda. */
function PlatformAdminOnly({ children }: { children: ReactNode }) {
  return useIsPlatformAdmin() ? children : <Navigate to="/" replace />
}

/** Akun Admin Sissi di tenant platform: hanya halaman admin; jalur lain → /admin. */
function PlatformApp() {
  return (
    <Routes>
      <Route element={<AppLayout />}>
        <Route index element={<Navigate to={PLATFORM_HOME} replace />} />
        <Route path="admin" element={<PlatformAdminOnly><AdminPage /></PlatformAdminOnly>} />
        <Route path="*" element={<Navigate to={PLATFORM_HOME} replace />} />
      </Route>
      <Route path="masuk" element={<AfterLogin />} />
      <Route path="daftar" element={<Navigate to={PLATFORM_HOME} replace />} />
    </Routes>
  )
}

function AuthedApp() {
  if (useIsPlatformOnly()) return <PlatformApp />
  return (
    <>
      <RealtimeBridge />
      <Routes>
        <Route element={<AppLayout />}>
          <Route index element={<DashboardPage />} />
          <Route path="monitor" element={<MonitorPage />} />
          <Route path="booking" element={<BookingsPage />} />
          <Route path="pos" element={<PosPage />} />
          <Route path="transaksi" element={<TransactionsPage />} />
          <Route path="shift" element={<ShiftsPage />} />
          <Route path="member" element={<MembersPage />} />
          <Route path="stasiun" element={<StationsPricingPage />} />
          <Route path="produk" element={<ProductsPage />} />
          <Route path="perangkat" element={<DevicesPage />} />
          <Route path="laporan" element={<OwnerOnly><ReportsPage /></OwnerOnly>} />
          <Route path="pengguna" element={<OwnerOnly><UsersPage /></OwnerOnly>} />
          <Route path="pengaturan" element={<SettingsPage />} />
          <Route path="admin" element={<PlatformAdminOnly><AdminPage /></PlatformAdminOnly>} />
          <Route path="*" element={<Navigate to="/" replace />} />
        </Route>
        {/* Baru masuk → kembali ke halaman yang tadi dibuka (?ke=/admin), atau beranda. */}
        <Route path="masuk" element={<AfterLogin />} />
        <Route path="daftar" element={<Navigate to="/" replace />} />
      </Routes>
    </>
  )
}

/** Tujuan setelah login dari `?ke=`; hanya jalur internal (bukan //host). Admin Sissi → /admin. */
function AfterLogin() {
  const { search } = useLocation()
  const platformOnly = useIsPlatformOnly()
  return <Navigate to={afterLoginPath(new URLSearchParams(search).get('ke'), platformOnly)} replace />
}

const APP_PATHS = NAV.map((n) => n.path).filter((p) => p !== '/')

/** Aplikasi terpasang (PWA di PC kasir) langsung membuka layar masuk, bukan halaman promosi. */
const isInstalledApp = () => {
  try {
    return window.matchMedia('(display-mode: standalone)').matches
  } catch {
    return false
  }
}

/** Alamat yang tidak dikenal → beranda; halaman aplikasi (sesi habis) → layar masuk. */
function PublicFallback() {
  const { pathname } = useLocation()
  const app = APP_PATHS.some((p) => pathname === p || pathname.startsWith(`${p}/`))
  return <Navigate to={app ? `/masuk?ke=${encodeURIComponent(pathname)}` : '/'} replace />
}

function PublicApp() {
  return (
    <Routes>
      <Route index element={isInstalledApp() ? <Navigate to="/masuk" replace /> : <LandingPage />} />
      <Route path="masuk" element={<LoginPage />} />
      <Route path="daftar" element={<RegisterPage />} />
      <Route path="*" element={<PublicFallback />} />
    </Routes>
  )
}

export default function App() {
  const loggedIn = useAuth((s) => !!s.token && !!s.user)
  return (
    <QueryClientProvider client={queryClient}>
      <RT.Provider>
        <BrowserRouter>
          <Suspense fallback={<LoadingState className="h-full" />}>{loggedIn ? <AuthedApp /> : <PublicApp />}</Suspense>
        </BrowserRouter>
        <ConfirmHost />
        <ToastHost />
      </RT.Provider>
    </QueryClientProvider>
  )
}
