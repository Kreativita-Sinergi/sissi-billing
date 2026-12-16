import { create } from 'zustand'
import { api, list } from '@/api/client'
import { syncServerClock } from '@/lib/clock'
import { wsUrl } from '@/lib/server'
import type { Device, DeviceCall, Station } from '@/types/api'

/** Kejadian dari server yang perlu diberitahukan ke kasir (toast / bunyi / muat ulang). */
export type RealtimeEvent =
  | { type: 'session.warning'; stationName: string; minutesLeft: number }
  | { type: 'session.timeup'; stationId: string; stationName: string }
  | { type: 'call.created'; call: DeviceCall }
  | { type: 'call.updated'; call: DeviceCall }
  | { type: 'transaction.created' }
  | { type: 'shift.updated' }
  | { type: 'booking.updated' }
  | { type: 'member.updated' }
  | { type: 'device.updated'; device: Device }
  | { type: 'device.tv_control_failed'; deviceName: string; message: string }
  | { type: 'outage.detected' }
  | { type: 'outage.resolved' }

type Listener = (e: RealtimeEvent) => void

interface RealtimeState {
  connected: boolean
  loaded: boolean
  stations: Record<string, Station>
  openCalls: DeviceCall[]
  /** Terapkan hasil aksi langsung tanpa menunggu pesan WebSocket. */
  apply: (station: Station) => void
  removeCall: (id: string) => void
  refresh: () => Promise<void>
  refreshCalls: () => Promise<void>
  connect: (token: string) => void
  disconnect: () => void
  subscribe: (fn: Listener) => () => void
}

const listeners = new Set<Listener>()
let socket: WebSocket | null = null
let retryTimer: ReturnType<typeof setTimeout> | undefined
let resyncTimer: ReturnType<typeof setInterval> | undefined
let attempt = 0
let wanted: string | null = null

const emit = (e: RealtimeEvent) => listeners.forEach((fn) => fn(e))

export const useRealtime = create<RealtimeState>()((set, get) => {
  const setStations = (stations: Station[]) => {
    if (stations.length) syncServerClock(stations[0].server_time)
    set({ loaded: true, stations: Object.fromEntries(stations.map((s) => [s.id, s])) })
  }
  const upsert = (s: Station) => {
    syncServerClock(s.server_time)
    set((st) => ({ stations: { ...st.stations, [s.id]: s } }))
  }

  const onMessage = (raw: string) => {
    let msg: { type?: string; data?: unknown }
    try {
      msg = JSON.parse(raw)
    } catch {
      return
    }
    const data = msg.data as Record<string, unknown>
    switch (msg.type) {
      case 'hello':
        setStations(list((data as { stations?: Station[] }).stations))
        break
      case 'stations.snapshot':
        setStations(list(msg.data as Station[]))
        break
      case 'station.updated':
        upsert(msg.data as Station)
        break
      case 'session.warning':
        emit({ type: 'session.warning', stationName: String(data.station_name ?? ''), minutesLeft: Number(data.minutes_left ?? 0) })
        break
      case 'session.timeup':
        emit({ type: 'session.timeup', stationId: String(data.station_id ?? ''), stationName: String(data.station_name ?? '') })
        break
      case 'call.created': {
        const call = msg.data as DeviceCall
        set((st) => ({ openCalls: [call, ...st.openCalls.filter((c) => c.id !== call.id)] }))
        emit({ type: 'call.created', call })
        break
      }
      case 'call.updated': {
        const call = msg.data as DeviceCall
        set((st) => ({ openCalls: st.openCalls.filter((c) => c.id !== call.id) }))
        emit({ type: 'call.updated', call })
        break
      }
      case 'transaction.created':
      case 'shift.updated':
      case 'booking.updated':
      case 'member.updated':
      case 'outage.detected':
      case 'outage.resolved':
        emit({ type: msg.type })
        break
      case 'device.tv_control_failed':
        emit({ type: 'device.tv_control_failed', deviceName: String(data.device_name ?? 'TV'), message: String(data.message ?? '') })
        break
      case 'device.updated':
        emit({ type: 'device.updated', device: msg.data as Device })
        break
    }
  }

  const open = (token: string) => {
    clearTimeout(retryTimer)
    socket?.close()
    const ws = new WebSocket(wsUrl('/ws', token))
    socket = ws
    ws.onopen = () => {
      attempt = 0
      set({ connected: true })
      void get().refreshCalls()
    }
    ws.onmessage = (e) => onMessage(typeof e.data === 'string' ? e.data : '')
    ws.onclose = () => {
      if (socket !== ws) return
      socket = null
      set({ connected: false })
      if (!wanted) return
      const steps = [1, 2, 5, 10]
      const wait = steps[Math.min(attempt, steps.length - 1)] * 1000
      attempt++
      retryTimer = setTimeout(() => wanted && open(wanted), wait)
    }
  }

  return {
    connected: false,
    loaded: false,
    stations: {},
    openCalls: [],
    apply: upsert,
    removeCall: (id) => set((st) => ({ openCalls: st.openCalls.filter((c) => c.id !== id) })),
    refresh: async () => {
      try {
        setStations(list(await api.get<Station[]>('/stations')))
      } catch {
        // koneksi putus: WebSocket yang menyambung ulang
      }
    },
    refreshCalls: async () => {
      try {
        set({ openCalls: list(await api.get<DeviceCall[]>('/calls', { status: 'open' })) })
      } catch {
        // abaikan
      }
    },
    connect: (token) => {
      if (wanted === token && socket) return
      wanted = token
      attempt = 0
      open(token)
      void get().refresh()
      clearInterval(resyncTimer)
      // Sinkron ulang tiap menit: harga per jam bisa berganti (masuk happy
      // hour) dan argo perlu angka server terbaru.
      resyncTimer = setInterval(() => void get().refresh(), 60_000)
    },
    disconnect: () => {
      wanted = null
      clearTimeout(retryTimer)
      clearInterval(resyncTimer)
      const ws = socket
      socket = null
      ws?.close()
      set({ connected: false, loaded: false, stations: {}, openCalls: [] })
    },
    subscribe: (fn) => {
      listeners.add(fn)
      return () => listeners.delete(fn)
    },
  }
})

/** Stasiun urut `sort_order` lalu kode — sama dengan kasir Flutter. */
export function sortStations(stations: Record<string, Station>) {
  return Object.values(stations).sort((a, b) => a.sort_order - b.sort_order || a.code.localeCompare(b.code))
}

export const isBusy = (s: Station) => s.status === 'running' || s.status === 'paused'
/** Dipakai pelanggan, termasuk waktu habis & menunggu bayar. */
export const isOccupied = (s: Station) => isBusy(s) || s.status === 'ended'
