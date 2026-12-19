import { describe, expect, it } from 'vitest'
import { dataUrlBytes, tvBackgroundSize } from './image'

describe('tv background size', () => {
  it('shrinks big photos just enough to cover 1920×1080', () => {
    expect(tvBackgroundSize(4000, 3000)).toEqual({ w: 1920, h: 1440 })
    expect(tvBackgroundSize(3840, 2160)).toEqual({ w: 1920, h: 1080 })
    // Foto tegak: lebarnya yang menentukan.
    expect(tvBackgroundSize(3000, 4000)).toEqual({ w: 1920, h: 2560 })
  })

  it('never upscales small images', () => {
    expect(tvBackgroundSize(1280, 720)).toEqual({ w: 1280, h: 720 })
  })
})

describe('data url size', () => {
  it('counts decoded bytes', () => {
    expect(dataUrlBytes('data:image/png;base64,QUJD')).toBe(3)
    expect(dataUrlBytes('data:image/png;base64,QUI=')).toBe(2)
    expect(dataUrlBytes('data:image/png;base64,QQ==')).toBe(1)
  })
})
