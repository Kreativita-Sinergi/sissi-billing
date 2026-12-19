// Membuat background bawaan layar TV dari backgrounds.html dengan Google Chrome
// headless (tanpa dependensi npm). Pakai dari folder sissi-billing-web:
//   node scripts/tv-backgrounds/render.mjs
// Hasil:
//   ../sissi-billing-tv/assets/backgrounds/<id>.jpg      1920×1080, dipakai TV
//   public/tv-backgrounds/<id>.jpg                        480×270, pratinjau web
//   ../sissi-billing-owner/assets/tv-backgrounds/<id>.jpg 480×270, pratinjau owner
// Daftar id harus sama dengan TV_BACKGROUND_PRESETS di service, web, owner & TV.
// Chrome lain: CHROME=/path/ke/chrome node scripts/tv-backgrounds/render.mjs

import { spawn } from 'node:child_process'
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { dirname, join } from 'node:path'
import { fileURLToPath, pathToFileURL } from 'node:url'

export const PRESETS = ['nebula', 'retro', 'senja', 'samudra', 'pegunungan', 'kota', 'karbon', 'aurora']

const here = dirname(fileURLToPath(import.meta.url))
const web = join(here, '..', '..')
const outputs = {
  tv: join(web, '..', 'sissi-billing-tv', 'assets', 'backgrounds'),
  web: join(web, 'public', 'tv-backgrounds'),
  owner: join(web, '..', 'sissi-billing-owner', 'assets', 'tv-backgrounds'),
}
const chrome = process.env.CHROME ?? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
const port = 9341
const profile = mkdtempSync(join(tmpdir(), 'sissi-tvbg-'))
const sleep = (ms) => new Promise((r) => setTimeout(r, ms))

const proc = spawn(chrome, ['--headless=new', `--remote-debugging-port=${port}`, '--no-first-run', '--allow-file-access-from-files', `--user-data-dir=${profile}`, 'about:blank'], { stdio: 'ignore' })

try {
  let target
  for (let i = 0; i < 50 && !target; i++) {
    try {
      target = await (await fetch(`http://127.0.0.1:${port}/json/new?about:blank`, { method: 'PUT' })).json()
    } catch {
      await sleep(200)
    }
  }
  if (!target) throw new Error('Chrome tidak bisa dijalankan; atur CHROME=/path/ke/chrome')

  const ws = new WebSocket(target.webSocketDebuggerUrl)
  await new Promise((r) => (ws.onopen = r))
  let id = 0
  const pending = new Map()
  const events = []
  ws.onmessage = (m) => {
    const d = JSON.parse(m.data)
    if (d.id && pending.has(d.id)) {
      const p = pending.get(d.id)
      pending.delete(d.id)
      if (d.error) p.reject(new Error(d.error.message))
      else p.resolve(d.result)
    } else events.forEach((fn) => fn(d))
  }
  const send = (method, params = {}) =>
    new Promise((resolve, reject) => {
      pending.set(++id, { resolve, reject })
      ws.send(JSON.stringify({ id, method, params }))
    })

  await send('Page.enable')
  await send('Emulation.setDeviceMetricsOverride', { width: 1920, height: 1080, deviceScaleFactor: 1, mobile: false })
  for (const dir of Object.values(outputs)) mkdirSync(dir, { recursive: true })

  const url = pathToFileURL(join(here, 'backgrounds.html')).href
  for (const preset of PRESETS) {
    const loaded = new Promise((r) => {
      const fn = (d) => d.method === 'Page.loadEventFired' && (events.splice(events.indexOf(fn), 1), r())
      events.push(fn)
    })
    await send('Page.navigate', { url: `${url}?id=${preset}` })
    await loaded
    await sleep(300)
    const shot = async (scale, quality) =>
      Buffer.from(
        (await send('Page.captureScreenshot', { format: 'jpeg', quality, clip: { x: 0, y: 0, width: 1920, height: 1080, scale } })).data,
        'base64',
      )
    const full = await shot(1, 84)
    const thumb = await shot(0.25, 80)
    writeFileSync(join(outputs.tv, `${preset}.jpg`), full)
    writeFileSync(join(outputs.web, `${preset}.jpg`), thumb)
    writeFileSync(join(outputs.owner, `${preset}.jpg`), thumb)
    console.log(`${preset}: ${(full.length / 1024).toFixed(0)} KB, pratinjau ${(thumb.length / 1024).toFixed(0)} KB`)
  }
  ws.close()
} finally {
  proc.kill()
  await sleep(300)
  rmSync(profile, { recursive: true, force: true })
}
