import { AlertCircle, ChevronRight, Eye, EyeOff, Lock, User as UserIcon, WifiOff } from 'lucide-react'
import { motion } from 'motion/react'
import { useEffect, useState } from 'react'
import { Link } from 'react-router-dom'
import { http, ApiError, api, errorMessage } from '@/api/client'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { SissiLogo } from '@/components/ui/logo'
import { useDocumentMeta } from '@/hooks/useDocumentMeta'
import { getServerUrl } from '@/lib/server'
import { useAuth } from '@/store/auth'
import type { LoginResponse } from '@/types/api'
import { AuthHeroPanel } from './AuthHeroPanel'

export function LoginPage() {
  const signIn = useAuth((s) => s.signIn)
  // Server selalu yang bawaan build (apibilling.sissi.id untuk web di Vercel); di sini hanya dicek bisa dihubungi atau tidak.
  const [serverDown, setServerDown] = useState(false)
  const [username, setUsername] = useState('')
  const [password, setPassword] = useState('')
  const [obscure, setObscure] = useState(true)
  const [error, setError] = useState<string | null>(null)
  const [loading, setLoading] = useState(false)
  useDocumentMeta('Masuk — Sissi Billing', 'Masuk ke Sissi Billing untuk memantau stasiun PlayStation, sesi main, dan pembayaran rental Anda.')

  useEffect(() => {
    let alive = true
    http
      .get(`${getServerUrl() || ''}/health`, { baseURL: '' })
      .then(() => alive && setServerDown(false))
      .catch(() => alive && setServerDown(true))
    return () => {
      alive = false
    }
  }, [])

  const submit = async (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault()
    setError(null)
    // Isian yang diisi otomatis oleh pengelola password browser kadang tidak
    // memicu onChange, jadi state masih kosong; baca juga dari elemen form.
    const form = new FormData(e.currentTarget)
    const user = (username || String(form.get('username') ?? '')).trim()
    const pass = password || String(form.get('password') ?? '')
    if (!user || !pass) {
      setError('Isi email atau username, dan password.')
      return
    }
    setLoading(true)
    try {
      const res = await api.post<LoginResponse>('/auth/login', { username: user, password: pass })
      signIn(res.token, res.user, res.must_change_password, res.tenant ?? null)
    } catch (err) {
      setError(err instanceof ApiError && err.status === 429 ? 'Terlalu banyak percobaan. Tunggu 5 menit lalu coba lagi.' : errorMessage(err))
    } finally {
      setLoading(false)
    }
  }


  return (
    <div className="flex min-h-full bg-white">
      <AuthHeroPanel
        title={
          <>
            Semua TV terpantau.
            <br />
            Tidak ada menit yang lolos.
          </>
        }
        subtitle="Timer otomatis di setiap Android TV, peringatan sisa waktu, pesanan makanan, dan laporan harian — real-time."
      />
      <main className="flex min-w-0 flex-1 items-center justify-center px-5 py-10 sm:px-10 lg:flex-[9]">
        <form onSubmit={submit} className="w-full max-w-[400px]" noValidate>
          <Link to="/" aria-label="Sissi Billing — ke halaman utama" className="inline-block rounded-lg">
            <SissiLogo height={40} />
          </Link>
          <h1 className="mt-9 text-[28px] font-extrabold tracking-tight">Masuk ke Sissi Billing</h1>
          <p className="mt-2 leading-relaxed text-sub">Pantau semua stasiun PlayStation, atur sesi main, dan terima pembayaran dari satu layar.</p>

          {serverDown ? (
            <div className="mt-6 flex items-center gap-2.5 rounded-xl bg-warning-light p-3 text-[13px] font-semibold text-warning-dark">
              <WifiOff className="size-[18px] shrink-0" /> Server billing belum terjangkau. Periksa koneksi internet, lalu muat ulang halaman.
            </div>
          ) : null}

          <div className="mt-7 space-y-3.5">
            <Input icon={<UserIcon />} placeholder="Email atau username" aria-label="Email atau username" name="username" autoComplete="username" value={username} onChange={(e) => setUsername(e.target.value)} autoFocus />
            <div className="relative">
              <Input icon={<Lock />} placeholder="Password" aria-label="Password" type={obscure ? 'password' : 'text'} name="password" autoComplete="current-password" value={password} onChange={(e) => setPassword(e.target.value)} className="pr-11" />
              <button type="button" onClick={() => setObscure((v) => !v)} className="absolute top-1/2 right-3 -translate-y-1/2 p-1 text-sub" aria-label={obscure ? 'Tampilkan password' : 'Sembunyikan password'}>
                {obscure ? <Eye className="size-[18px]" /> : <EyeOff className="size-[18px]" />}
              </button>
            </div>
          </div>

          {error ? (
            <motion.div initial={{ opacity: 0, y: -4 }} animate={{ opacity: 1, y: 0 }} className="mt-3.5 flex items-center gap-2.5 rounded-xl bg-danger-light p-3 text-[13px] font-semibold text-danger">
              <AlertCircle className="size-[18px] shrink-0" /> {error}
            </motion.div>
          ) : null}

          <Button type="submit" size="lg" className="mt-6 w-full" loading={loading}>
            Masuk <ChevronRight />
          </Button>
          <p className="mt-5 text-center text-[14px] text-sub">
            Belum punya akun?{' '}
            <Link to="/daftar" className="rounded font-extrabold text-primary-dark hover:underline">
              Daftar gratis
            </Link>
          </p>
        </form>
      </main>
    </div>
  )
}
