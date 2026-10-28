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
