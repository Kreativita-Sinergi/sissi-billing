# Sissi Billing Service

Backend REST + WebSocket untuk Sissi Billing. Go, Gin, **pgx tanpa ORM**, PostgreSQL.
Lihat [`API.md`](API.md) untuk kontrak endpoint dan pesan WebSocket.

## Struktur

```
config/       koneksi pgx + migrasi tertanam (config/migrations/*.sql)
controller/   transport HTTP (bind DTO → service → JSON)
data/         DTO request & response
entity/       model tabel
helper/       response, error, pricing (RentalAmount), keamanan, mapper/
middleware/   JWT kasir, peran pemilik, token perangkat TV, CORS
realtime/     hub WebSocket (monitor & TV) + discovery UDP :47900
repository/   SQL murni; transaksi dibawa lewat context (TxManager)
routes/       perakitan dependency + daftar rute
seeder/       data awal saat database kosong
service/      logika bisnis: sesi, timer, pembayaran, perangkat, laporan
cmd/seed-demo riwayat transaksi 14 hari untuk mencoba dashboard
```

Alur: `routes → middleware → controller → service → repository → database`.

## Menjalankan

```bash
cp .env.example .env          # isi DB_* dan JWT_SECRET
createdb sissi_billing
go run .                      # migrasi + seeder otomatis, server :8080
go test ./...                 # tes integrasi memakai database sissi_billing_test (dibuat otomatis)
```

Akun awal: `admin / admin123` (pemilik), `kasir / kasir123` (kasir).

### Server internet (produksi)

Terpasang di `129.226.155.180` (server bersama Sissi) sebagai layanan systemd
`sissi-billing` di `/home/ubuntu/sissi-billing-service`, port lokal `8095`, di
belakang nginx dengan nama `billing.sissi.id`. Database `sissi_billing` di
PostgreSQL host. Akun awal ada di `initial-credentials.txt` di folder tersebut.

```bash
./deploy/linux/deploy.sh          # tes → build linux/amd64 → kirim → restart → cek /health
```

`deploy/linux/setup-server.sh` (dipanggil otomatis, idempoten) membuat database,
`.env` dengan rahasia acak, unit systemd, dan situs nginx. HTTPS:
`sudo certbot --nginx -d billing.sissi.id` setelah DNS A record mengarah ke server.

### Build untuk Windows

```bash
GOOS=windows GOARCH=amd64 go build -o bin/sissi-billing-server.exe .
```

Salin `bin/sissi-billing-server.exe`, `.env`, dan isi [`deploy/windows`](deploy/windows) ke PC
server, lalu jalankan `install.bat` sebagai administrator (firewall, auto-start, backup harian).

## Cara kerja timer

- Waktu main = `sekarang − mulai − total jeda`. Server satu-satunya sumber
  kebenaran; klien hanya menghitung mundur dari potret `server_time`.
- Scheduler tiap 2 detik: kirim `warning` saat sisa ≤ `warn_before_minutes`,
  lalu hentikan sesi paket yang habis (status `ended`) dan kirim `timeup` ke TV.
- Tagihan argo: menit dibulatkan naik, minimal `min_minutes`, dibulatkan per
  `rounding_minutes`, rupiah dibulatkan ke Rp100 (`helper/pricing.go`).
- Satu stasiun hanya boleh punya satu sesi belum dibayar (indeks unik parsial).
- Sesi yang habis saat server mati dihentikan tepat di detik jatahnya habis,
  bukan saat server menyala lagi.

## Shift kasir

Hanya satu shift terbuka sekaligus (satu laci kas). Setiap transaksi otomatis
menempel ke shift yang terbuka. Saat ditutup: kas seharusnya = modal awal +
penjualan tunai, dibandingkan dengan uang fisik yang dihitung kasir.
