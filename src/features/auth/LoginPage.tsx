import { AlertCircle, BarChart3, ChevronRight, Coffee, Eye, EyeOff, Lock, Monitor, Timer, Tv, User as UserIcon } from 'lucide-react'
import { motion } from 'motion/react'
import { useEffect, useState } from 'react'
import { http, ApiError, api, errorMessage } from '@/api/client'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { SissiLogo } from '@/components/ui/logo'
import { displayServer, getServerUrl, normalizeServerUrl, setServerUrl } from '@/lib/server'
import { cn } from '@/lib/utils'
import { useAuth } from '@/store/auth'
import type { LoginResponse } from '@/types/api'
import { GamingHero } from './GamingHero'

type ServerStatus = 'unknown' | 'ok' | 'down'

export function LoginPage() {
  const signIn = useAuth((s) => s.signIn)
  const [server, setServer] = useState(getServerUrl() || '')
  const [showServer, setShowServer] = useState(false)
  const [status, setStatus] = useState<ServerStatus>('unknown')
  const [checking, setChecking] = useState(true)
  const [username, setUsername] = useState('')
  const [password, setPassword] = useState('')
  const [obscure, setObscure] = useState(true)
  const [error, setError] = useState<string | null>(null)
  const [loading, setLoading] = useState(false)

  const check = async (url?: string) => {
    if (url !== undefined) {
      setServerUrl(url)
      setServer(getServerUrl())
    }
    setChecking(true)
    try {
      // /health ada di luar /api/v1.
      await http.get(`${getServerUrl() || ''}/health`, { baseURL: '' })
      setStatus('ok')
    } catch {
      setStatus('down')
    } finally {
      setChecking(false)
    }
  }

  useEffect(() => {
    let alive = true
    http
      .get(`${getServerUrl() || ''}/health`, { baseURL: '' })
      .then(() => alive && setStatus('ok'))
      .catch(() => alive && setStatus('down'))
      .finally(() => alive && setChecking(false))
    return () => {
      alive = false
    }
  }, [])

  const submit = async (e: React.FormEvent) => {
    e.preventDefault()
    setError(null)
    if (!username.trim() || !password) {
      setError('Isi username dan password.')
      return
    }
    setLoading(true)
    try {
      const res = await api.post<LoginResponse>('/auth/login', { username: username.trim(), password })
      signIn(res.token, res.user, res.must_change_password)
    } catch (err) {
      setError(err instanceof ApiError && err.status === 429 ? 'Terlalu banyak percobaan. Tunggu 5 menit lalu coba lagi.' : errorMessage(err))
    } finally {
      setLoading(false)
    }
  }

  const dot = checking ? 'bg-warning animate-pulse' : status === 'ok' ? 'bg-success' : status === 'down' ? 'bg-danger' : 'bg-muted'

  return (
    <div className="flex min-h-full bg-white">
      <HeroPanel />
      <div className="flex flex-1 items-center justify-center overflow-y-auto p-10 lg:flex-[9]">
        <form onSubmit={submit} className="w-full max-w-[400px]">
          <SissiLogo height={40} />
          <h1 className="mt-9 text-[28px] font-extrabold tracking-tight">Masuk ke Sissi Billing</h1>
          <p className="mt-2 leading-relaxed text-sub">Pantau semua stasiun PlayStation, atur sesi main, dan terima pembayaran dari satu layar.</p>

          <button type="button" onClick={() => setShowServer((v) => !v)} className="mt-7 flex w-full items-center gap-3 rounded-xl bg-surface-alt px-3.5 py-3 text-left">
            <span className={cn('size-2.5 shrink-0 rounded-full', dot)} />
            <span className="min-w-0 flex-1">
              <span className="block text-[11.5px] font-semibold text-sub">Server</span>
              <span className="block truncate text-[13.5px] font-bold">{displayServer()}</span>
            </span>
            <span className="text-[13px] font-bold text-primary">{showServer ? 'Tutup' : 'Ubah'}</span>
          </button>
          {showServer ? (
            <div className="mt-2.5 flex gap-2">
              <Input icon={<Monitor />} value={server} placeholder="mis. 192.168.1.10 atau apibilling.sissi.id" onChange={(e) => setServer(e.target.value)} onKeyDown={(e) => e.key === 'Enter' && (e.preventDefault(), void check(server))} />
              <Button type="button" variant="outline" className="h-11" loading={checking} onClick={() => void check(server)}>
                Tes
              </Button>
            </div>
          ) : null}
          {showServer && server && normalizeServerUrl(server) === '' ? <p className="mt-1.5 text-[12.5px] text-danger">Alamat server tidak valid.</p> : null}

          <div className="mt-5 space-y-3.5">
            <Input icon={<UserIcon />} placeholder="Username" autoComplete="username" value={username} onChange={(e) => setUsername(e.target.value)} autoFocus />
            <div className="relative">
              <Input icon={<Lock />} placeholder="Password" type={obscure ? 'password' : 'text'} autoComplete="current-password" value={password} onChange={(e) => setPassword(e.target.value)} className="pr-11" />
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
          <p className="mt-4 text-center text-[12.5px] text-muted">Pertama kali? Masuk dengan akun awal dari panduan instalasi, lalu ganti password-nya.</p>
        </form>
      </div>
    </div>
  )
}

function HeroPanel() {
  const features = [
    { icon: <Tv />, label: 'Kontrol TV' },
    { icon: <Timer />, label: 'Paket & argo' },
    { icon: <Coffee />, label: 'Pesanan F&B' },
    { icon: <BarChart3 />, label: 'Laporan' },
  ]
  return (
    <div className="relative m-4 hidden overflow-hidden rounded-[28px] lg:block lg:flex-[11]">
      <GamingHero className="absolute inset-0 size-full" />
      <div className="absolute inset-0 bg-gradient-to-b from-transparent from-55% to-charcoal-deep/90 to-85%" />
      <motion.div initial={{ opacity: 0, x: -16 }} animate={{ opacity: 1, x: 0 }} transition={{ delay: 0.2 }} className="absolute top-7 left-7 rounded-2xl bg-white px-3.5 py-2.5">
        <SissiLogo height={26} />
      </motion.div>
      <FloatingStat className="top-[96px] right-7" label="TV 03 · PS5" value="00:42:18" dot="bg-success" delay={0.25} />
      <FloatingStat className="top-[132px] left-7" label="Pendapatan hari ini" value="Rp1,8 jt" dot="bg-primary" delay={0.4} />
      <motion.div
        className="absolute right-9 bottom-10 left-9"
        initial="hidden"
        animate="show"
        variants={{ show: { transition: { staggerChildren: 0.08, delayChildren: 0.15 } } }}
      >
        {[
          <span key="a" className="inline-block rounded-full bg-primary px-3 py-1.5 text-[12.5px] font-bold text-white">Billing Rental PlayStation</span>,
          <h2 key="b" className="mt-4 text-[34px] leading-[1.2] font-extrabold tracking-tight text-white">
            Semua TV terpantau.
            <br />
            Tidak ada menit yang lolos.
          </h2>,
          <p key="c" className="mt-3.5 text-[15px] leading-relaxed text-white/80">Timer otomatis di setiap Android TV, peringatan sisa waktu, pesanan makanan, dan laporan harian — real-time.</p>,
          <div key="d" className="mt-5 flex flex-wrap gap-2.5">
            {features.map((f) => (
              <span key={f.label} className="inline-flex items-center gap-2 rounded-xl border border-white/20 bg-white/8 px-3 py-2 text-[13px] font-bold text-white backdrop-blur [&_svg]:size-4">
                {f.icon}
                {f.label}
              </span>
            ))}
          </div>,
        ].map((el, i) => (
          <motion.div key={i} variants={{ hidden: { opacity: 0, y: 14 }, show: { opacity: 1, y: 0, transition: { duration: 0.42, ease: 'easeOut' } } }}>
            {el}
          </motion.div>
        ))}
      </motion.div>
    </div>
  )
}

function FloatingStat({ label, value, dot, className, delay }: { label: string; value: string; dot: string; className: string; delay: number }) {
  return (
    <motion.div
      initial={{ opacity: 0, y: 10, scale: 0.96 }}
      animate={{ opacity: 1, y: [0, -5, 0], scale: 1 }}
      transition={{ delay, y: { duration: 4, repeat: Infinity, ease: 'easeInOut', delay: delay + 0.6 } }}
      className={cn('absolute flex items-center gap-3 rounded-2xl bg-white/95 px-4 py-3 shadow-xl', className)}
    >
      <span className={cn('size-2.5 rounded-full', dot)} />
      <span>
        <span className="block text-[11.5px] font-semibold text-sub">{label}</span>
        <span className="tabular block text-[17px] font-extrabold">{value}</span>
      </span>
    </motion.div>
  )
}
