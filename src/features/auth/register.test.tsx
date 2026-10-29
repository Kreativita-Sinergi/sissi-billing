import { QueryClient, QueryClientProvider } from '@tanstack/react-query'
import { fireEvent, render, screen, waitFor } from '@testing-library/react'
import { MemoryRouter } from 'react-router-dom'
import { beforeEach, describe, expect, it, vi } from 'vitest'
import { isSuspendedError, trialDaysLeft, trialLabel } from '@/lib/tenant'
import { emptyRegisterForm, normalizePhone, registerErrorFor, toRegisterRequest, validateRegister, type RegisterForm } from './register-form'

const post = vi.hoisted(() => vi.fn())
vi.mock('@/api/client', async (orig) => {
  const mod = await orig<typeof import('@/api/client')>()
  return { ...mod, api: { ...mod.api, post } }
})

const { RegisterPage } = await import('./RegisterPage')
const { ApiError } = await import('@/api/client')
const { useAuth } = await import('@/store/auth')

const valid: RegisterForm = { business_name: 'Sissi Game Center', name: 'Budi', email: 'Budi@Contoh.id ', phone: '+62 812-3456-7890', password: 'rahasia123', confirm: 'rahasia123' }

describe('register form validation', () => {
  it('requires every field', () => {
    const e = validateRegister(emptyRegisterForm)
    expect(Object.keys(e)).toEqual(['business_name', 'name', 'email', 'phone', 'password', 'confirm'])
  })

  it('accepts a valid form and normalises the request', () => {
    expect(validateRegister(valid)).toEqual({})
    expect(toRegisterRequest(valid)).toEqual({ business_name: 'Sissi Game Center', name: 'Budi', email: 'budi@contoh.id', phone: '081234567890', password: 'rahasia123' })
  })

  it('flags bad email, short password and mismatched confirmation', () => {
    const e = validateRegister({ ...valid, email: 'budi@contoh', password: 'pendek', confirm: 'beda' })
    expect(e.email).toMatch(/email/i)
    expect(e.password).toBe('Password minimal 8 karakter.')
    expect(e.confirm).toBe('Konfirmasi password tidak sama.')
  })

  it('normalises Indonesian phone numbers', () => {
    expect(normalizePhone('0812 3456 7890')).toBe('081234567890')
    expect(normalizePhone('6281234567890')).toBe('081234567890')
    expect(normalizePhone('81234567890')).toBe('081234567890')
    expect(normalizePhone('021555')).toBe('')
    expect(normalizePhone('08abc')).toBe('')
  })

  it('maps server errors to friendly messages', () => {
    expect(registerErrorFor(404, 'Tidak ditemukan').message).toMatch(/belum tersedia/)
    expect(registerErrorFor(429, '').message).toMatch(/Terlalu banyak/)
    expect(registerErrorFor(400, 'Email sudah terdaftar')).toEqual({ message: 'Email sudah terdaftar', field: 'email' })
    expect(registerErrorFor(0, '', true).message).toMatch(/tidak terjangkau/)
  })
})

describe('tenant helpers', () => {
  it('counts trial days from trial_ends_at', () => {
    const now = Date.parse('2026-10-28T10:00:00Z')
    expect(trialDaysLeft({ trial_ends_at: '2026-11-04T09:00:00Z', days_left: 99 }, now)).toBe(7)
    expect(trialDaysLeft({ trial_ends_at: null, days_left: 3 }, now)).toBe(3)
    expect(trialDaysLeft({ trial_ends_at: '2026-10-01T00:00:00Z', days_left: null }, now)).toBe(0)
    expect(trialLabel(5)).toBe('Masa coba gratis: 5 hari lagi')
  })

  it('tells suspension apart from owner-only 403', () => {
    expect(isSuspendedError(403, 'FORBIDDEN', 'Hanya pemilik yang boleh melakukan ini')).toBe(false)
    expect(isSuspendedError(403, 'TENANT_SUSPENDED', 'x')).toBe(true)
    expect(isSuspendedError(403, 'FORBIDDEN', 'Akun rental ditangguhkan')).toBe(true)
    expect(isSuspendedError(400, 'TENANT_SUSPENDED', 'x')).toBe(false)
  })
})

describe('RegisterPage', () => {
  beforeEach(() => {
    post.mockReset()
    useAuth.getState().signOut()
  })

  const renderPage = () =>
    render(
      <QueryClientProvider client={new QueryClient({ defaultOptions: { queries: { retry: false } } })}>
        <MemoryRouter>
          <RegisterPage />
        </MemoryRouter>
      </QueryClientProvider>,
    )
  const fill = (label: string | RegExp, value: string) => fireEvent.change(screen.getByLabelText(label), { target: { value } })
  const fillValid = () => {
    fill('Nama rental', valid.business_name)
    fill('Nama pemilik', valid.name)
    fill('Email', valid.email)
    fill('No. HP (WhatsApp)', valid.phone)
    fill(/^Password$/, valid.password)
    fill('Konfirmasi password', valid.confirm)
  }

  it('shows errors and does not call the server for an empty form', () => {
    renderPage()
    fireEvent.click(screen.getByRole('button', { name: /Daftar & mulai/ }))
    expect(screen.getByText('Isi nama rental Anda.')).toBeInTheDocument()
    expect(screen.getByText('Ulangi password Anda.')).toBeInTheDocument()
    expect(screen.getByLabelText('Nama rental')).toHaveFocus()
    expect(post).not.toHaveBeenCalled()
  })

  it('shows a friendly message when the server has no register endpoint', async () => {
    post.mockRejectedValue(new ApiError('Tidak ditemukan', 404))
    renderPage()
    fillValid()
    fireEvent.click(screen.getByRole('button', { name: /Daftar & mulai/ }))
    expect(await screen.findByRole('alert')).toHaveTextContent('Pendaftaran online belum tersedia')
    expect(post).toHaveBeenCalledWith('/auth/register', toRegisterRequest(valid))
  })

  it('puts "email sudah terdaftar" under the email field', async () => {
    post.mockRejectedValue(new ApiError('Email sudah terdaftar', 400))
    renderPage()
    fillValid()
    fireEvent.click(screen.getByRole('button', { name: /Daftar & mulai/ }))
    expect(await screen.findByText('Email sudah terdaftar')).toBeInTheDocument()
    expect(screen.getByLabelText('Email')).toHaveAttribute('aria-invalid', 'true')
  })

  it('signs in with the tenant on success', async () => {
    const tenant = { id: 't', name: 'Sissi Game Center', status: 'trial' as const, trial_ends_at: null, days_left: 14 }
    post.mockResolvedValue({ token: 'tok', user: { id: 'u', name: 'Budi', username: 'budi', role: 'owner', is_active: true, last_login_at: null, created_at: '' }, must_change_password: false, tenant })
    renderPage()
    fillValid()
    fireEvent.click(screen.getByRole('button', { name: /Daftar & mulai/ }))
    await waitFor(() => expect(useAuth.getState().token).toBe('tok'))
    expect(useAuth.getState().tenant).toEqual(tenant)
  })
})
