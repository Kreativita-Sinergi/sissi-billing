import { AlertCircle, ChevronRight, Eye, EyeOff, Lock, Mail, Phone, ShieldCheck, Store, User as UserIcon } from 'lucide-react'
import { usePublicConfig } from '@/api/publicConfig'
import { trialDaysOf } from '@/lib/contact'
import { motion } from 'motion/react'
import { useId, useState, type ReactNode } from 'react'
import { Link } from 'react-router-dom'
import { ApiError, api, errorMessage } from '@/api/client'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { SissiLogo } from '@/components/ui/logo'
import { toast } from '@/components/ui/toast'
import { useDocumentMeta } from '@/hooks/useDocumentMeta'
import { cn } from '@/lib/utils'
import { useAuth } from '@/store/auth'
import type { LoginResponse } from '@/types/api'
import { AuthHeroPanel } from './AuthHeroPanel'
import { emptyRegisterForm, PASSWORD_MIN, registerErrorFor, toRegisterRequest, validateRegister, type RegisterForm } from './register-form'

const ORDER: (keyof RegisterForm)[] = ['business_name', 'name', 'email', 'phone', 'password', 'confirm']

export function RegisterPage() {
  const signIn = useAuth((s) => s.signIn)
  const uid = useId()
  const [form, setForm] = useState<RegisterForm>(emptyRegisterForm)
  const [touched, setTouched] = useState<Partial<Record<keyof RegisterForm, boolean>>>({})
  const [submitted, setSubmitted] = useState(false)
  const [obscure, setObscure] = useState(true)
  const [loading, setLoading] = useState(false)
  const [serverError, setServerError] = useState<{ message: string; field?: keyof RegisterForm } | null>(null)
  // Lama trial dari pengaturan Admin Sissi (14 bila server tidak menjawab).
  const trialDays = trialDaysOf(usePublicConfig().data)
  useDocumentMeta('Daftar gratis — Sissi Billing', `Daftarkan rental PlayStation Anda di Sissi Billing. Gratis ${trialDays} hari, tanpa kartu kredit.`)

  const errors = validateRegister(form)
  const shown = (k: keyof RegisterForm) => (submitted || touched[k] ? errors[k] : undefined) ?? (serverError?.field === k ? serverError.message : undefined)
  const idOf = (k: keyof RegisterForm) => `${uid}-${k}`

  const set = (k: keyof RegisterForm) => (e: React.ChangeEvent<HTMLInputElement>) => {
    const v = e.target.value
    setForm((f) => ({ ...f, [k]: v }))
    if (serverError?.field === k) setServerError(null)
  }
  const blur = (k: keyof RegisterForm) => () => {
    if (form[k]) setTouched((t) => ({ ...t, [k]: true }))
  }

  const submit = async (e: React.FormEvent) => {
    e.preventDefault()
    setSubmitted(true)
    setServerError(null)
    const first = ORDER.find((k) => errors[k])
    if (first) {
      document.getElementById(idOf(first))?.focus()
      return
    }
    setLoading(true)
    try {
      const res = await api.post<LoginResponse>('/auth/register', toRegisterRequest(form))
      toast.success('Selamat datang di Sissi Billing!', `Masa coba gratis ${trialDays} hari sudah dimulai.`)
      signIn(res.token, res.user, res.must_change_password, res.tenant ?? null)
    } catch (err) {
      const mapped = err instanceof ApiError ? registerErrorFor(err.status, err.message, err.isNetwork) : { message: errorMessage(err) }
      setServerError(mapped)
      if (mapped.field) document.getElementById(idOf(mapped.field))?.focus()
    } finally {
      setLoading(false)
    }
  }

  const general = serverError && !serverError.field ? serverError.message : null

  return (
    <div className="flex min-h-full bg-white">
      <AuthHeroPanel
        badge={`Gratis ${trialDays} hari`}
        title={
          <>
            Rental rapi sejak
            <br />
            hari pertama.
          </>
        }
        subtitle="Daftar sekali, tambahkan stasiun, pasangkan TV dengan kode 6 digit, lalu mulai sesi dari Monitor. Tanpa kartu kredit."
      />
      <main className="flex min-w-0 flex-1 justify-center px-5 py-10 sm:px-10 lg:flex-[9] lg:items-center">
        <form onSubmit={submit} className="w-full max-w-[440px]" noValidate aria-describedby={general ? `${uid}-general` : undefined}>
          <Link to="/" aria-label="Sissi Billing — ke halaman utama" className="inline-block rounded-lg">
            <SissiLogo height={40} />
          </Link>
          <h1 className="mt-8 text-[26px] font-extrabold tracking-tight sm:text-[28px]">Daftar gratis</h1>
          <p className="mt-2 leading-relaxed text-sub">Coba semua fitur Sissi Billing selama {trialDays} hari. Tanpa kartu kredit.</p>

          <div className="mt-7 space-y-4">
            <FormField id={idOf('business_name')} label="Nama rental" error={shown('business_name')} hint="Tampil di struk dan layar TV. Bisa diubah nanti.">
              <Input id={idOf('business_name')} icon={<Store />} placeholder="mis. Sissi Game Center" autoComplete="organization" value={form.business_name} onChange={set('business_name')} onBlur={blur('business_name')} {...aria(shown('business_name'), idOf('business_name'))} />
            </FormField>
            <FormField id={idOf('name')} label="Nama pemilik" error={shown('name')}>
              <Input id={idOf('name')} icon={<UserIcon />} placeholder="Nama lengkap" autoComplete="name" value={form.name} onChange={set('name')} onBlur={blur('name')} {...aria(shown('name'), idOf('name'))} />
            </FormField>
            <div className="grid gap-4 sm:grid-cols-2">
              <FormField id={idOf('email')} label="Email" error={shown('email')} hint="Dipakai untuk masuk.">
                <Input id={idOf('email')} icon={<Mail />} type="email" inputMode="email" placeholder="nama@email.com" autoComplete="email" value={form.email} onChange={set('email')} onBlur={blur('email')} {...aria(shown('email'), idOf('email'))} />
              </FormField>
              <FormField id={idOf('phone')} label="No. HP (WhatsApp)" error={shown('phone')}>
                <Input id={idOf('phone')} icon={<Phone />} type="tel" inputMode="tel" placeholder="0812 3456 7890" autoComplete="tel" value={form.phone} onChange={set('phone')} onBlur={blur('phone')} {...aria(shown('phone'), idOf('phone'))} />
              </FormField>
            </div>
            <FormField id={idOf('password')} label="Password" error={shown('password')} hint={`Minimal ${PASSWORD_MIN} karakter.`}>
              <div className="relative">
                <Input id={idOf('password')} icon={<Lock />} type={obscure ? 'password' : 'text'} autoComplete="new-password" value={form.password} onChange={set('password')} onBlur={blur('password')} className="pr-11" {...aria(shown('password'), idOf('password'))} />
                <button type="button" onClick={() => setObscure((v) => !v)} className="absolute top-1/2 right-2 -translate-y-1/2 rounded-lg p-1.5 text-sub hover:text-ink" aria-label={obscure ? 'Tampilkan password' : 'Sembunyikan password'} aria-pressed={!obscure}>
                  {obscure ? <Eye className="size-[18px]" /> : <EyeOff className="size-[18px]" />}
                </button>
              </div>
            </FormField>
            <FormField id={idOf('confirm')} label="Konfirmasi password" error={shown('confirm')}>
              <Input id={idOf('confirm')} icon={<ShieldCheck />} type={obscure ? 'password' : 'text'} autoComplete="new-password" value={form.confirm} onChange={set('confirm')} onBlur={blur('confirm')} {...aria(shown('confirm'), idOf('confirm'))} />
            </FormField>
          </div>

          {general ? (
            <motion.div id={`${uid}-general`} role="alert" initial={{ opacity: 0, y: -4 }} animate={{ opacity: 1, y: 0 }} className="mt-4 flex items-start gap-2.5 rounded-xl bg-danger-light p-3 text-[13px] font-semibold text-danger">
              <AlertCircle className="mt-px size-[18px] shrink-0" /> {general}
            </motion.div>
          ) : null}

          <Button type="submit" size="lg" className="mt-6 w-full" loading={loading}>
            {loading ? 'Menyiapkan rental Anda…' : 'Daftar & mulai coba gratis'} {loading ? null : <ChevronRight />}
          </Button>
          <p className="mt-5 text-center text-[14px] text-sub">
            Sudah punya akun?{' '}
            <Link to="/masuk" className="rounded font-extrabold text-primary-dark hover:underline">
              Masuk
            </Link>
          </p>
        </form>
      </main>
    </div>
  )
}

function aria(error: string | undefined, id: string) {
  return { 'aria-invalid': error ? true : undefined, 'aria-describedby': error ? `${id}-msg` : undefined } as const
}

function FormField({ id, label, error, hint, children }: { id: string; label: string; error?: string; hint?: string; children: ReactNode }) {
  return (
    <div>
      <label htmlFor={id} className="mb-1.5 block text-[13px] font-bold text-ink">
        {label}
      </label>
      <div className={cn(error && '[&_input]:border-danger [&_input]:focus:ring-danger/12')}>{children}</div>
      {error || hint ? (
        <p id={`${id}-msg`} className={cn('mt-1 text-[12.5px]', error ? 'font-semibold text-danger' : 'text-muted')}>
          {error ?? hint}
        </p>
      ) : null}
    </div>
  )
}
