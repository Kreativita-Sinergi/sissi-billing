import { useEffect, useRef } from 'react'

// Latar panel login bertema rental PlayStation: ruang gaming gelap dengan
// cahaya oranye, lantai grid neon, stik game melayang, dan simbol △ ○ ✕ □ yang
// bergerak pelan. Seluruhnya digambar di canvas (tanpa foto).

const PRIMARY = '241,112,44'
const BLUE = '59,130,246'
const LOOP_MS = 12000

type Symbol = [fx: number, fy: number, size: number, speed: number, phase: number, kind: number]
const SYMBOLS: Symbol[] = [
  [0.12, 0.3, 34, 1.0, 0.0, 0],
  [0.84, 0.5, 26, 1.3, 0.4, 1],
  [0.22, 0.12, 22, 0.8, 0.7, 2],
  [0.7, 0.3, 18, 1.1, 0.2, 3],
  [0.9, 0.78, 30, 0.9, 0.6, 0],
  [0.06, 0.6, 24, 1.2, 0.9, 3],
  [0.5, 0.08, 16, 1.4, 0.5, 1],
  [0.36, 0.48, 14, 1.0, 0.3, 2],
]

function shape(ctx: CanvasRenderingContext2D, kind: number, r: number) {
  ctx.beginPath()
  switch (kind) {
    case 0:
      ctx.moveTo(0, -r)
      ctx.lineTo(r * 0.95, r * 0.7)
      ctx.lineTo(-r * 0.95, r * 0.7)
      ctx.closePath()
      break
    case 1:
      ctx.arc(0, 0, r * 0.85, 0, Math.PI * 2)
      break
    case 2:
      ctx.moveTo(-r * 0.7, -r * 0.7)
      ctx.lineTo(r * 0.7, r * 0.7)
      ctx.moveTo(r * 0.7, -r * 0.7)
      ctx.lineTo(-r * 0.7, r * 0.7)
      break
    default:
      ctx.roundRect(-r * 0.75, -r * 0.75, r * 1.5, r * 1.5, 3)
  }
  ctx.stroke()
}

function bodyPath(): Path2D {
  const p = new Path2D()
  p.moveTo(-120, -110)
  p.quadraticCurveTo(0, -122, 120, -110)
  p.bezierCurveTo(170, -106, 196, -70, 200, -20)
  p.bezierCurveTo(206, 50, 196, 104, 160, 118)
  p.bezierCurveTo(128, 130, 104, 108, 88, 76)
  p.bezierCurveTo(78, 56, 60, 50, 0, 50)
  p.bezierCurveTo(-60, 50, -78, 56, -88, 76)
  p.bezierCurveTo(-104, 108, -128, 130, -160, 118)
  p.bezierCurveTo(-196, 104, -206, 50, -200, -20)
  p.bezierCurveTo(-196, -70, -170, -106, -120, -110)
  p.closePath()
  return p
}

function draw(ctx: CanvasRenderingContext2D, w: number, h: number, t: number) {
  const wave = Math.sin(t * 2 * Math.PI)

  // Ruangan.
  let g = ctx.createLinearGradient(0, 0, 0, h)
  g.addColorStop(0, '#2A2F33')
  g.addColorStop(0.5, '#1C2023')
  g.addColorStop(1, '#121416')
  ctx.fillStyle = g
  ctx.fillRect(0, 0, w, h)

  const glow = (x: number, y: number, r: number, rgb: string, a: number) => {
    const rg = ctx.createRadialGradient(x, y, 0, x, y, r)
    rg.addColorStop(0, `rgba(${rgb},${a})`)
    rg.addColorStop(1, `rgba(${rgb},0)`)
    ctx.fillStyle = rg
    ctx.fillRect(0, 0, w, h)
  }
  glow(w * 0.5, h * 0.44, w * 0.75, PRIMARY, 0.42 + 0.06 * wave)
  glow(w * 0.92, h * 0.12, w * 0.45, BLUE, 0.22)

  // Lantai grid perspektif yang bergerak maju.
  const horizon = h * 0.6
  ctx.save()
  ctx.beginPath()
  ctx.rect(0, horizon, w, h - horizon)
  ctx.clip()
  ctx.lineWidth = 1.2
  for (let i = -12; i <= 12; i++) {
    const x = w / 2 + i * w * 0.16
    ctx.strokeStyle = `rgba(${PRIMARY},${0.28 - Math.abs(i) * 0.012})`
    ctx.beginPath()
    ctx.moveTo(w / 2, horizon)
    ctx.lineTo(x + (x - w / 2) * 2.2, h)
    ctx.stroke()
  }
  for (let i = 0; i < 14; i++) {
    const p = (i + ((t * 4) % 1)) / 14
    const y = horizon + (h - horizon) * p * p
    ctx.strokeStyle = `rgba(${PRIMARY},${0.05 + 0.3 * p})`
    ctx.beginPath()
    ctx.moveTo(0, y)
    ctx.lineTo(w, y)
    ctx.stroke()
  }
  ctx.restore()
  ctx.save()
  ctx.shadowColor = `rgba(${PRIMARY},0.9)`
  ctx.shadowBlur = 12
  ctx.fillStyle = `rgba(${PRIMARY},0.7)`
  ctx.fillRect(0, horizon - 1.5, w, 3)
  ctx.restore()

  // Simbol melayang.
  ctx.lineCap = 'round'
  ctx.lineWidth = 2.6
  for (const [fx, fy, s, speed, phase, kind] of SYMBOLS) {
    const a = (t * speed + phase) * 2 * Math.PI
    ctx.save()
    ctx.translate(w * fx + Math.sin(a) * 10, h * fy + Math.cos(a * 0.8) * 14)
    ctx.rotate(Math.sin(a * 0.5) * 0.35)
    ctx.strokeStyle = kind % 2 === 0 ? `rgba(255,255,255,${0.16 + 0.08 * Math.sin(a)})` : `rgba(${PRIMARY},${0.16 + 0.08 * Math.sin(a)})`
    shape(ctx, kind, s / 2)
    ctx.restore()
  }

  // Stik game — ukurannya dari lebar DAN tinggi supaya tidak menabrak teks.
  const cw = Math.min(w * 0.62, h * 0.46, 420)
  const ch = cw * 0.62
  const cx = w / 2
  const cy = h * 0.42 + wave * 8

  ctx.save()
  ctx.filter = 'blur(18px)'
  ctx.fillStyle = 'rgba(0,0,0,0.45)'
  ctx.beginPath()
  ctx.ellipse(w / 2, h * 0.63, (cw * (0.78 - wave * 0.04)) / 2, (ch * 0.16) / 2, 0, 0, Math.PI * 2)
  ctx.fill()
  ctx.restore()

  ctx.save()
  ctx.translate(cx, cy)
  ctx.rotate(-0.06 + wave * 0.025)
  ctx.scale(cw / 400, cw / 400)
  const body = bodyPath()

  ctx.save()
  ctx.shadowColor = `rgba(${PRIMARY},0.75)`
  ctx.shadowBlur = 48
  g = ctx.createLinearGradient(0, -124, 0, 124)
  g.addColorStop(0, '#3A4046')
  g.addColorStop(1, '#22272B')
  ctx.fillStyle = g
  ctx.fill(body)
  ctx.restore()
  g = ctx.createLinearGradient(-200, 0, 200, 0)
  g.addColorStop(0, '#FF9A5C')
  g.addColorStop(0.5, '#F1702C')
  g.addColorStop(1, '#B4501C')
  ctx.strokeStyle = g
  ctx.lineWidth = 3
  ctx.stroke(body)

  // Touchpad + lampu indikator berdenyut.
  ctx.fillStyle = '#1A1E21'
  ctx.beginPath()
  ctx.roundRect(-62, -92, 124, 64, 16)
  ctx.fill()
  ctx.strokeStyle = 'rgba(255,255,255,0.08)'
  ctx.lineWidth = 1.5
  ctx.stroke()
  ctx.save()
  ctx.shadowColor = `rgba(${PRIMARY},1)`
  ctx.shadowBlur = 8
  ctx.fillStyle = `rgba(${PRIMARY},${0.75 + 0.25 * wave})`
  ctx.beginPath()
  ctx.roundRect(-34, -104, 68, 6, 3)
  ctx.fill()
  ctx.restore()

  // D-pad.
  ctx.fillStyle = '#15181B'
  for (const [x, y, rw, rh] of [
    [-142, -66, 22, 30],
    [-142, -20, 22, 30],
    [-172, -36, 30, 22],
    [-120, -36, 30, 22],
  ]) {
    ctx.beginPath()
    ctx.roundRect(x, y, rw, rh, 5)
    ctx.fill()
  }

  // Tombol wajah △ ○ ✕ □.
  const buttons: [number, number, number, string][] = [
    [131, -66, 0, '#34D399'],
    [161, -36, 1, '#F87171'],
    [131, -6, 2, '#60A5FA'],
    [101, -36, 3, '#F472B6'],
  ]
  for (const [x, y, kind, color] of buttons) {
    ctx.fillStyle = '#15181B'
    ctx.beginPath()
    ctx.arc(x, y, 15, 0, Math.PI * 2)
    ctx.fill()
    ctx.save()
    ctx.translate(x, y)
    ctx.strokeStyle = color
    ctx.lineWidth = 2.4
    shape(ctx, kind, kind === 3 ? 8 : 7.5)
    ctx.restore()
  }

  // Analog stick.
  for (const [x, y] of [
    [-66, 20],
    [66, 20],
  ]) {
    ctx.fillStyle = '#15181B'
    ctx.beginPath()
    ctx.arc(x, y, 30, 0, Math.PI * 2)
    ctx.fill()
    const sx = x + wave * 3
    const sy = y - wave * 2
    const rg = ctx.createRadialGradient(sx, sy, 0, sx, sy, 21)
    rg.addColorStop(0, '#4A5157')
    rg.addColorStop(1, '#2A2F33')
    ctx.fillStyle = rg
    ctx.beginPath()
    ctx.arc(sx, sy, 21, 0, Math.PI * 2)
    ctx.fill()
    ctx.strokeStyle = 'rgba(255,255,255,0.12)'
    ctx.lineWidth = 1.5
    ctx.stroke()
  }
  ctx.restore()
}

export function GamingHero({ className }: { className?: string }) {
  const ref = useRef<HTMLCanvasElement>(null)

  useEffect(() => {
    const canvas = ref.current
    if (!canvas) return
    const ctx = canvas.getContext('2d')
    if (!ctx) return
    const reduce = window.matchMedia('(prefers-reduced-motion: reduce)').matches
    let raf = 0
    let w = 0
    let h = 0

    const resize = () => {
      const dpr = Math.min(window.devicePixelRatio || 1, 2)
      w = canvas.clientWidth
      h = canvas.clientHeight
      canvas.width = Math.round(w * dpr)
      canvas.height = Math.round(h * dpr)
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0)
    }
    // Berhenti menggambar saat kanvas tidak terlihat (mis. halaman depan digulir ke bawah).
    let visible = true
    const frame = (ms: number) => {
      raf = 0
      draw(ctx, w, h, reduce ? 0 : (ms % LOOP_MS) / LOOP_MS)
      if (!reduce && visible) raf = requestAnimationFrame(frame)
    }
    const ro = new ResizeObserver(() => {
      resize()
      if (reduce) frame(0)
    })
    ro.observe(canvas)
    const io = new IntersectionObserver(([entry]) => {
      visible = entry.isIntersecting
      if (visible && !reduce && !raf) raf = requestAnimationFrame(frame)
    })
    io.observe(canvas)
    resize()
    raf = requestAnimationFrame(frame)
    return () => {
      cancelAnimationFrame(raf)
      ro.disconnect()
      io.disconnect()
    }
  }, [])

  return <canvas ref={ref} className={className} aria-hidden />
}
