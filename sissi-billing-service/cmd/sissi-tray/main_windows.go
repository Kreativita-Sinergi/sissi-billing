//go:build windows

// Ikon Sissi Billing di tray Windows (pojok kanan bawah): status server,
// alamat untuk TV & PC warnet, dan tombol Buka kasir / Backup / Restart.
// Dipasang installer dan menyala otomatis saat login. Build:
//
//	GOOS=windows go build -ldflags "-H windowsgui" -o sissi-billing-tray.exe ./cmd/sissi-tray
package main

import (
	"encoding/json"
	"flag"
	"fmt"
	"image/color"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"syscall"
	"time"

	"fyne.io/systray"
	"golang.org/x/sys/windows"
)

var (
	dataDir = flag.String("data", filepath.Join(programData(), "Sissi Billing"), "folder data server")

	green = color.RGBA{22, 163, 74, 255}
	amber = color.RGBA{217, 119, 6, 255}
	red   = color.RGBA{220, 38, 38, 255}
)

func programData() string {
	if v := os.Getenv("ProgramData"); v != "" {
		return v
	}
	return `C:\ProgramData`
}

func main() {
	flag.Parse()
	// Satu ikon saja walau dibuka berkali-kali.
	name, _ := windows.UTF16PtrFromString(`Local\SissiBillingTray`)
	if _, err := windows.CreateMutex(nil, false, name); err == windows.ERROR_ALREADY_EXISTS {
		return
	}
	systray.Run(onReady, nil)
}

type info struct {
	Port    string `json:"port"`
	Version string `json:"version"`
}

func readInfo() info {
	in := info{Port: "8080"}
	if b, err := os.ReadFile(filepath.Join(*dataDir, "info.json")); err == nil {
		_ = json.Unmarshal(b, &in)
	}
	if in.Port == "" {
		in.Port = "8080"
	}
	return in
}

func onReady() {
	systray.SetIcon(statusIcon(amber))
	systray.SetTitle("Sissi Billing")
	systray.SetTooltip("Sissi Billing — memeriksa server…")

	mStatus := systray.AddMenuItem("Memeriksa server…", "")
	mStatus.Disable()
	mAddr := systray.AddMenuItem("Alamat untuk TV & PC: …", "Klik untuk menyalin")
	systray.AddSeparator()
	mOpen := systray.AddMenuItem("Buka kasir", "Buka aplikasi kasir di browser")
	mBackup := systray.AddMenuItem("Backup sekarang", "Simpan salinan database sekarang")
	mBackupDir := systray.AddMenuItem("Buka folder backup", "")
	mRestart := systray.AddMenuItem("Nyalakan ulang server", "")
	mLog := systray.AddMenuItem("Lihat log server", "")
	systray.AddSeparator()
	mGuide := systray.AddMenuItem("Panduan (PDF)", "")
	mQuit := systray.AddMenuItem("Sembunyikan ikon ini", "Server tetap berjalan")

	var mu sync.Mutex
	addr := ""
	refresh := func() {
		in := readInfo()
		ok, ver := health(in.Port)
		ips := lanAddresses()
		mu.Lock()
		defer mu.Unlock()
		if len(ips) > 0 {
			addr = ips[0] + ":" + in.Port
			mAddr.SetTitle("Alamat untuk TV & PC: " + addr)
			mAddr.Enable()
		} else {
			addr = ""
			mAddr.SetTitle("Belum tersambung ke Wi-Fi/LAN")
			mAddr.Disable()
		}
		if ok {
			systray.SetIcon(statusIcon(green))
			mStatus.SetTitle("● Server menyala · v" + ver)
			systray.SetTooltip("Sissi Billing — server menyala\n" + addr)
		} else {
			systray.SetIcon(statusIcon(red))
			mStatus.SetTitle("● Server mati — klik Nyalakan ulang")
			systray.SetTooltip("Sissi Billing — server MATI")
		}
	}
	refresh()
	go func() {
		for range time.Tick(5 * time.Second) {
			refresh()
		}
	}()

	go func() {
		for {
			select {
			case <-mOpen.ClickedCh:
				open("http://localhost:" + readInfo().Port)
			case <-mAddr.ClickedCh:
				mu.Lock()
				a := addr
				mu.Unlock()
				if a != "" {
					_ = copyText("http://" + a)
					mAddr.SetTitle("Tersalin: http://" + a)
				}
			case <-mBackup.ClickedCh:
				runServerAsAdmin("backup", "--data", *dataDir)
			case <-mBackupDir.ClickedCh:
				open(filepath.Join(*dataDir, "backups"))
			case <-mRestart.ClickedCh:
				runServerAsAdmin("restart")
				systray.SetIcon(statusIcon(amber))
				mStatus.SetTitle("Menyalakan ulang…")
			case <-mLog.ClickedCh:
				shell("open", "notepad.exe", syscall.EscapeArg(filepath.Join(*dataDir, "logs", "server.log")))
			case <-mGuide.ClickedCh:
				open("https://billing.sissi.id/panduan-sissi-billing.pdf")
			case <-mQuit.ClickedCh:
				systray.Quit()
				return
			}
		}
	}()
}

func health(port string) (bool, string) {
	c := &http.Client{Timeout: 2 * time.Second}
	res, err := c.Get("http://127.0.0.1:" + port + "/health")
	if err != nil {
		return false, ""
	}
	defer res.Body.Close()
	b, _ := io.ReadAll(io.LimitReader(res.Body, 4096))
	var h struct {
		Data struct {
			Version string `json:"version"`
		} `json:"data"`
	}
	_ = json.Unmarshal(b, &h)
	return res.StatusCode == http.StatusOK, h.Data.Version
}

func open(target string) { shell("open", target, "") }

// runServerAsAdmin: backup & restart butuh izin Administrator (.env dan
// layanan Windows), jadi Windows menampilkan konfirmasi UAC.
func runServerAsAdmin(args ...string) {
	exe, _ := os.Executable()
	server := filepath.Join(filepath.Dir(exe), "sissi-billing-server.exe")
	quoted := make([]string, len(args))
	for i, a := range args {
		quoted[i] = syscall.EscapeArg(a)
	}
	if args[0] == "backup" {
		// Jendela tetap terbuka supaya hasil backup terbaca.
		shell("runas", "cmd.exe", fmt.Sprintf(`/k ""%s" %s"`, server, strings.Join(quoted, " ")))
		return
	}
	shell("runas", server, strings.Join(quoted, " "))
}

func shell(verb, file, args string) {
	v, _ := windows.UTF16PtrFromString(verb)
	f, _ := windows.UTF16PtrFromString(file)
	var a *uint16
	if args != "" {
		a, _ = windows.UTF16PtrFromString(args)
	}
	show := int32(windows.SW_SHOWNORMAL)
	if verb == "runas" && !strings.HasSuffix(strings.ToLower(file), "cmd.exe") {
		show = windows.SW_HIDE
	}
	_ = windows.ShellExecute(0, v, f, a, nil, show)
}

// copyText menaruh teks di clipboard lewat clip.exe bawaan Windows.
func copyText(s string) error {
	cmd := newHidden("cmd", "/c", "clip")
	cmd.Stdin = strings.NewReader(s)
	return cmd.Run()
}
