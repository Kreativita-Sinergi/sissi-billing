# Paket server untuk Windows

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
