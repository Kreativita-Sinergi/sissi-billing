# Sissi Billing

Sistem billing rental PlayStation & PC: satu server, kasir/monitor berbasis web
(PC kasir, laptop, atau tablet), satu aplikasi di setiap Android TV, dan satu
aplikasi di setiap PC warnet. Stack: Go (Gin + pgx, **tanpa GORM**), React (web
kasir), dan Flutter (Riverpod, Dio + Retrofit, Freezed) untuk TV & PC.

```
┌──────────────────────────┐     REST + WebSocket     ┌───────────────────────────┐
│ sissi-billing-web        │ ───────────────────────► │ sissi-billing-service     │
│ React · kasir (browser)  │ ◄─── station.updated ─── │ Go · Gin · pgx · Postgres │
└──────────────────────────┘                          │  • scheduler 2 dtk        │
┌──────────────────────────┐  REST + WebSocket + UDP  │  • hub WebSocket          │
│ sissi-billing-tv / -pc   │ ───────────────────────► │  • discovery UDP :47900   │
│ Flutter · TV & PC (× N)  │ ◄── state/warning/timeup │                           │
└──────────────────────────┘                          └───────────────────────────┘
```

| Folder | Isi |
| --- | --- |
| [`sissi-billing-service`](sissi-billing-service) | Server API. Layer `routes → middleware → controller → service → repository`, SQL murni lewat pgx, migrasi tertanam, seeder, data demo. Kontrak lengkap di [`API.md`](sissi-billing-service/API.md). |
| [`sissi-billing-web`](sissi-billing-web) | Kasir & monitor web (PWA): browser PC kasir, laptop, atau tablet. |
| [`sissi-billing-owner`](sissi-billing-owner) | Aplikasi Android pemilik rental: isi kasir web (monitor, transaksi, laporan, pengaturan, …) untuk HP. |
| [`sissi-billing-tv`](sissi-billing-tv) | Aplikasi Android TV: layar tunggu, hitung mundur, pesan makanan, panggil kasir, kunci layar saat waktu habis. |
| [`sissi-billing-pc`](sissi-billing-pc) | Aplikasi PC warnet (Windows): layar kunci, timer di pojok, perintah jarak jauh dari kasir. |

## Multi-tenant (SaaS)

Satu server bisa melayani banyak rental. Rental baru mendaftar sendiri (`POST /auth/register`,
uji coba 14 hari) dan langsung mendapat tarif & paket awal. Setiap tabel milik rental punya
`tenant_id`; middleware mengisi tenant ke context dari akun login (atau dari TV), dan setiap
query repository menyaring/mengisi `tenant_id` dari context — tanpa tenant, query ditolak.
Foreign key komposit `(tenant_id, id)` membuat database sendiri menolak relasi lintas rental.
WebSocket monitor dikelompokkan per rental; scheduler memproses semua rental dengan
pengaturannya masing-masing. TV belum milik rental mana pun sampai kodenya diklaim kasir.
Instalasi lama (satu rental) otomatis menjadi rental bawaan saat migrasi `000006_tenants.sql`.

Variabel lingkungan: `TRIAL_DAYS` (bawaan lama trial, default 14 — bisa diganti di pengaturan
platform), `TRIAL_ENFORCE` (`true` = paksa pemblokiran trial/langganan habis; tanpa itu diatur di
pengaturan platform, bawaan mati), `REGISTER_LIMIT_PER_HOUR` (default 5 per IP).

**Admin Sissi** memakai halaman login yang sama, tetapi akunnya bukan pemilik rental: ia berada
di tenant platform internal (`tenants.kind = 'platform'`, id `…0000ad`, migrasi `000007`) yang
tidak muncul di daftar rental, tanpa trial, dan tidak bisa dinonaktifkan. **Setiap akun aktif di
tenant platform adalah admin** (`PLATFORM_ADMINS` tidak lagi diperlukan dan tidak pernah memperluas
akses ke akun rental). Akun pertama dibuat dengan `./sissi-billing create-platform-admin` (password
acak ditulis ke `platform-admin-credentials.txt`, mode 600); admin lain ditambah dari menu **Tim
admin**. Setelah login web langsung membuka menu khusus admin (grup "Sissi"):

| Halaman | Isi |
| --- | --- |
| `/admin` Beranda admin | Jumlah rental per status, TV online, transaksi & pendapatan semua rental (hari ini, 30 hari), pendapatan langganan bulan ini, grafik pendaftaran 30 hari, rental yang akan habis ≤ 7 hari, pendaftar terbaru |
| `/admin/rental` (+ `/:id`) | Daftar & rincian rental: status (trial / trial habis / aktif s.d. … / langganan habis / nonaktif), catat & hapus pembayaran langganan, perpanjang trial, ganti nama, nonaktifkan, reset password & aktif/nonaktifkan akun pemilik/kasir, stasiun & TV (hanya baca), catatan internal, log terbaru |
| `/admin/pengumuman` | Pengumuman untuk semua rental (banner di aplikasi kasir, bisa ditutup per pengumuman) |
| `/admin/pengaturan` | Lama trial, kontak WhatsApp/email & catatan harga untuk halaman depan (`GET /public/config`), pemblokiran trial/langganan habis |
| `/admin/tim` | Akun Admin Sissi (tambah dengan password sementara, nonaktifkan, reset, hapus) |
| `/admin/log` | Log setiap perubahan oleh Admin Sissi (filter rental, aksi, tanggal) |

Langganan dicatat manual (tunai/transfer/QRIS di luar aplikasi): setiap pembayaran N bulan
memperpanjang `tenants.paid_until` dari `max(sekarang, paid_until)`. Migrasi `000008`–`000011`
(langganan, bantuan pemilik, pengumuman & pengaturan, log aktivitas) hanya menambah kolom/tabel.

## Fitur utama

- **Monitor real-time** semua stasiun: cincin hitung mundur, status (main/jeda/habis/kosong/perawatan), TV online/offline, tagihan berjalan.
- **Dua mode billing**: *paket* (prabayar, berhenti otomatis) dan *argo* (bayar akhir, tarif per jam dengan minimum & pembulatan blok).
- Mulai, **tambah waktu**, **jeda/lanjut**, stop, **pindah stasiun**, batal — semua tercatat di linimasa sesi.
- **Peringatan otomatis** N menit sebelum habis (di TV & PC), **auto-stop** + layar "Waktu Habis" di TV.
- **Pesanan F&B** masuk tagihan sesi, stok berkurang otomatis; **Kasir F&B** untuk pembeli tanpa sesi.
- Pembayaran tunai/QRIS/transfer/debit, diskon, pajak, kembalian, **cetak struk 80 mm**, batalkan transaksi (pemilik).
- **Perangkat TV**: pairing kode 6 digit, kenali TV, kirim pesan ke layar, panggilan dari TV (bantuan, pesan makanan, tambah waktu).
- **Dashboard & laporan**: pendapatan harian, jam ramai, per konsol, per stasiun, produk terlaris, metode bayar, per kasir.
- **Member & saldo deposit**: isi ulang (dengan bonus promo), bayar main/F&B pakai saldo, refund otomatis saat transaksi dibatalkan, riwayat mutasi, statistik kunjungan.
- **Booking/reservasi**: jadwal per stasiun (timeline jam), cegah bentrok, check-in satu klik memulai sesi, otomatis "tidak datang" setelah masa tunggu, peringatan di monitor & layar TV.
- **Tarif berdasarkan jam**: happy hour siang, tarif malam, akhir pekan — argo dihitung menit demi menit sesuai jam main; harga yang berlaku tampil di monitor & TV.
- **Shift kasir**: buka laci dengan modal awal, tutup dengan hitung uang fisik, selisih kas langsung terlihat & bisa dicetak.
- Pesanan makanan & tambah waktu dari TV bisa **disetujui satu klik** — langsung masuk tagihan.
- **Kontrol daya IoT** per stasiun (webhook, Tasmota, ESPHome, Tuya bridge, HDMI-CEC): nyala otomatis saat sesi mulai, mati setelah jeda saat sesi selesai, atau manual dari monitor.
- **Halaman publik rental** (`/p/:slug`): stasiun, tarif & booking online; **QR meja** (`/q/:slug/:code`): pelanggan melihat sisa waktu, pesan F&B, tambah waktu, dan memanggil kasir tanpa TV. Cetak QR dari **Pengaturan → QR Meja & Link Booking**.
- **Paket kombo**: paket main + produk F&B; stok berkurang dan item tampil "Termasuk" di tagihan.
- **Poin loyalitas member**: dapat poin tiap transaksi, tukar poin jadi potongan, riwayat poin, dikembalikan saat transaksi dibatalkan.
- **Multi-cabang**: pemilik menautkan beberapa rental ke satu grup dan melihat ringkasan semua cabang di Laporan.
- **Ekspor CSV** transaksi & laporan (terbuka rapi di Excel), shortcut **F1–F8**.
- Keamanan: batas percobaan login, wajib ganti password bawaan.
- Peran **Pemilik** & **Kasir**; akses kasir bisa dibatasi ke **PlayStation saja**, **PC warnet saja**, atau keduanya.
- **Jenis usaha** di Pengaturan: nyalakan billing PlayStation, PC warnet, atau keduanya.
- **Saldo waktu member**: member membeli paket jam, main kapan saja dari Monitor (mode *Saldo member*); sisa waktu saat dihentikan kembali ke saldonya.
- **Rekap bulanan** di Laporan (pilih tahun, klik bulan untuk laporan lengkap, ekspor CSV) dan pilihan **Bulan lalu** / pilih bulan tertentu.

## Memasang di rental (Windows)

1. **Server** — unduh **billing.sissi.id/server** (`Setup-Sissi-Billing-Server.exe`) di PC
   server (bisa PC kasir yang sama), jalankan, buat password akun **admin** & **kasir**,
   klik *Pasang*. PostgreSQL ikut di dalam installer; database, firewall (TCP 8080,
   UDP 47900 untuk LAN), layanan Windows yang menyala tanpa login, dan backup harian
   diatur otomatis. Ikon Sissi Billing di tray menampilkan status dan alamat IP server.
   Rincian & cara merakit: `sissi-billing-service/deploy/windows/README.md`.
2. **Tanpa installer** (Linux/manual) — PostgreSQL 15+ dan paket zip lama
   (`deploy/windows/package.sh`, `install.bat`) tetap bisa dipakai.
3. **Kasir** — di PC kasir atau tablet buka `http://<IP-PC-server>:8080` di
   Chrome/Edge (server menyajikan web kasir, lihat `WEB_DIR`), lalu menu ⋮ →
   *Instal Sissi Billing*. Login `admin` dengan password yang dibuat saat
   pemasangan. Buka **Shift** tiap awal jaga.
4. **Setiap TV** — pasang APK `sissi-billing-tv`. TV langsung memakai server
   internet; untuk server lokal tekan **Ganti Server** di layar pairing, lalu pilih
   server yang ditemukan di LAN (atau ketik IP-nya). Di kasir buka **Perangkat →
   Pasangkan** dan masukkan kode yang tampil di TV. Berikan izin *Tampilkan di atas
   aplikasi lain*.
5. **Setiap PC warnet** — unduh zip di **billing.sissi.id/pc**, ekstrak, jalankan
   `sissi_billing_pc.exe`. Ctrl+Shift+F12 + PIN → alamat server `<IP-PC-server>`,
   lalu pasangkan seperti TV. Ganti PIN admin bawaan (`2580`).

TV dan PC harus berada di jaringan lokal yang sama — **atau** semuanya memakai
server internet: kasir dibuka di `https://billing.sissi.id` (web di Vercel, otomatis
memakai API `apibilling.sissi.id`). Pastikan IP PC server tetap
(atur DHCP reservation di router) supaya TV selalu menemukan server.

### Internet putus & mati lampu

- **Internet putus** (listrik & LAN normal): semua tetap jalan lewat server lokal.
  Bila *Sinkron Cloud* aktif, perubahan menumpuk di antrean dan dikirim ke cloud
  begitu internet kembali.
- **Mati lampu**: pasang **UPS untuk PC server dan router**. Begitu server menyala
  lagi setelah mati lebih dari 2 menit, sesi yang tadi berjalan **dijeda otomatis
  sejak server mati** dan kasir melihat pita *Server sempat mati* dengan pilihan
  **Ganti waktu** (waktu mati tidak dihitung) atau **Tetap dihitung**.

## Pengembangan cepat (macOS/Linux)

```bash
cd sissi-billing-service && cp .env.example .env   # sesuaikan DB_USER
createdb sissi_billing && go run .                  # server di :8080
go run ./cmd/seed-demo                              # opsional: riwayat 14 hari

cd ../sissi-billing-web && npm install && npm run dev  # kasir di http://localhost:5173
cd ../sissi-billing-tv && flutter run                # ke Android TV / emulator TV
cd ../sissi-billing-pc && flutter run -d windows     # PC warnet (di Windows)
```
