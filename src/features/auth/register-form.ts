import type { RegisterRequest } from '@/types/api'

export interface RegisterForm {
  business_name: string
  name: string
  email: string
  phone: string
  password: string
  confirm: string
}

export type RegisterErrors = Partial<Record<keyof RegisterForm, string>>

export const emptyRegisterForm: RegisterForm = { business_name: '', name: '', email: '', phone: '', password: '', confirm: '' }

export const PASSWORD_MIN = 8

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/

/**
 * Nomor HP Indonesia → bentuk `08…`. Menerima `0812…`, `+62 812-…`, `62812…`,
 * dan `812…`. Mengembalikan '' bila bukan nomor HP (harus diawali 8 setelah
 * kode negara, 10–13 digit).
 */
export function normalizePhone(input: string): string {
  let d = input.replace(/[\s\-().]/g, '')
  if (d.startsWith('+')) d = d.slice(1)
  if (!/^\d+$/.test(d)) return ''
  if (d.startsWith('62')) d = '0' + d.slice(2)
  else if (d.startsWith('8')) d = '0' + d
  if (!/^08\d{8,11}$/.test(d)) return ''
  return d
}

/** Validasi di sisi klien; urutan kunci = urutan isian di layar. */
export function validateRegister(f: RegisterForm): RegisterErrors {
  const e: RegisterErrors = {}
  const business = f.business_name.trim()
  const name = f.name.trim()
  const email = f.email.trim()

  if (!business) e.business_name = 'Isi nama rental Anda.'
  else if (business.length < 3) e.business_name = 'Nama rental minimal 3 huruf.'
  else if (business.length > 100) e.business_name = 'Nama rental maksimal 100 huruf.'

  if (!name) e.name = 'Isi nama pemilik.'
  else if (name.length < 2) e.name = 'Nama pemilik minimal 2 huruf.'
  else if (name.length > 100) e.name = 'Nama pemilik maksimal 100 huruf.'

  if (!email) e.email = 'Isi alamat email.'
  else if (!EMAIL_RE.test(email)) e.email = 'Format email belum benar, contoh: nama@gmail.com.'

  if (!f.phone.trim()) e.phone = 'Isi nomor HP (WhatsApp).'
  else if (!normalizePhone(f.phone)) e.phone = 'Nomor HP belum benar, contoh: 0812 3456 7890.'

  if (!f.password) e.password = 'Buat password untuk akun Anda.'
  else if (f.password.length < PASSWORD_MIN) e.password = `Password minimal ${PASSWORD_MIN} karakter.`
  else if (f.password.trim().length === 0) e.password = 'Password tidak boleh hanya spasi.'

  if (!f.confirm) e.confirm = 'Ulangi password Anda.'
  else if (f.password && f.confirm !== f.password) e.confirm = 'Konfirmasi password tidak sama.'

  return e
}

export function toRegisterRequest(f: RegisterForm): RegisterRequest {
  return {
    business_name: f.business_name.trim(),
    name: f.name.trim(),
    email: f.email.trim().toLowerCase(),
    phone: normalizePhone(f.phone),
    password: f.password,
  }
}

/** Pesan ramah untuk galat dari server; `field` = isian yang perlu ditandai. */
export function registerErrorFor(status: number, message: string, isNetwork = false): { message: string; field?: keyof RegisterForm } {
  if (isNetwork) return { message: 'Server tidak terjangkau. Periksa koneksi internet, lalu coba lagi.' }
  if (status === 404 || status === 405) return { message: 'Pendaftaran online belum tersedia di server ini. Coba lagi nanti atau hubungi kami.' }
  if (status === 429) return { message: 'Terlalu banyak percobaan pendaftaran. Tunggu beberapa menit lalu coba lagi.' }
  if (status >= 500) return { message: 'Server sedang bermasalah. Coba lagi beberapa saat lagi.' }
  if (/email/i.test(message)) return { message, field: 'email' }
  if (/\b(hp|telepon|phone|whatsapp)\b/i.test(message)) return { message, field: 'phone' }
  if (/password|kata sandi/i.test(message)) return { message, field: 'password' }
  return { message: message || 'Pendaftaran gagal. Periksa isian lalu coba lagi.' }
}
