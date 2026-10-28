import { QueryClientProvider } from '@tanstack/react-query'
import * as RT from '@radix-ui/react-tooltip'
import { lazy, Suspense, type ReactNode } from 'react'
import { BrowserRouter, Navigate, Route, Routes } from 'react-router-dom'
import { ConfirmHost } from '@/components/ui/confirm'
import { LoadingState } from '@/components/ui/states'
import { ToastHost } from '@/components/ui/toast-host'
import { LoginPage } from '@/features/auth/LoginPage'
import { AppLayout } from '@/features/layout/AppLayout'
import { RealtimeBridge } from '@/features/layout/RealtimeBridge'
import { queryClient } from '@/lib/queryClient'
import { useAuth, useIsOwner } from '@/store/auth'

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

function OwnerOnly({ children }: { children: ReactNode }) {
  return useIsOwner() ? children : <Navigate to="/" replace />
}

function AuthedApp() {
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
          <Route path="*" element={<Navigate to="/" replace />} />
        </Route>
      </Routes>
    </>
  )
}

export default function App() {
  const loggedIn = useAuth((s) => !!s.token && !!s.user)
  return (
    <QueryClientProvider client={queryClient}>
      <RT.Provider>
        <BrowserRouter>
          <Suspense fallback={<LoadingState className="h-full" />}>{loggedIn ? <AuthedApp /> : <LoginPage />}</Suspense>
        </BrowserRouter>
        <ConfirmHost />
        <ToastHost />
      </RT.Provider>
    </QueryClientProvider>
  )
}
