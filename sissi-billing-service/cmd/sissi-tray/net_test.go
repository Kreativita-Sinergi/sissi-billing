package main

import (
	"bytes"
	"image/color"
	"image/png"
	"testing"
)

func TestStatusIconIsICOWithPNG(t *testing.T) {
	ico := statusIcon(color.RGBA{22, 163, 74, 255})
	if len(ico) < 30 || ico[2] != 1 || ico[4] != 1 {
		t.Fatalf("header ICO salah: % x", ico[:8])
	}
	img, err := png.Decode(bytes.NewReader(ico[22:]))
	if err != nil {
		t.Fatal(err)
	}
	if img.Bounds().Dx() != 64 {
		t.Fatalf("ukuran %d", img.Bounds().Dx())
	}
	// Titik status di pojok kanan bawah.
	r, g, _, _ := img.At(50, 50).RGBA()
	if g>>8 != 163 || r>>8 != 22 {
		t.Fatalf("titik status tidak tergambar: %v", img.At(50, 50))
	}
}

func TestVirtualAdapter(t *testing.T) {
	for name, want := range map[string]bool{"Wi-Fi": false, "Ethernet": false, "vEthernet (WSL)": true, "VirtualBox Host-Only Network": true} {
		if virtualAdapter(name) != want {
			t.Fatalf("%s", name)
		}
	}
}
