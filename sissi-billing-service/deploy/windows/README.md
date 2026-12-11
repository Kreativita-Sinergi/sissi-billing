# Server lokal untuk Windows

## Installer (cara utama)

`Setup-Sissi-Billing-Server.exe` — satu berkas berisi server, kasir web, PostgreSQL 17
bawaan, dan ikon tray. Pemilik rental cukup klik **Berikutnya** sampai selesai:

1. Buat password akun **admin** (pemilik) dan **kasir** (minimal 6 karakter).
2. Installer (`sissi-billing-server.exe install`, lihat `install_windows.go`):
   - menyiapkan database di `C:\ProgramData\Sissi Billing\pgdata` dengan password acak
     (PostgreSQL hanya di `127.0.0.1:5433`, tidak bentrok dengan PostgreSQL lain),
   - menulis `C:\ProgramData\Sissi Billing\.env` (hanya Administrator/SYSTEM yang bisa baca),
   - membuka firewall TCP 8080 & UDP 47900 untuk subnet lokal saja,
   - mendaftarkan layanan Windows **SissiBillingDB** dan **SissiBilling** (menyala saat PC
     hidup tanpa perlu login, dinyalakan ulang otomatis bila mati),
   - backup harian jam 23:30 ke `C:\ProgramData\Sissi Billing\backups` (30 hari) — dijalankan
     server sendiri (`BACKUP_DIR` di `.env`).
3. Ikon tray `sissi-billing-tray.exe` (pojok kanan bawah): status hijau/merah, alamat IP untuk
   TV & PC, Buka kasir, Backup sekarang, Buka folder backup, Nyalakan ulang, Lihat log.

Memperbarui = jalankan Setup versi baru (data, password, `.env` tetap). Mencopot lewat
*Aplikasi* Windows menghapus layanan & firewall; **data tetap** di `C:\ProgramData\Sissi Billing`
dan dipakai lagi saat dipasang ulang. Log: `logs\install.log` dan `logs\server.log` di folder itu.

Pemasangan diam (mis. oleh teknisi):
`Setup-Sissi-Billing-Server.exe /VERYSILENT /OWNERPASS=... /KASIRPASS=...`

Pulihkan backup (Command Prompt sebagai Administrator):

```
cd "C:\Program Files\Sissi Billing\pgsql\bin"
pg_restore --clean -h 127.0.0.1 -p 5433 -U postgres -d sissi_billing "C:\ProgramData\Sissi Billing\backups\sissi_billing_YYYYMMDD_HHMM.backup"
```
(password = `DB_PASS` di `.env`).

### Merakit & menerbitkan

- `installer/sissi-billing.iss` (Inno Setup 6.5+) + `installer/build.ps1` merakit di Windows:
  server & tray (Go), kasir web (Vite, tanpa `VITE_API_URL`), PostgreSQL resmi EnterpriseDB
  (hash dikunci di `build.ps1`; hanya `bin`, `lib`, `share`), dan VC++ runtime (tanda tangan
  Microsoft diperiksa).
- `.github/workflows/server-installer.yml` merakit lalu **menguji di Windows sungguhan**: pasang
  diam, login admin/kasir, password bawaan ditolak, backup, perbarui, server dimatikan paksa lalu
  pulih, copot (data tetap), pasang ulang. Hasilnya di tab Actions.
- `./deploy/windows/publish.sh` mengunduh artifact CI yang lulus untuk HEAD dan menerbitkannya ke
  **billing.sissi.id/server**; lalu isi `SERVER_PKG.size` di `sissi-billing-web/src/lib/download.ts`.

## Paket zip lama (manual, PostgreSQL dipasang sendiri)

Rental yang sudah memakai paket zip boleh tetap memakainya. Untuk pindah ke installer, backup
dulu (`backup-database.bat`), pasang Setup, lalu pulihkan backup itu ke database baru dengan
`pg_restore` di atas, kemudian copot `uninstall.bat` versi zip. Dirakit dengan `package.sh`.

Isi folder yang disalin ke PC server (biasanya PC kasir):

```
sissi-billing-server.exe   ← hasil: GOOS=windows GOARCH=amd64 go build -o sissi-billing-server.exe .
web\                       ← isi folder dist hasil `npm run build` di repo sissi-billing-web
.env                       ← salin dari .env.example, isi DB_* dan JWT_SECRET, serta WEB_DIR=web
install.bat                ← sekali jalan (Run as administrator)
set-passwords.bat          ← dipanggil install.bat: password akun awal
start-server.bat           ← jalankan manual dengan jendela + log
run-hidden.vbs             ← dipakai auto-start
backup-database.bat        ← backup manual / terjadwal
uninstall.bat
```

Paket siap pakai (zip berisi semua di atas) bisa diunduh di **billing.sissi.id/server**;
dirakit dengan `./deploy/windows/package.sh` dan diterbitkan dengan `./deploy/windows/publish.sh`.

1. Instal PostgreSQL 15+ (centang *Command Line Tools*), buat database `sissi_billing`.
2. Klik kanan `install.bat` → **Run as administrator**. Pertama kali, `.env` dibuat dari
   `.env.example` dan dibuka di Notepad: isi `DB_PASS`, simpan, lalu jalankan `install.bat`
   lagi. `JWT_SECRET` diisi acak otomatis bila masih kosong, lalu Anda diminta membuat
   password akun **admin** (pemilik) dan **kasir** (minimal 6 karakter); disimpan di `.env`
   sebagai `SEED_*_PASSWORD` dan dipakai saat database masih kosong, jadi instalasi baru
   tidak memakai password bawaan `admin123` / `kasir123`. Skrip ini lalu:
   - membuka TCP 8080 & UDP 47900 di Windows Firewall (jaringan Private),
   - menyalakan server otomatis setiap Windows login (tanpa jendela),
   - membuat backup harian jam 23:30 ke `backups\` (disimpan 30 hari).
3. Log server ada di `logs\server.log`.
4. Kasir dibuka di browser: **http://localhost:8080** di PC server, atau
   **http://<IP-PC-server>:8080** dari PC/laptop lain di Wi-Fi yang sama. Di Chrome
   atau Edge pilih menu ⋮ → *Instal Sissi Billing* supaya kasir punya ikon sendiri
   di desktop dan terbuka seperti aplikasi biasa.

Pulihkan backup:
`pg_restore --clean -h 127.0.0.1 -U postgres -d sissi_billing backups\sissi_billing_YYYYMMDD_HHMM.backup`
