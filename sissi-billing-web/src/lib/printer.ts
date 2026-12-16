// Printer struk perangkat ini (tidak dikirim ke server): dialog cetak browser,
// Bluetooth langsung (Web Bluetooth, hanya printer BLE), atau aplikasi RawBT
// di Android (juga untuk printer Bluetooth klasik).
import { create } from 'zustand'
import type { PaperWidth } from './escpos'

export type PrintMethod = 'browser' | 'bluetooth' | 'rawbt'

interface BtCharacteristic {
  properties: { write: boolean; writeWithoutResponse: boolean }
  writeValueWithResponse: (v: BufferSource) => Promise<void>
  writeValueWithoutResponse: (v: BufferSource) => Promise<void>
}
interface BtServer {
  connected: boolean
  connect: () => Promise<BtServer>
  disconnect: () => void
  getPrimaryServices: () => Promise<{ getCharacteristics: () => Promise<BtCharacteristic[]> }[]>
}
interface BtDevice extends EventTarget {
  id: string
  name?: string
  gatt?: BtServer
}
interface Bluetooth {
  requestDevice: (o: { acceptAllDevices?: boolean; filters?: { name: string }[]; optionalServices: (number | string)[] }) => Promise<BtDevice>
}

/** Layanan BLE yang dipakai printer thermal umum. Browser hanya membuka yang didaftarkan. */
const SERVICES = [
  0x18f0, 0xff00, 0xffe0, 0xfff0, 0xae30,
  'e7810a71-73ae-499d-8c15-faa9aef0c3f2',
  '49535343-fe7d-4ae5-8fa9-9fafd205e455',
  '6e400001-b5a3-f393-e0a9-e50e24dcca9e',
]
/** Muatan terbesar yang pasti diterima semua printer BLE (MTU bawaan 23). */
const CHUNK = 20

const KEY = 'sissi.printer'

interface Prefs {
  method: PrintMethod
  paper: PaperWidth
  deviceName: string
}

function load(): Prefs {
  const prefs: Prefs = { method: 'browser', paper: 80, deviceName: '' }
  try {
    const saved = JSON.parse(localStorage.getItem(KEY) ?? '{}') as Partial<Prefs>
    if (saved.method === 'bluetooth' || saved.method === 'rawbt') prefs.method = saved.method
    if (saved.paper === 58) prefs.paper = 58
    if (typeof saved.deviceName === 'string') prefs.deviceName = saved.deviceName
  } catch {
    // abaikan
  }
  return prefs
}

export const usePrinter = create<Prefs & { connected: boolean }>(() => ({ ...load(), connected: false }))

export function setPrinterPrefs(patch: Partial<Prefs>) {
  usePrinter.setState(patch)
  const { method, paper, deviceName } = usePrinter.getState()
  try {
    localStorage.setItem(KEY, JSON.stringify({ method, paper, deviceName }))
  } catch {
    // abaikan
  }
}

const bluetooth = () => (navigator as Navigator & { bluetooth?: Bluetooth }).bluetooth

export const isAndroid = () => /android/i.test(navigator.userAgent)

/** Alasan Bluetooth langsung tidak tersedia di sini; null bila tersedia. */
export function bluetoothBlocked(): string | null {
  if (!window.isSecureContext) return 'Bluetooth langsung hanya bisa di alamat https, bukan server lokal lewat http.'
  if (!bluetooth()) return 'Browser ini tidak mendukung Bluetooth. Pakai Chrome atau Edge (bukan iPhone/iPad).'
  return null
}

let device: BtDevice | null = null
let channel: BtCharacteristic | null = null

async function openChannel(d: BtDevice) {
  if (!d.gatt) throw new Error('Printer ini tidak bisa dibuka lewat browser.')
  const server = await d.gatt.connect()
  for (const service of await server.getPrimaryServices()) {
    const found = (await service.getCharacteristics()).find((c) => c.properties.write || c.properties.writeWithoutResponse)
    if (found) return found
  }
  server.disconnect()
  throw new Error('Perangkat ini tidak dikenali sebagai printer.')
}

/** Pilih printer (harus dari klik) lalu sambungkan. */
export async function connectPrinter(remembered = false) {
  const blocked = bluetoothBlocked()
  if (blocked) throw new Error(blocked)
  const name = usePrinter.getState().deviceName
  const picked = await bluetooth()!.requestDevice({
    ...(remembered && name ? { filters: [{ name }] } : { acceptAllDevices: true }),
    optionalServices: SERVICES,
  })
  const opened = await openChannel(picked)
  if (device && device !== picked) device.gatt?.disconnect()
  device = picked
  channel = opened
  picked.addEventListener('gattserverdisconnected', () => {
    if (device !== picked) return
    channel = null
    usePrinter.setState({ connected: false })
  })
  setPrinterPrefs({ deviceName: picked.name ?? '' })
  usePrinter.setState({ connected: true })
}

export function disconnectPrinter() {
  const old = device
  device = null
  channel = null
  old?.gatt?.disconnect()
  setPrinterPrefs({ deviceName: '' })
  usePrinter.setState({ connected: false })
}

async function writeBluetooth(data: Uint8Array<ArrayBuffer>) {
  if (!channel && device) {
    // Printer sempat mati / menjauh: sambungkan lagi tanpa memilih ulang.
    channel = await openChannel(device)
    usePrinter.setState({ connected: true })
  }
  // Setelah halaman dimuat ulang browser meminta printer dipilih lagi.
  if (!channel) await connectPrinter(true)
  const target = channel!
  for (let i = 0; i < data.length; i += CHUNK) {
    const part = data.slice(i, i + CHUNK)
    if (target.properties.write) await target.writeValueWithResponse(part)
    else {
      await target.writeValueWithoutResponse(part)
      await new Promise((r) => setTimeout(r, 15))
    }
  }
}

/** Alamat yang membuka RawBT (atau Play Store bila belum dipasang). */
export function rawbtUrl(data: Uint8Array) {
  const base64 = btoa(Array.from(data, (b) => String.fromCharCode(b)).join(''))
  return `intent:base64,${base64}#Intent;scheme=rawbt;package=ru.a402d.rawbtprinter;end;`
}

// Dua struk berurutan tidak boleh tercampur di kertas.
let queue: Promise<unknown> = Promise.resolve()

export function sendToPrinter(data: Uint8Array<ArrayBuffer>): Promise<void> {
  if (usePrinter.getState().method === 'rawbt') {
    window.location.href = rawbtUrl(data)
    return Promise.resolve()
  }
  const job = queue.then(() => writeBluetooth(data))
  queue = job.catch(() => {})
  return job
}

export function printerError(e: unknown): string {
  if (e instanceof DOMException) {
    if (e.name === 'NotFoundError') return 'Tidak ada printer yang dipilih.'
    if (e.name === 'SecurityError') return 'Tekan tombol cetak sekali lagi untuk memilih printer.'
    return 'Printer tidak merespons. Pastikan printer menyala, dekat, dan tidak sedang dipakai perangkat lain.'
  }
  return e instanceof Error ? e.message : 'Printer tidak merespons.'
}
