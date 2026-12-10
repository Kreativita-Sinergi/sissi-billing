// Membuat public/panduan-sissi-billing.pdf dari panduan.html dengan Google
// Chrome headless (tanpa dependensi npm). Pakai dari folder sissi-billing-web:
//   node scripts/guide/render.mjs
// Setelah itu perbarui `pages` dan `size` GUIDE_PDF di src/lib/download.ts.
// Chrome lain: CHROME=/path/ke/chrome node scripts/guide/render.mjs

import { spawn } from 'node:child_process'
import { mkdtempSync, rmSync, statSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { dirname, join } from 'node:path'
import { fileURLToPath, pathToFileURL } from 'node:url'

const here = dirname(fileURLToPath(import.meta.url))
const source = join(here, 'panduan.html')
const output = join(here, '..', '..', 'public', 'panduan-sissi-billing.pdf')
const chrome = process.env.CHROME ?? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
const port = 9339
const profile = mkdtempSync(join(tmpdir(), 'sissi-guide-'))
const sleep = (ms) => new Promise((r) => setTimeout(r, ms))

const footer = `<div style="width:100%;padding:0 15mm;display:flex;justify-content:space-between;font-family:system-ui,sans-serif;font-size:7px;color:#9A9590">
  <span>Panduan Sissi Billing</span><span><span class="pageNumber"></span> / <span class="totalPages"></span></span></div>`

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
  const loaded = new Promise((r) => events.push((d) => d.method === 'Page.loadEventFired' && r()))
  await send('Page.navigate', { url: pathToFileURL(source).href })
  await loaded
  await send('Runtime.evaluate', { expression: 'document.fonts.ready.then(() => Promise.all([...document.images].map((i) => i.decode().catch(() => {}))))', awaitPromise: true })

  const pdf = await send('Page.printToPDF', {
    preferCSSPageSize: true,
    printBackground: true,
    displayHeaderFooter: true,
    headerTemplate: '<span></span>',
    footerTemplate: footer,
  })
  writeFileSync(output, Buffer.from(pdf.data, 'base64'))
  ws.close()

  const pages = (Buffer.from(pdf.data, 'base64').toString('latin1').match(/\/Type\s*\/Page[^s]/g) ?? []).length
  const mb = (statSync(output).size / 1024 / 1024).toFixed(1).replace('.', ',')
  console.log(`✅ ${output}\n   ${pages} halaman · ${mb} MB — perbarui GUIDE_PDF di src/lib/download.ts`)
} finally {
  proc.kill()
  await sleep(300)
  rmSync(profile, { recursive: true, force: true })
}
