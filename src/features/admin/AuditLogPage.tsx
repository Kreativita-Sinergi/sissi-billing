import { ChevronLeft, ChevronRight, History, X } from 'lucide-react'
import { Link, useSearchParams } from 'react-router-dom'
import { errorMessage } from '@/api/client'
import { Button } from '@/components/ui/button'
import { Card } from '@/components/ui/card'
import { Field, Input, Select } from '@/components/ui/input'
import { PageHeader } from '@/components/ui/misc'
import { EmptyState, ErrorState, LoadingState, Spinner } from '@/components/ui/states'
import { useDocumentMeta } from '@/hooks/useDocumentMeta'
import { Fmt } from '@/lib/format'
import { cn } from '@/lib/utils'
import type { AuditEntry, AuditFilter } from '@/types/api'
import { AUDIT_ACTIONS, auditActionLabel, auditDetailText, useAdminTenants, useAuditLog } from './admin'

const LIMIT = 20
const DATE_RE = /^\d{4}-\d{2}-\d{2}$/

/** Log semua tindakan Admin Sissi, dengan filter rental, aksi, dan tanggal. */
export default function AuditLogPage() {
  useDocumentMeta('Log aktivitas — Admin Sissi')
  const [params, setParams] = useSearchParams()
  const filter: AuditFilter = {
    tenant_id: params.get('tenant_id') ?? '',
    action: params.get('action') ?? '',
    from: DATE_RE.test(params.get('from') ?? '') ? params.get('from')! : '',
    to: DATE_RE.test(params.get('to') ?? '') ? params.get('to')! : '',
    page: Math.max(1, Number(params.get('page')) || 1),
    limit: LIMIT,
  }
  const q = useAuditLog(filter)
  const tenants = useAdminTenants('', '')
  const tenantOptions = tenants.data?.items ?? []

  const set = (key: keyof AuditFilter, value: string) => {
    const next = new URLSearchParams(params)
    if (value) next.set(key, value)
    else next.delete(key)
    if (key !== 'page') next.delete('page')
    setParams(next, { replace: true })
  }
  const hasFilter = !!(filter.tenant_id || filter.action || filter.from || filter.to)
  const data = q.data
  const pages = data?.pagination.total_pages ?? 1
  const page = filter.page ?? 1

  return (
    <div className="min-w-0">
      <PageHeader title="Log aktivitas" subtitle="Semua perubahan yang dilakukan Admin Sissi: status rental, pembayaran, reset password, pengumuman, pengaturan, dan tim." />

      <Card className="mb-4 p-4">
        <div className="grid gap-3 sm:grid-cols-2 xl:grid-cols-[minmax(0,1.3fr)_minmax(0,1.3fr)_minmax(0,0.8fr)_minmax(0,0.8fr)_auto] xl:items-end">
          <Field label="Rental">
            <Select value={filter.tenant_id} onChange={(e) => set('tenant_id', e.target.value)}>
              <option value="">Semua rental & umum</option>
              {filter.tenant_id && !tenantOptions.some((t) => t.id === filter.tenant_id) ? <option value={filter.tenant_id}>Rental terpilih</option> : null}
              {tenantOptions.map((t) => (
                <option key={t.id} value={t.id}>{t.name}</option>
              ))}
            </Select>
          </Field>
          <Field label="Aksi">
            <Select value={filter.action} onChange={(e) => set('action', e.target.value)}>
              <option value="">Semua aksi</option>
              {AUDIT_ACTIONS.map((a) => (
                <option key={a.value} value={a.value}>{a.label}</option>
              ))}
            </Select>
          </Field>
          <Field label="Dari tanggal">
            <Input type="date" value={filter.from} max={filter.to || undefined} onChange={(e) => set('from', e.target.value)} />
          </Field>
          <Field label="Sampai tanggal">
            <Input type="date" value={filter.to} min={filter.from || undefined} onChange={(e) => set('to', e.target.value)} />
          </Field>
          <Button variant="ghost" className="h-11" disabled={!hasFilter} onClick={() => setParams({}, { replace: true })}>
            <X /> Reset filter
          </Button>
        </div>
      </Card>

      <Card className="overflow-hidden">
        {q.isPending ? (
          <LoadingState className="h-[240px]" />
        ) : q.isError && !data ? (
          <ErrorState message={errorMessage(q.error)} onRetry={() => void q.refetch()} />
        ) : !data || data.items.length === 0 ? (
          <EmptyState icon={<History />} title={hasFilter ? 'Tidak ada log yang cocok' : 'Belum ada aktivitas'} message={hasFilter ? 'Ubah atau reset filter.' : 'Setiap perubahan oleh Admin Sissi akan tercatat di sini.'} />
        ) : (
          <div className={cn('transition-opacity', q.isPlaceholderData && 'opacity-60')}>
            <ul className="divide-y divide-line">
              {data.items.map((e) => (
                <AuditRow key={e.id} entry={e} />
              ))}
            </ul>
            <div className="flex flex-wrap items-center gap-2 border-t border-line px-4 py-3 text-[13px] text-sub">
              {q.isFetching ? <Spinner className="size-4" /> : null}
              <span className="mr-auto">
                {Fmt.number(data.pagination.total)} entri · halaman {page} dari {Math.max(1, pages)}
              </span>
              <Button variant="outline" size="sm" disabled={page <= 1} onClick={() => set('page', String(page - 1))} aria-label="Halaman sebelumnya">
                <ChevronLeft /> Sebelumnya
              </Button>
              <Button variant="outline" size="sm" disabled={page >= pages} onClick={() => set('page', String(page + 1))} aria-label="Halaman berikutnya">
                Berikutnya <ChevronRight />
              </Button>
            </div>
          </div>
        )}
      </Card>
    </div>
  )
}

function AuditRow({ entry: e }: { entry: AuditEntry }) {
  const detail = auditDetailText(e.detail)
  // Untuk aksi rental, target biasanya = nama rental (sudah tampil sebagai tautan).
  const target = e.tenant_id && e.target === e.tenant_name ? '' : e.target
  return (
    <li className="flex flex-col gap-1 px-4 py-3 sm:flex-row sm:items-start sm:gap-4">
      <div className="shrink-0 text-[12.5px] text-sub sm:w-[150px]">
        <p className="font-bold text-ink">{Fmt.date(e.created_at)}</p>
        <p>{Fmt.time(e.created_at)} · {e.actor_name || '-'}</p>
      </div>
      <div className="min-w-0 flex-1">
        <p className="text-[14px] font-extrabold">
          {auditActionLabel(e.action)}
          <span className="ml-2 align-middle font-mono text-[11px] font-semibold text-muted">{e.action}</span>
        </p>
        <p className="text-[13px] break-words text-sub">
          {e.tenant_id ? (
            <Link to={`/admin/rental/${e.tenant_id}`} className="font-bold text-primary-dark hover:underline">
              {e.tenant_name || 'Rental'}
            </Link>
          ) : null}
          {e.tenant_id && target ? ' · ' : null}
          {target}
        </p>
        {detail ? <p className="text-[12.5px] break-words text-sub">{detail}</p> : null}
      </div>
    </li>
  )
}
