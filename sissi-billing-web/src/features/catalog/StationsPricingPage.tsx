import { useQueryClient } from '@tanstack/react-query'
import { Clock3, Coffee, Gamepad2, Lock, Monitor, Package, Pencil, Percent, Plus, Sparkles, Tv, Wallet, Zap } from 'lucide-react'
import { motion } from 'motion/react'
import { useState, type ReactNode } from 'react'
import { errorMessage } from '@/api/client'
import { qk, usePackages, useRatePlans } from '@/api/hooks'
import { Pill } from '@/components/ui/badges'
import { Button } from '@/components/ui/button'
import { Card } from '@/components/ui/card'
import { PageHeader, Segmented } from '@/components/ui/misc'
import { EmptyState, ErrorState, LoadingState } from '@/components/ui/states'
import { Fmt } from '@/lib/format'
import { hasWindow, packageWindowLabel } from '@/lib/packageWindow'
import { statusLabel, statusTone } from '@/lib/labels'
import { isPcStation } from '@/lib/stationKind'
import { cn } from '@/lib/utils'
import { useIsOwner } from '@/store/auth'
import { sortStations, useRealtime } from '@/store/realtime'
import type { RatePlan, RateRule, RentalPackage, Station } from '@/types/api'
import { ruleDaysLabel, ruleTimeLabel } from './catalog'
import { PackageDialog } from './PackageDialog'
import { CardGrid, ConsoleChip } from './parts'
import { RatePlanDialog } from './RatePlanDialog'
import { RateRuleDialog } from './RateRuleDialog'
import { StationDialog } from './StationDialog'

type Tab = 'stations' | 'plans' | 'packages'

const ADD_LABEL: Record<Tab, string> = { stations: 'Tambah stasiun', plans: 'Tambah tarif', packages: 'Tambah paket' }

/** Dialog yang sedang terbuka (satu saja pada satu waktu). */
type Open =
  | { kind: 'station'; station: Station | null }
  | { kind: 'plan'; plan: RatePlan | null }
  | { kind: 'rule'; plan: RatePlan; rule: RateRule | null }
  | { kind: 'package'; pkg: RentalPackage | null }
  | null

const enter = (i: number) => ({ initial: { opacity: 0, y: 10 }, animate: { opacity: 1, y: 0 }, transition: { delay: Math.min(i, 16) * 0.03, duration: 0.25 } })

export default function StationsPricingPage() {
  const owner = useIsOwner()
  const [tab, setTab] = useState<Tab>('stations')
  const [open, setOpen] = useState<Open>(null)
  const close = () => setOpen(null)

  const add = () => setOpen(tab === 'stations' ? { kind: 'station', station: null } : tab === 'plans' ? { kind: 'plan', plan: null } : { kind: 'package', pkg: null })

  return (
    <>
      <PageHeader
        title="Stasiun & Tarif"
        subtitle={owner ? 'Atur stasiun PlayStation & PC warnet, tarif per jam, dan paket waktu.' : 'Hanya pemilik yang bisa mengubah data ini.'}
        actions={
          owner ? (
            <Button onClick={add}>
              <Plus /> {ADD_LABEL[tab]}
            </Button>
          ) : (
            <Pill tone="neutral" icon={<Lock />}>Mode lihat saja</Pill>
          )
        }
      />
      <Segmented<Tab>
        className="mb-5"
        value={tab}
        onChange={setTab}
        options={[
          { value: 'stations', label: 'Stasiun', icon: <Tv /> },
          { value: 'plans', label: 'Tarif per jam', icon: <Wallet /> },
          { value: 'packages', label: 'Paket waktu', icon: <Package /> },
        ]}
      />
      <motion.div key={tab} initial={{ opacity: 0, y: 6 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.2 }}>
        {tab === 'stations' ? (
          <StationsTab owner={owner} onEdit={(s) => setOpen({ kind: 'station', station: s })} />
        ) : tab === 'plans' ? (
          <RatePlansTab owner={owner} onEdit={(p) => setOpen({ kind: 'plan', plan: p })} onRule={(plan, rule) => setOpen({ kind: 'rule', plan, rule })} />
        ) : (
          <PackagesTab owner={owner} onEdit={(p) => setOpen({ kind: 'package', pkg: p })} />
        )}
      </motion.div>

      <StationDialog open={open?.kind === 'station'} onClose={close} station={open?.kind === 'station' ? open.station : null} />
      <RatePlanDialog open={open?.kind === 'plan'} onClose={close} plan={open?.kind === 'plan' ? open.plan : null} />
      <RateRuleDialog open={open?.kind === 'rule'} onClose={close} plan={open?.kind === 'rule' ? open.plan : null} rule={open?.kind === 'rule' ? open.rule : null} />
      <PackageDialog open={open?.kind === 'package'} onClose={close} pkg={open?.kind === 'package' ? open.pkg : null} />
    </>
  )
}

/** Kartu yang bisa diklik hanya oleh pemilik. */
function TapCard({ onClick, className, children }: { onClick?: () => void; className?: string; children: ReactNode }) {
  return (
    <Card
      onClick={onClick}
      className={cn('h-full p-4 transition-all', onClick && 'cursor-pointer hover:-translate-y-0.5 hover:border-primary-soft hover:shadow-[0_14px_32px_-18px_rgb(241_112_44/0.55)]', className)}
    >
      {children}
    </Card>
  )
}

// ── Stasiun ─────────────────────────────────────────────────────────────────

function StationsTab({ owner, onEdit }: { owner: boolean; onEdit: (s: Station) => void }) {
  const loaded = useRealtime((s) => s.loaded)
  const stations = sortStations(useRealtime((s) => s.stations))
  if (!loaded) return <LoadingState />
  if (stations.length === 0) return <EmptyState icon={<Tv />} title="Belum ada stasiun" message={owner ? 'Tambahkan stasiun pertama untuk mulai mencatat sesi main.' : undefined} />
  return (
    <CardGrid min={300}>
      {stations.map((s, i) => (
        <motion.div key={s.id} {...enter(i)}>
          <TapCard onClick={owner ? () => onEdit(s) : undefined}>
            <div className="flex items-center gap-3.5">
              <div
                className={cn(
                  'grid size-[52px] shrink-0 place-items-center rounded-[14px] text-[13px] font-black text-white',
                  s.is_active ? 'bg-gradient-to-br from-[#F79A55] to-primary-dark shadow-[0_8px_18px_-10px_rgb(241_112_44/0.8)]' : 'bg-gradient-to-br from-muted to-sub',
                )}
              >
                {s.code.slice(0, 4)}
              </div>
              <div className="min-w-0 flex-1">
                <div className="flex items-center gap-2">
                  <p className="truncate text-[15px] font-extrabold">{s.name}</p>
                  <ConsoleChip type={s.console_type} />
                  {isPcStation(s) ? <Pill tone="neutral" icon={<Monitor />}>PC</Pill> : null}
                </div>
                <p className="mt-0.5 truncate text-[12.5px] text-sub">
                  {s.rate_plan_name} · <span className="font-bold text-ink">{Fmt.rupiah(s.price_per_hour)}/jam</span>
                  {s.price_per_hour !== s.base_price_per_hour ? <span className="text-muted line-through"> {Fmt.rupiah(s.base_price_per_hour)}</span> : null}
                </p>
                <div className="mt-2 flex flex-wrap gap-1.5">
                  <Pill tone={statusTone[s.status]} dot={s.status === 'running'}>{statusLabel[s.status]}</Pill>
                  <Pill tone={!s.device ? 'neutral' : s.device.online ? 'success' : 'danger'} icon={<Tv />}>
                    {s.device ? s.device.name : 'Tanpa TV'}
                  </Pill>
                  {s.active_rate_name ? <Pill tone="purple" icon={<Sparkles />}>{s.active_rate_name}</Pill> : null}
                  {s.iot_enabled ? <Pill tone="info" icon={<Zap />}>IoT · {s.iot_provider}</Pill> : null}
                </div>
              </div>
              {owner ? <Pencil className="size-[18px] shrink-0 self-start text-muted" /> : null}
            </div>
            {s.note ? <p className="mt-3 truncate rounded-lg bg-surface-alt px-3 py-1.5 text-[12px] text-sub">{s.note}</p> : null}
          </TapCard>
        </motion.div>
      ))}
    </CardGrid>
  )
}

// ── Tarif per jam ───────────────────────────────────────────────────────────

function RatePlansTab({ owner, onEdit, onRule }: { owner: boolean; onEdit: (p: RatePlan) => void; onRule: (p: RatePlan, r: RateRule | null) => void }) {
  const q = useRatePlans()
  const qc = useQueryClient()
  if (q.isPending) return <LoadingState />
  if (q.isError) return <ErrorState message={errorMessage(q.error)} onRetry={() => qc.invalidateQueries({ queryKey: qk.ratePlans })} />
  if (q.data.length === 0) return <EmptyState icon={<Wallet />} title="Belum ada tarif" message="Tarif per jam dipakai argo untuk menghitung tagihan." />
  return (
    <CardGrid min={290}>
      {q.data.map((p, i) => (
        <motion.div key={p.id} {...enter(i)}>
          <TapCard onClick={owner ? () => onEdit(p) : undefined} className={cn(!p.is_active && 'opacity-70')}>
            <div className="flex items-center gap-1.5">
              <ConsoleChip type={p.console_type} />
              <div className="flex-1" />
              {!p.is_active ? <Pill>Nonaktif</Pill> : null}
              <Pill tone="primary" icon={<Gamepad2 />}>{p.station_count} stasiun</Pill>
            </div>
            <p className="mt-3 text-[16px] font-extrabold">{p.name}</p>
            <p className="mt-0.5">
              <span className="tabular text-[24px] font-extrabold text-primary-dark">{Fmt.rupiah(p.price_per_hour)}</span>
              <span className="text-sub"> /jam</span>
            </p>
            <p className="mt-1.5 text-[12.5px] text-sub">Minimal {p.min_minutes} mnt · dibulatkan per {p.rounding_minutes} mnt</p>
            <div className="my-3.5 border-t border-line" />
            <div className="flex items-center">
              <p className="flex-1 text-[13px] font-extrabold">Tarif khusus per jam</p>
              {owner ? (
                <button
                  type="button"
                  onClick={(e) => (e.stopPropagation(), onRule(p, null))}
                  className="inline-flex items-center gap-1 rounded-lg px-2 py-1 text-[12.5px] font-bold text-primary-dark hover:bg-peach [&_svg]:size-[15px]"
                >
                  <Plus /> Tambah
                </button>
              ) : null}
            </div>
            {p.rules.length === 0 ? (
              <p className="mt-1 text-[12.5px] text-muted">Belum ada — harga sama sepanjang hari.</p>
            ) : (
              <div className="mt-1.5 space-y-1.5">
                {p.rules.map((r) => (
                  <button
                    key={r.id}
                    type="button"
                    disabled={!owner}
                    onClick={(e) => (e.stopPropagation(), onRule(p, r))}
                    className={cn('flex w-full items-center gap-2.5 rounded-[10px] px-2.5 py-2 text-left transition-colors', r.is_active ? 'bg-lilac' : 'bg-surface-alt', owner && 'hover:ring-1 hover:ring-purple/40')}
                  >
                    <Percent className={cn('size-4 shrink-0', r.is_active ? 'text-purple' : 'text-muted')} />
                    <div className="min-w-0 flex-1">
                      <p className="truncate text-[12.5px] font-extrabold">{r.name}{!r.is_active ? <span className="font-semibold text-muted"> · nonaktif</span> : null}</p>
                      <p className="truncate text-[11.5px] text-sub">{ruleDaysLabel(r.days)} · {ruleTimeLabel(r)}</p>
                    </div>
                    <span className={cn('tabular text-[13px] font-extrabold', r.is_active ? 'text-purple' : 'text-muted')}>{Fmt.rupiah(r.price_per_hour)}</span>
                  </button>
                ))}
              </div>
            )}
          </TapCard>
        </motion.div>
      ))}
    </CardGrid>
  )
}

// ── Paket waktu ─────────────────────────────────────────────────────────────

function PackagesTab({ owner, onEdit }: { owner: boolean; onEdit: (p: RentalPackage) => void }) {
  const q = usePackages()
  const qc = useQueryClient()
  if (q.isPending) return <LoadingState />
  if (q.isError) return <ErrorState message={errorMessage(q.error)} onRetry={() => qc.invalidateQueries({ queryKey: qk.packages })} />
  if (q.data.length === 0) return <EmptyState icon={<Package />} title="Belum ada paket" message="Paket waktu tampil di TV dan dialog mulai sesi." />
  return (
    <CardGrid min={230}>
      {q.data.map((p, i) => (
        <motion.div key={p.id} {...enter(i)}>
          <TapCard onClick={owner ? () => onEdit(p) : undefined} className={cn(!p.is_active && 'opacity-70')}>
            <div className="flex items-center gap-1.5">
              <ConsoleChip type={p.console_type || 'SEMUA'} light={!p.console_type} />
              {p.items && p.items.length > 0 ? <Pill tone="purple" icon={<Coffee />}>Kombo</Pill> : null}
              <div className="flex-1" />
              {!p.is_active ? <Pill>Nonaktif</Pill> : null}
            </div>
            <p className="mt-3 truncate text-[15px] font-extrabold">{p.name}</p>
            <p className="text-[13px] text-sub">{Fmt.minutes(p.duration_minutes)}</p>
            {hasWindow(p) ? (
              <p className="mt-1 flex items-center gap-1.5 text-[12px] font-semibold text-info">
                <Clock3 className="size-3.5 shrink-0" />
                {packageWindowLabel(p)}
              </p>
            ) : null}
            {p.items && p.items.length > 0 ? (
              <p className="mt-1 truncate text-[12px] font-semibold text-purple">
                + {p.items.map((it) => `${it.qty}× ${it.product_name}`).join(', ')}
              </p>
            ) : null}
            <p className="tabular mt-2.5 text-[20px] font-extrabold text-primary-dark">{Fmt.rupiah(p.price)}</p>
            <p className="text-[12px] text-muted">≈ {Fmt.rupiah(Math.round((p.price * 60) / Math.max(1, p.duration_minutes)))}/jam</p>
          </TapCard>
        </motion.div>
      ))}
    </CardGrid>
  )
}
