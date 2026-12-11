package main

import (
	"bytes"
	_ "embed"
	"encoding/binary"
	"image"
	"image/color"
	"image/draw"
	"image/png"
)

//go:embed icon.png
var baseIcon []byte

// statusIcon: logo Sissi dengan titik status di pojok kanan bawah, sebagai
// berkas .ico (berisi PNG) yang diminta ikon tray Windows.
func statusIcon(dot color.Color) []byte {
	src, err := png.Decode(bytes.NewReader(baseIcon))
	if err != nil {
		return toICO(baseIcon, 64)
	}
	b := src.Bounds()
	img := image.NewRGBA(b)
	draw.Draw(img, b, src, b.Min, draw.Src)
	if dot != nil {
		w := b.Dx()
		r := w * 22 / 100
		cx, cy := b.Max.X-r-1, b.Max.Y-r-1
		for y := cy - r - 3; y <= cy+r+3; y++ {
			for x := cx - r - 3; x <= cx+r+3; x++ {
				d := (x-cx)*(x-cx) + (y-cy)*(y-cy)
				switch {
				case d <= r*r:
					img.Set(x, y, dot)
				case d <= (r+3)*(r+3):
					img.Set(x, y, color.White)
				}
			}
		}
	}
	var buf bytes.Buffer
	_ = png.Encode(&buf, img)
	return toICO(buf.Bytes(), b.Dx())
}

// toICO membungkus satu PNG menjadi berkas ICO (didukung sejak Windows Vista).
func toICO(pngData []byte, size int) []byte {
	var buf bytes.Buffer
	dim := byte(size)
	if size >= 256 {
		dim = 0
	}
	_ = binary.Write(&buf, binary.LittleEndian, []uint16{0, 1, 1})
	buf.Write([]byte{dim, dim, 0, 0})
	_ = binary.Write(&buf, binary.LittleEndian, []uint16{1, 32})
	_ = binary.Write(&buf, binary.LittleEndian, []uint32{uint32(len(pngData)), 22})
	buf.Write(pngData)
	return buf.Bytes()
}
