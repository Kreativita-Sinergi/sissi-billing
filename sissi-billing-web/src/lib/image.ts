// Perkecil gambar sebelum upload (mis. foto QRIS dari HP 4000 px) supaya
// ringan disimpan dan cepat tampil. QR tetap tajam: 1000 px sudah lebih dari
// cukup untuk dipindai dari layar.

export async function fileToDataUrl(file: File, maxSide = 1000): Promise<string> {
  if (!/^image\/(png|jpeg|webp)$/.test(file.type)) throw new Error('Pilih gambar PNG, JPG, atau WebP.')
  const bitmap = await createImageBitmap(file)
  const scale = Math.min(1, maxSide / Math.max(bitmap.width, bitmap.height))
  const w = Math.round(bitmap.width * scale)
  const h = Math.round(bitmap.height * scale)
  const canvas = document.createElement('canvas')
  canvas.width = w
  canvas.height = h
  const ctx = canvas.getContext('2d')!
  ctx.fillStyle = '#fff'
  ctx.fillRect(0, 0, w, h)
  // Tanpa smoothing berlebihan supaya modul QR tidak kabur saat diperkecil.
  ctx.imageSmoothingQuality = 'high'
  ctx.drawImage(bitmap, 0, 0, w, h)
  bitmap.close()
  return canvas.toDataURL('image/png')
}

// ── Background layar TV ────────────────────────────────────────────────
// Server menerima ≤ 1 MB. Gambar diperkecil secukupnya untuk menutupi layar
// 1920×1080 (TV memotongnya seperti `object-fit: cover`), lalu disimpan JPG
// dengan kualitas yang diturunkan sampai muat.

export const TV_IMAGE_MAX_BYTES = 1 << 20

/** Ukuran hasil: sekecil mungkin tapi tetap menutupi 1920×1080; tidak pernah diperbesar. */
export function tvBackgroundSize(w: number, h: number): { w: number; h: number } {
  const scale = Math.min(1, Math.max(1920 / w, 1080 / h))
  return { w: Math.max(1, Math.round(w * scale)), h: Math.max(1, Math.round(h * scale)) }
}

/** Perkiraan ukuran isi data URL base64 dalam byte. */
export function dataUrlBytes(url: string): number {
  const b64 = url.slice(url.indexOf(',') + 1)
  return Math.floor((b64.length * 3) / 4) - (b64.endsWith('==') ? 2 : b64.endsWith('=') ? 1 : 0)
}

export async function fileToTvBackground(file: File): Promise<string> {
  if (!/^image\/(png|jpeg|webp)$/.test(file.type)) throw new Error('Pilih gambar PNG, JPG, atau WebP.')
  const bitmap = await createImageBitmap(file)
  const { w, h } = tvBackgroundSize(bitmap.width, bitmap.height)
  const canvas = document.createElement('canvas')
  canvas.width = w
  canvas.height = h
  const ctx = canvas.getContext('2d')!
  ctx.fillStyle = '#000'
  ctx.fillRect(0, 0, w, h)
  ctx.imageSmoothingQuality = 'high'
  ctx.drawImage(bitmap, 0, 0, w, h)
  bitmap.close()
  for (const q of [0.86, 0.78, 0.7, 0.6, 0.5, 0.4]) {
    const url = canvas.toDataURL('image/jpeg', q)
    if (dataUrlBytes(url) <= TV_IMAGE_MAX_BYTES * 0.95) return url
  }
  throw new Error('Gambar terlalu rumit untuk diperkecil di bawah 1 MB. Coba gambar lain.')
}
