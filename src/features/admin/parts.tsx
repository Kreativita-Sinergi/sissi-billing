import { AlertTriangle, Check, Copy, KeyRound, MessageCircle } from 'lucide-react'
import { useState, type ReactNode } from 'react'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { Dialog } from '@/components/ui/dialog'
import { toast } from '@/components/ui/toast'
import { cn } from '@/lib/utils'
import type { AdminTenant } from '@/types/api'
import { tenantStatus, waLink } from './admin'

// Komponen kecil bersama halaman-halaman Admin Sissi.

export function StatusPill({ tenant, className }: { tenant: AdminTenant; className?: string }) {
  const st = tenantStatus(tenant)
  return (
    <Pill tone={st.tone} dot={tenant.access === 'trial'} className={className}>
      {st.label}
    </Pill>
  )
}

export function WaButton({ tenant, className }: { tenant: Pick<AdminTenant, 'owner' | 'name'>; className?: string }) {
  const href = waLink(tenant.owner.phone, tenant.owner.name, tenant.name)
  if (!href) return tenant.owner.phone ? <span className={cn('text-[12.5px] text-sub', className)}>{tenant.owner.phone}</span> : null
  return (
    <a
      href={href}
      target="_blank"
      rel="noreferrer"
      onClick={(e) => e.stopPropagation()}
      className={cn('inline-flex items-center gap-1 rounded-lg text-[12.5px] font-bold text-success hover:underline', className)}
      title="Chat WhatsApp pemilik"
    >
      <MessageCircle className="size-3.5" /> {tenant.owner.phone}
    </a>
  )
}

/** Ubin KPI ringkas; di layar sempit ikon disembunyikan supaya label tidak terpotong. */
export function Kpi({ label, value, hint, icon, tone, className }: { label: string; value: ReactNode; hint?: ReactNode; icon: ReactNode; tone: string; className?: string }) {
  return (
    <div className={cn('flex min-w-0 items-center gap-3 rounded-[var(--radius-card)] border border-line bg-white p-3.5 shadow-[var(--shadow-card)] sm:p-4', className)}>
      <div className={cn('hidden size-10 shrink-0 place-items-center rounded-xl sm:grid [&_svg]:size-5', tone)}>{icon}</div>
      <div className="min-w-0">
        <p className="text-[12.5px] leading-tight font-semibold text-sub">{label}</p>
        <p className="tabular truncate text-[20px] leading-tight font-extrabold">{value}</p>
        {hint ? <p className="truncate text-[12px] text-sub">{hint}</p> : null}
      </div>
    </div>
  )
}

/** Judul bagian kecil (huruf kapital, abu-abu). */
export function SectionTitle({ children, action }: { children: ReactNode; action?: ReactNode }) {
  return (
    <div className="mb-2 flex items-center gap-2">
      <h3 className="min-w-0 flex-1 text-[12px] font-extrabold tracking-[0.06em] text-muted uppercase">{children}</h3>
      {action}
    </div>
  )
}

/**
 * Password sementara hasil reset/akun baru. Hanya dikirim server sekali, jadi
 * diberi tombol salin dan peringatan. Dirender hanya saat ada hasil.
 */
export function TempPasswordDialog({ result, onClose }: { result: { title: string; who: string; username: string; password: string } | null; onClose: () => void }) {
  return result ? <TempPasswordBody {...result} onClose={onClose} /> : null
}

function TempPasswordBody({ title, who, username, password, onClose }: { title: string; who: string; username: string; password: string; onClose: () => void }) {
  const [copied, setCopied] = useState(false)
  const copy = async () => {
    try {
      await navigator.clipboard.writeText(password)
      setCopied(true)
      toast.success('Password disalin')
    } catch {
      toast.error('Tidak bisa menyalin', 'Pilih teks password lalu salin manual.')
    }
  }
  return (
    <Dialog
      open
      onOpenChange={(o) => !o && onClose()}
      title={title}
      subtitle={who}
      icon={<KeyRound />}
      tone="success"
      actions={<Button onClick={onClose}>Sudah saya simpan</Button>}
    >
      <div className="space-y-3 pb-2">
        <div className="rounded-xl border border-line bg-surface-alt p-3">
          <p className="text-[12px] font-bold text-sub">Username</p>
          <p className="truncate text-[14.5px] font-extrabold">{username}</p>
          <p className="mt-2 text-[12px] font-bold text-sub">Password sementara</p>
          <div className="mt-1 flex items-center gap-2">
            <code className="tabular min-w-0 flex-1 rounded-lg bg-white px-3 py-2 font-mono text-[17px] font-extrabold tracking-wider break-all select-all" data-testid="temp-password">
              {password}
            </code>
            <Button variant={copied ? 'success' : 'outline'} size="sm" onClick={() => void copy()} aria-label="Salin password">
              {copied ? <Check /> : <Copy />} {copied ? 'Disalin' : 'Salin'}
            </Button>
          </div>
        </div>
        <p className="flex gap-2 rounded-xl bg-warning-light px-3 py-2.5 text-[13px] font-semibold text-[#8A5A12]">
          <AlertTriangle className="mt-0.5 size-4 shrink-0" />
          Password ini hanya ditampilkan sekali. Kirim ke pemiliknya lewat jalur aman; saat login berikutnya ia wajib menggantinya.
        </p>
      </div>
    </Dialog>
  )
}
