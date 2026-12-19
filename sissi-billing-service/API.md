# Sissi Billing API

Base URL: `http://<ip-server>:8080/api/v1`. Semua respons JSON berbentuk:

```json
{ "status": true, "message": "!OK", "data": { ... } }
```

Error: `status: false`, `message` berisi kalimat yang siap ditampilkan ke pengguna, detail di `error.code` / `error.details`.
Bentuk persis setiap objek ada di [`data/response/response.go`](data/response/response.go) (nama field JSON = tag `json`).
Uang selalu rupiah utuh (integer). Waktu ISO-8601 dengan zona.

## Multi-tenant (banyak rental)

Satu server melayani banyak rental (tenant). Data setiap rental terpisah penuh: stasiun, sesi,
transaksi, member, booking, shift, menu, tarif, pengaturan, QRIS, TV, dan penomoran
(`SS-…-0001`, `TRX-…`, `M0001`) semuanya per rental. ID milik rental lain dijawab 404.

- Tenant request diambil dari akun yang login (dicek ke database setiap request), atau dari TV
  untuk rute `/device/*`. Akun yang dihapus/dinonaktifkan langsung kehilangan akses.
- `tenant.status`: `trial` · `active` · `suspended`. Rental `suspended` → **403**
  `error.code = "TENANT_SUSPENDED"`, pesan "Akun rental ini dinonaktifkan. Hubungi Sissi." (juga saat login).
- `tenant.access` (turunan): `trial` · `trial_expired` · `active` · `subscription_expired` · `suspended`
  (lihat **Langganan** di bawah). Trial / langganan yang habis bawaannya **tidak** diblokir. Bila
  Admin Sissi menyalakan `enforce_expiry` di pengaturan platform (atau server dijalankan dengan env
  `TRIAL_ENFORCE=true`, yang memaksa menyala), **perubahan data** (semua method selain GET/HEAD)
  ditolak **402** `error.code = "TRIAL_EXPIRED"` ("Masa uji coba sudah berakhir. Hubungi Sissi untuk
  berlangganan.") atau `"SUBSCRIPTION_EXPIRED"` ("Langganan rental ini sudah berakhir. Hubungi Sissi
  untuk memperpanjang."). Membaca data, login, `GET /auth/me`, dan `POST /auth/change-password` tetap
  boleh; TV tetap bisa membaca state dan melaporkan input HDMI, tetapi `POST /device/call` ditolak.
- Username unik di seluruh server (dipakai untuk login). Data yang ada sebelum multi-tenant milik
  rental bawaan `00000000-0000-0000-0000-000000000001`.

Objek `tenant`:

```json
{ "id": "uuid", "name": "Rental Budi", "status": "trial", "trial_ends_at": "2026-11-11T21:00:41+07:00", "days_left": 14,
  "is_platform": false, "paid_until": null, "plan": "", "access": "trial" }
```

`days_left` = sisa hari dibulatkan ke atas (0 bila sudah lewat); `null` bila bukan `trial`.
`paid_until` = akhir langganan yang sudah dibayar (`null` = belum pernah berlangganan), `plan` = nama
paket ("Bulanan", "Tahunan", …). `access`:

| `access` | Kapan | Label |
| --- | --- | --- |
| `trial` | `status = trial` dan `trial_ends_at` belum lewat (atau kosong) | Trial |
| `trial_expired` | `status = trial` dan `trial_ends_at` sudah lewat | Trial habis |
| `active` | `status = active` dan `paid_until` kosong atau belum lewat | Aktif (berlangganan s.d. `paid_until`) |
| `subscription_expired` | `status = active` dan `paid_until` sudah lewat | Langganan habis |
| `suspended` | `status = suspended` | Nonaktif |

`is_platform: true` hanya untuk tenant internal tim Sissi (lihat **Admin Sissi**); untuknya
`trial_ends_at`, `days_left`, `paid_until` selalu `null` dan `access` = `active`.

### Pendaftaran rental

`POST /auth/register` (tanpa login):

```json
{ "business_name": "Rental Budi", "name": "Budi", "email": "budi@example.com", "phone": "081234567890", "password": "minimal8" }
```

→ **201** dengan `data` sama persis dengan login: `{token, user, must_change_password, tenant}`.
Membuat tenant (`trial`, `trial_ends_at` = sekarang + lama trial dari pengaturan platform — bawaan env
`TRIAL_DAYS`, default 14), pengaturan
(nama rental & HP), akun pemilik dengan `username` = email (huruf kecil), serta tarif awal
"Reguler PS4" Rp8.000/jam & "Reguler PS5" Rp12.000/jam (minimal 30 menit, blok 5 menit) dan paket
1/2/3 Jam per konsol. Belum ada stasiun maupun menu. Semua dalam satu transaksi database.

Konfigurasi publik untuk halaman depan: `GET /public/config` (tanpa login, `Cache-Control: max-age=300`,
di-cache juga di server) → `{contact_whatsapp, whatsapp_url, contact_email, pricing_note, show_pricing, trial_days}`.
`whatsapp_url` = `https://wa.me/62…` (kosong bila nomor belum diisi); `pricing_note` kosong bila
`show_pricing = false`.

Error (400, `message` menyebut kolomnya): "Nama rental wajib diisi…", "Nama kamu wajib diisi…",
"Email tidak valid", "Nomor HP/WhatsApp tidak valid" (8–15 angka), "Password minimal 8 karakter",
"Password terlalu mudah ditebak…"; **409** "Email sudah terdaftar"; **429** bila lebih dari 5
pendaftaran per jam dari IP yang sama (`REGISTER_LIMIT_PER_HOUR`).

## Aplikasi TV (Android TV)

| Method | Path | Keterangan |
| --- | --- | --- |
| POST | `/device/register` | Body `{model, app_version}` → `{device_id, token, pair_code}`. Simpan `token` permanen di TV. |
| GET | `/device/state` | Header `X-Device-Token`. → `DeviceStateResponse`. Bila 401: token hilang/dihapus → daftar ulang. |
| POST | `/device/call` | Header `X-Device-Token`. Body `{kind: help|order|extend|other, message, items?: [{product_id, qty}], package_id?}` → panggil kasir. `items` (pesanan) dan `package_id` (tambah waktu) membuat panggilan bisa disetujui kasir dengan satu klik. |
| PUT | `/device/inputs` | Header `X-Device-Token`. Body `{inputs: [{id, label}]}` — daftar input HDMI di TV (id dari `TvInputManager`). Dikirim setiap tersambung; daftar yang sama diabaikan. Pilihan kasir yang tidak ada lagi kembali ke otomatis. |
| PUT | `/device/tv-control/result` | Header `X-Device-Token`. `{id, ok, message, code?, devices?}` — jawaban atas event `tv_control` / `station.power`. `id` kosong + `ok:false` = perintah otomatis gagal → kasir menerima event `device.tv_control_failed`. |
| GET | `/device/tv-background?v=<image_version>` | Header `X-Device-Token`. Gambar background upload rental (byte mentah, `Content-Type` gambar; boleh di-cache per versi). 404 = belum ada / TV belum dipasangkan. |
| WS | `/device/ws?token=<token>&app_version=<versi>` | Lihat pesan di bawah. `app_version` (opsional) memperbarui versi yang tampil di kasir. |

TV yang baru mendaftar belum milik rental mana pun: `state` berisi pengaturan netral
(`business_name: "Sissi Billing"`, `paired: false`) dan `pair_code`. TV menjadi milik sebuah rental
saat kasir rental itu mengetik kodenya (`POST /devices/pair`); setelah dilepas (`unpair`, stasiun
dihapus, atau digantikan TV lain di stasiun yang sama) TV kembali tanpa rental dengan kode baru.

Discovery LAN: kirim broadcast UDP berisi teks `SISSI_BILLING_DISCOVER` ke port `47900`. Server menjawab
`{"service":"sissi-billing","name":"<nama rental>","port":8080}`; alamat server = IP pengirim jawaban.

Pesan WebSocket ke TV (`{"type": ..., "data": ...}`):

| type | data |
| --- | --- |
| `state` | `DeviceStateResponse` — dikirim saat tersambung dan setiap ada perubahan. Ganti seluruh state layar dengan ini. |
| `warning` | `{station_id, station_name, session_id, minutes_left, remaining_seconds}` — sisa waktu ≤ batas peringatan. |
| `timeup` | `{station_id, station_name, session_id}` — waktu paket habis (state baru menyusul). |
| `identify` | `{name}` — kasir menekan "Kenali TV": kedipkan layar / tampilkan nama besar beberapa detik. |
| `message` | `{text, from}` — pesan dari kasir, tampilkan sebagai banner. |
| `open_input` | `{input_id}` — kasir menekan "Coba di TV": pindah ke input HDMI itu sekarang (`""` = input tersimpan / HDMI pertama). |
| `tv_control` | `{id, action, command, control}` — coba perintah TV, rekam tombol remote, atau cari alat IR; jawab lewat `PUT /device/tv-control/result` dengan `id` yang sama. |
| `station.power` | `{action: on\|off, mode, station_id, station_code, id?, manual?}` — bila `mode` = `hdmi_cec` ("Lewat TV / STB"), aplikasi menjalankan perintah `on`/`off` dari `tv_control`; `id` terisi = kasir menunggu jawaban. |
| `unpaired` | `null` atau `{deleted: true}` — TV dilepas. Bila `deleted`, hapus token lalu daftar ulang. |

`DeviceStateResponse.tv_background`: `{id, dim, image_version}` — `id` `""` = animasi bawaan, id gambar bawaan di aplikasi (`assets/backgrounds/<id>.jpg`; id tak dikenal = animasi bawaan), atau `custom` = unduh `GET /device/tv-background?v=<image_version>`. `dim` = persen lapisan gelap di atas gambar.

`DeviceStateResponse.hdmi_input_id`: input HDMI pilihan kasir yang dibuka TV saat sesi mulai & tombol "Mulai Main" (`""` = HDMI pertama).

`tv_control` — cara memindahkan TV bila aplikasi berjalan di STB / TV box: `{mode: ""\|broadlink\|http\|cec\|manual, host, token, ps_port, stb_port, power_toggle, wake_delay_sec, commands: {ps, billing, on, off: [{code \| method, url, body, delay_ms}]}}`. Dijalankan oleh aplikasi TV karena server internet tidak bisa menjangkau alat di WiFi rental. Ke kasir `token` diganti `token_set`.

`DeviceStateResponse.station.status`: `idle` · `running` · `paused` · `ended` (waktu habis, menunggu bayar) · `maintenance`.
`station.session` (bila ada): `billing_mode` `open` (argo, hitung naik dari `played_seconds`) atau `package`
(hitung mundur dari `remaining_seconds`). Hitung waktu lokal dari selisih `server_time` agar jam TV yang
melenceng tidak berpengaruh: `played = played_seconds + (now - server_time)` saat `status == running`.

## PC warnet

Satu rental bisa punya stasiun PlayStation dan PC warnet sekaligus. Billing (argo/paket, tambah
waktu, jeda, F&B, member, booking, shift, laporan) sama persis; yang berbeda hanya jenisnya:

- `StationResponse.kind`: `console` (PlayStation + Android TV, bawaan) · `pc` (PC warnet).
  `POST/PUT /stations` menerima `kind` (kosong = `console`). `console_type` tetap dipakai sebagai
  kelas tarif/paket, mis. `PC Reguler` / `PC VIP`.
- Aplikasi PC memakai rute `/device/*` yang sama dengan TV, dengan `POST /device/register`
  `{model, app_version, kind: "pc", specs?: {hostname, os, cpu, ram_gb, gpu, mac}}`.
  Tanpa `kind` = `tv` (APK TV lama tetap jalan).
- `PUT /device/specs` (header `X-Device-Token`, khusus PC): spesifikasi terbaru, dikirim setiap tersambung.
- TV hanya bisa dipasangkan ke stasiun `console`, PC hanya ke stasiun `pc` (400). Sesi tidak bisa
  dipindah antarjenis. Jenis stasiun tidak bisa diganti selama masih ada perangkat terpasang (409).
- `DeviceResponse` / `DeviceBrief` membawa `kind`; `DeviceResponse.specs` berisi spesifikasi PC.
- `DeviceStateResponse.device_kind` dan `pc_offline_grace_minutes` (dari `settings`, 0–240, bawaan 10):
  bila koneksi ke server putus, PC tetap menghitung sendiri dari potret terakhir. Sesi **paket** terkunci
  tepat saat jatahnya habis; sesi **argo** tetap terbuka paling lama `pc_offline_grace_minutes` sejak
  koneksi terakhir, lalu terkunci sampai server terjangkau lagi.
- `POST /devices/:id/command` (kasir) `{command: lock|unlock|restart|shutdown|logoff}` → pesan WS
  `command` `{command, from}` ke PC. 400 bila perangkatnya TV, 409 bila PC offline. `unlock` hanya
  untuk perawatan (tanpa sesi = tanpa tagihan).
- `POST /devices/:id/test-input` hanya untuk TV (400 untuk PC).

## Sinkron cloud (hybrid: server lokal + internet)

Rental bisa memasang server di PC kasir (jalan tanpa internet) **dan** tetap memantau dari mana saja
lewat server cloud. Arah data satu jalur: **lokal → cloud**. Server lokal adalah sumber kebenaran; di
cloud rental itu menjadi **mirror** yang hanya bisa dibaca, jadi tidak pernah ada dua versi data.

1. Di **cloud** (mis. `https://billing.sissi.id`), pemilik login lalu `POST /sync/key` 👑 → `{sync_key}`
   (sekali tampil; membuat kunci baru membatalkan kunci lama).
2. Di **server lokal**, pemilik `POST /sync/connect` 👑 `{cloud_url, sync_key}`. Server mengecek kunci
   (`/sync/ping`), lalu mengantrekan salinan penuh. Selanjutnya setiap perubahan dicatat trigger database
   ke `sync_outbox` dan dikirim worker tiap ±3 detik (500 perubahan per kiriman). Bila internet putus,
   antrean menumpuk dengan aman dan dikirim begitu tersambung (jeda coba ulang naik sampai 1 menit).
3. `GET /sync/status` 👑 → `{local: {enabled, cloud_url, pending, pushed_total, last_push_at, last_error,
   last_error_at, online}, cloud: {linked, mirror, created_at, created_by, last_push_at, last_ip, pushed_total}}`.
   `POST /sync/resync` 👑 (lokal) kirim ulang salinan penuh · `POST /sync/disconnect` 👑 (lokal) berhenti &
   kosongkan antrean · `POST /sync/unlink` 👑 (cloud) hapus kunci, rental kembali bisa diubah di cloud.

Yang disalin: pengaturan (tanpa gambar QRIS & gambar background TV), tarif & aturannya, paket, produk, stasiun, member & mutasi
saldo, shift, sesi (+ linimasa, pesanan, jeda), transaksi & itemnya, booking. **Tidak** disalin: akun
pengguna (cloud punya akunnya sendiri; `created_by`, `cashier_id`, `shifts.user_id` dikosongkan, nama kasir
tetap ada), perangkat TV/PC, panggilan, penomoran.

Di rental mirror (`tenant.sync_mode = "mirror"`), semua perubahan data ditolak **409**
`error.code = "MIRROR_READ_ONLY"`, kecuali ganti password dan `/sync/key`, `/sync/unlink`. Scheduler cloud
tidak menghentikan sesi / booking rental mirror (yang menghentikan adalah server lokal).

Antarserver (tanpa login, header `X-Sync-Key`): `POST /sync/ping` → `{tenant_name}`;
`POST /sync/push {changes: [{seq, table, op: upsert|delete|reset, row_id, row}]}` → `{accepted: [seq], skipped,
tenant_name}`. Perubahan yang relasinya belum ada di cloud tidak masuk `accepted` dan dikirim ulang.

## Server sempat mati (mati lampu)

Server menulis detak ke database tiap 20 detik. Saat menyala lagi dan detak terakhir sudah **lebih dari
2 menit** lalu (mati lampu, PC server dimatikan, Windows restart lama), sebelum timer jalan server
**menjeda otomatis** setiap sesi yang sedang berjalan terhitung sejak detak terakhir, lalu mencatatnya
sebagai satu kejadian per rental. Restart singkat (update) tidak menjeda apa pun. Perangkat (TV/PC)
menampilkan sesi dijeda sampai kasir memutuskan:

| Method | Path | Keterangan |
| --- | --- | --- |
| GET | `/outages` | Kejadian yang menunggu keputusan: `[{id, started_at, ended_at, minutes, status: pending, held_count, sessions: [{session_id, station_id, station_name, billing_mode, customer_name, held}]}]`. Kejadian yang semua sesinya sudah dilanjutkan / dihentikan kasir satu per satu tidak ikut. |
| POST | `/outages/:id/resolve` | `{compensate: true}` → **waktu diganti**: jeda dilanjutkan, waktu sejak server mati sampai keputusan tidak dihitung (paket tidak terpotong, argo tidak bertambah). `{compensate: false}` → **tetap dihitung**: jeda otomatis dihapus seolah tidak pernah dijeda; paket yang jatahnya habis selama mati langsung berakhir tepat saat jatahnya habis. 409 bila sudah diputuskan. |

Hanya sesi yang masih dalam jeda otomatis yang diubah. Sesi yang sudah dilanjutkan sendiri (`/resume`)
dihitung "diganti". Kejadian dicatat di linimasa sesi (`type: outage`). Rental mirror di cloud tidak ikut
dijeda. WebSocket monitor: `outage.detected` `{sessions}` dan `outage.resolved` `{id, status}`.

## Monitor kasir (Windows)

Login: `POST /auth/login {username, password}` → `{token, user, must_change_password, tenant}`. `username` boleh username
atau email pemilik, tanpa membedakan huruf besar/kecil. Lima kali salah dari IP + username yang sama → 429 selama 5 menit.
`must_change_password: true` bila password bawaan/lemah **atau** password sementara dari Admin Sissi
(`user.must_change_password`, mis. setelah reset); hilang setelah `POST /auth/change-password`
(password baru harus berbeda dari yang lama). Akun yang dinonaktifkan → 403 saat login, token lamanya 401.
Kirim `Authorization: Bearer <token>` (JWT berisi `user_id`, `tenant_id`, `role`).
Rute bertanda 👑 hanya untuk `role = owner`.

| Method | Path | Keterangan |
| --- | --- | --- |
| GET | `/auth/me` | Profil: field `UserResponse` + `tenant` (`is_platform_admin` = akun Admin Sissi, lihat bawah) |
| POST | `/auth/change-password` | `{old_password, new_password}` |
| GET | `/announcements` | Pengumuman tim Sissi yang sedang tayang: `[{id, title, body, level: info|warning|danger, starts_at, ends_at}]` (aktif, `starts_at ≤ sekarang < ends_at`), terbaru dulu, maks. 20. Akun platform → 403 `PLATFORM_ACCOUNT`. |
| GET | `/dashboard` | `DashboardResponse` |
| GET | `/stations` | `[]StationResponse` (dengan sesi & perangkat) |
| POST 👑 / PUT 👑 / DELETE 👑 | `/stations`, `/stations/:id` | `{code, name, console_type, rate_plan_id, sort_order, is_active, note}` |
| POST | `/stations/:id/start` | `{billing_mode: open|package, package_id?, minutes?, customer_name, note, pay?}` → `StationResponse`. `pay` = bayar di muka (isi sama dengan checkout; hanya paket/durasi, bukan argo/saldo waktu): transaksi dibuat saat mulai dan ikut di `transaction` jawabannya. |
| GET | `/sessions?from&to` | Riwayat sesi |
| GET | `/sessions/:id` | `SessionResponse` + `events` + `orders` |
| POST | `/sessions/:id/extend` | `{package_id?}` atau `{minutes}` (hanya sesi paket), `pay?` = langsung bayar kekurangannya (→ `transaction`) |
| POST | `/sessions/:id/pause` · `/resume` · `/stop` · `/cancel` | → `StationResponse` |
| POST | `/sessions/:id/move` | `{station_id}` |
| POST | `/sessions/:id/orders` | `{product_id, qty}` → `SessionResponse` |
| DELETE | `/sessions/:id/orders/:orderId` | → `SessionResponse` |
| POST | `/sessions/:id/checkout` | `{discount, payment_method: cash|qris|transfer|debit|balance, paid, note, member_id?}` → `TransactionResponse` (`balance` memotong saldo member). Sesi bayar di muka hanya ditagih `amount_due`; bila sudah lunas, sesi ditutup dan jawabannya transaksi terakhirnya. |
| POST | `/sessions/:id/pay` | Isi sama dengan checkout. Lunasi `amount_due` (sisa sewa + pesanan yang belum dibayar) **tanpa** menghentikan sesi paket; sesi jadi bayar di muka. → `StationResponse` + `transaction`. 409 bila tidak ada kekurangan. |
| GET | `/transactions?from&to&search&method&status&page&limit` | + `pagination`, `summary` |
| GET | `/transactions/:id` | dengan `items` |
| POST | `/transactions/sale` | Jual F&B tanpa sesi: `{items:[{product_id, qty}], customer_name, discount, payment_method, paid}` |
| POST 👑 | `/transactions/:id/void` | Batalkan transaksi (stok dikembalikan) |
| GET 👑 | `/reports?from=YYYY-MM-DD&to=YYYY-MM-DD` | `ReportResponse` |
| GET 👑 | `/reports/monthly?year=YYYY` | `MonthlyRecapResponse`: 12 bulan (`revenue, rental, fnb, discount, transactions, sessions, play_seconds, voided, topups, balance_used, cash_in, avg_ticket`) + `total` |
| GET / POST 👑 / PUT 👑 / DELETE 👑 | `/products`, `/packages`, `/rate-plans` | Data master. Paket boleh punya hari & jam berlaku: `available_days` (1 = Senin … 7 = Minggu; `[]` = selalu, tidak dikirim = tidak diubah), `available_start`, `available_end` (menit sejak 00:00; `0` & `0` = sepanjang hari; selesai < mulai = melewati tengah malam). Yang dibatasi adalah jam **mulai**: mulai sesi, tambah waktu, permintaan dari TV/QR, dan jam mulai booking di luar itu ditolak (400). TV, PC, dan QR meja hanya menerima paket yang sedang berlaku. Paket berjam tidak bisa dibeli sebagai saldo waktu member. |
| GET / PUT 👑 | `/settings` | Pengaturan rental |
| GET · PUT 👑 · DELETE 👑 | `/settings/qris` | Gambar QRIS statis `{image}` (data URL PNG/JPEG/WebP, ≤ 1 MB). `GET` → `{image, updated_at}`; `/settings` hanya membawa `has_qris`. |
| GET · PUT 👑 | `/settings/tv-background` | Background layar TV. `PUT {background, dim, image?}`: `background` `""` (animasi bawaan) · id gambar bawaan (`presets`) · `custom` (gambar upload); `dim` 0–80 = persen lapisan gelap; `image` data URL JPG/PNG/WebP ≤ 1 MB (kosong = gambar tersimpan tetap). → `{background, dim, image, image_updated_at, presets}`. Gambar upload tidak ikut sync cloud. |
| DELETE 👑 | `/settings/tv-background/image` | Hapus gambar upload; bila sedang dipakai, TV kembali ke animasi bawaan. |
| GET | `/devices` | TV milik rental ini saja (TV yang menunggu pairing tidak ditampilkan; terpasang = `station_id` terisi) |
| POST | `/devices/pair` | `{pair_code, station_id, name}` — klaim TV yang menunggu pairing ke rental ini & stasiunnya. 404 bila kode tidak ada / sudah dipakai. TV lama di stasiun itu dilepas. |
| PUT | `/devices/:id` | `{name, station_id, hdmi_input_id?, tv_control?}` — `hdmi_input_id` harus salah satu `hdmi_inputs` TV itu, `""` = otomatis. |
| POST | `/devices/:id/tv-control` | `{action: run\|learn\|discover, command?: ps\|billing\|on\|off, control?}` — dijalankan aplikasi di TV/STB, menunggu hasilnya (maks. 18 detik). `control` = isian yang belum disimpan. Balasan `{ok, message, code?, devices?}`; gagal = 409 dengan pesan dari TV. |
| POST | `/devices/:id/test-input` | `{input_id?}` — TV langsung pindah ke input itu (409 bila TV offline). |
| POST | `/devices/:id/unpair` · `/identify` | |
| POST | `/devices/:id/message` | `{text}` |
| DELETE 👑 | `/devices/:id` | |
| GET | `/calls?status=open` | Panggilan dari TV |
| POST | `/calls/:id/done` | Tandai selesai |
| POST | `/calls/:id/approve` | Jalankan isi panggilan (tambah pesanan / tambah waktu) ke sesi aktif stasiunnya |
| GET | `/shifts/current` | Shift terbuka (`data: null` bila belum ada) dengan total per metode & kas seharusnya |
| POST | `/shifts/open` | `{opening_cash, note}` |
| POST | `/shifts/close` | `{closing_cash, note}` → selisih kas |
| GET | `/shifts?from&to` | Riwayat shift |
| GET | `/members?search=` | Member + saldo + jumlah kunjungan & total belanja |
| GET | `/members/:id` | Detail + 100 mutasi saldo terakhir |
| POST / PUT | `/members`, `/members/:id` | `{code?, name, phone, note, is_active}` (kode otomatis `M0001` bila kosong) |
| POST | `/members/:id/topup` | `{amount, bonus, payment_method, note}` — saldo bertambah `amount + bonus`; isi ulang tunai masuk kas shift |
| POST | `/members/:id/time` | Beli saldo waktu main: `{package_id}` atau `{minutes, price}` + `{payment_method (cash/qris/transfer/debit/balance), paid, discount}` → `TransactionResponse` (masuk laporan & shift; dibatalkan = saldo waktu yang tersisa ditarik) |
| POST 👑 | `/members/:id/time/adjust` | `{minutes (±), note}` — koreksi saldo waktu |
| POST 👑 | `/members/:id/adjust` | `{amount (+/-), note}` koreksi saldo |
| DELETE 👑 | `/members/:id` | Hanya bila saldo 0 |
| GET | `/bookings?from&to` | Booking pada rentang tanggal |
| POST / PUT | `/bookings`, `/bookings/:id` | `{station_id, member_id?, customer_name, phone, start_at, duration_minutes, package_id?, note}` — ditolak bila bertumpuk |
| POST | `/bookings/:id/cancel` · `/no-show` | |
| POST | `/bookings/:id/checkin` | Mulai sesi dari booking (body opsional = `StartSessionRequest`) |
| POST 👑 | `/rate-plans/:id/rules` | Aturan tarif per jam `{name, days:[1..7], start_minute, end_minute, price_per_hour, is_active}` |
| PUT 👑 / DELETE 👑 | `/rate-rules/:id` | |
| GET / POST 👑 / PUT 👑 / DELETE 👑 | `/users`, `/users/:id` | `{name, username, password, role, is_active}` — akun selalu milik rental pemilik; username yang sudah dipakai di rental mana pun → 409 "Username sudah dipakai, coba yang lain" |
| WS | `/ws?token=<jwt>` | Lihat di bawah |

Pesan WebSocket ke monitor (hanya kejadian milik rental akun yang tersambung):

| type | data |
| --- | --- |
| `hello` | `{stations: []StationResponse}` saat tersambung |
| `station.updated` | `StationResponse` |
| `stations.snapshot` | `[]StationResponse` |
| `session.warning` | `{station_id, station_name, session_id, minutes_left, remaining_seconds}` |
| `session.timeup` | `{station_id, station_name, session_id}` |
| `transaction.created` | `TransactionResponse` |
| `call.created` / `call.updated` | `DeviceCallResponse` |
| `device.updated` | `DeviceResponse` |
| `booking.updated` | `BookingResponse` |
| `member.updated` | `MemberResponse` (setelah isi ulang) |
| `shift.updated` | shift dibuka/ditutup — muat ulang `/shifts/current` |
| `outage.detected` / `outage.resolved` | server sempat mati — muat ulang `/outages` |

## Admin Sissi (lintas rental)

Untuk tim Sissi mengelola rental yang mendaftar sendiri. Akun Admin Sissi **bukan pemilik rental**:
ia berada di tenant platform internal `00000000-0000-0000-0000-0000000000ad` ("Sissi (Admin)",
`kind = 'platform'`, migrasi `000007`). **Setiap akun aktif di tenant platform adalah Admin Sissi.**
Env `PLATFORM_ADMINS` tidak lagi diperlukan; bila masih diisi, username yang tercantum hanya diterima
di tenant platform — env itu tidak pernah memperluas akses (akun di rental mana pun, termasuk `admin` di
rental bawaan, tidak pernah menjadi admin walau tercantum) dan tidak membatasi admin lain.
`PLATFORM_TENANT_ID` tidak dibaca. Login dan `GET /auth/me` membawa `user.is_platform_admin: true` dan
`tenant.is_platform: true` untuk akun itu. Login memakai halaman yang sama dengan rental (`POST /auth/login`).

Akun pertama dibuat dengan subperintah binary server (membaca `.env` di folder kerja, menjalankan
migrasi, tidak menyalakan server); admin berikutnya ditambah dari halaman **Tim admin** (web `/admin/tim`, API `/admin/team`):

```sh
./sissi-billing create-platform-admin [--username sissi-admin] [--name "Admin Sissi"] [--reset-password]
```

Password acak 20 karakter ditulis ke `platform-admin-credentials.txt` (mode 600, ditimpa) di folder
kerja — tidak pernah dicetak. `--reset-password` membuat password baru untuk akun yang sudah ada di
tenant platform (sekaligus mengaktifkannya lagi). Username yang dipakai rental mana pun ditolak.

Tenant platform tidak tampil di daftar, ringkasan, maupun detail di bawah, tidak bisa diubah,
dinonaktifkan, atau diberi langganan (404), dan database menolak tenant platform lain. Akun di tenant
platform hanya boleh memanggil `GET /auth/me`, `POST /auth/change-password`, dan `/admin/*`; rute rental
lain (stasiun, pengguna, pengaturan, `/ws`, `/announcements`, …) → **403** `error.code = "PLATFORM_ACCOUNT"`.

Semua rute di bawah memakai JWT biasa + middleware `RequirePlatformAdmin` (akun dicek ulang ke
database setiap request). Bukan admin → **403** `error.code = "FORBIDDEN"` "Halaman ini khusus Admin Sissi".
Hanya rute-rute ini yang membaca/mengubah data lintas rental (`repository.PlatformAdminRepository`);
pengaturan & pengumuman platform ada di `repository.PlatformRepository`.

**Log aktivitas:** setiap perubahan di bawah dicatat ke `admin_audit_log` dalam transaksi yang sama
(siapa, aksi, rental, target, detail). Password tidak pernah ikut tercatat.

### Rental & beranda

| Method | Path | Keterangan |
| --- | --- | --- |
| GET | `/admin/dashboard` | Beranda admin (lihat bawah) |
| GET | `/admin/tenants?search=&status=` | `{items: []AdminTenantResponse, summary}` terbaru dulu (hanya rental). `search` mencocokkan nama rental, nama/email pemilik, HP. `status`: `trial` (masih berjalan) · `trial_expired` · `active` (akses aktif) · `subscription_expired` · `suspended` · `expiring` (trial/langganan berakhir ≤ 7 hari lagi, paling cepat habis dulu); kosong = semua. `summary` selalu untuk semua rental. |
| GET | `/admin/tenants/:id` | `AdminTenantResponse` + `today: {transactions, revenue}` (lunas sejak 00:00 WIB) + `users: []UserResponse` + `stations` + `devices` (hanya baca, lihat bawah) |
| PATCH | `/admin/tenants/:id` | `{status?, trial_ends_at?, extend_trial_days?, name?}` → `AdminTenantResponse` |

`AdminTenantResponse`:

```json
{
  "id": "uuid", "name": "Rental Budi", "status": "trial", "trial_ends_at": "2026-11-11T21:00:41+07:00",
  "days_left": 14, "trial_expired": false, "paid_until": null, "plan": "", "access": "trial",
  "ends_at": "2026-11-11T21:00:41+07:00", "is_own": false,
  "created_at": "…", "updated_at": "…",
  "owner": { "name": "Budi", "username": "budi@example.com", "phone": "081234567890" },
  "counts": { "stations": 4, "devices": 3, "users": 2 },
  "activity": { "last_session_at": "…", "last_login_at": "…", "sessions_30d": 120, "revenue_30d": 2450000 }
}
```

`ends_at` = akhir akses saat ini (`trial_ends_at` untuk rental trial, `paid_until` untuk rental aktif
berbayar, selain itu `null`). `summary`: `{total, trial, trial_expired, active, subscribed,
subscription_expired, suspended}` — `trial` tidak termasuk yang sudah habis; `active` = akses aktif
(termasuk rental aktif tanpa batas langganan); `subscribed` = aktif dengan langganan yang masih berjalan.
`counts.devices` = TV yang sudah dipasangkan; `activity.*_30d` = 30 hari terakhir (sesi selain batal,
transaksi lunas). `is_own` selalu `false` sejak admin berada di tenant platform (kompatibilitas).

Detail: `stations: [{id, code, name, console_type, status: idle|running|paused|ended|maintenance, is_active}]`,
`devices: [{id, name, model, app_version, online, last_seen_at, station_name}]`, `users[].must_change_password`.

PATCH (semua opsional, minimal satu):

- `status`: `trial` · `active` · `suspended`. Jadi `active` tidak mengubah `trial_ends_at` maupun
  `paid_until`. `trial` wajib punya tanggal akhir (sudah ada atau dikirim).
- `trial_ends_at` (RFC3339) **atau** `extend_trial_days` (1–365), tidak boleh keduanya. Perpanjangan
  dihitung dari `trial_ends_at` bila masih berjalan, dari sekarang bila sudah habis.
- `name`: 1–100 karakter.
- `suspended` berlaku seketika: login rental itu → 403 `TENANT_SUSPENDED`, token yang sudah ada → 403
  `TENANT_SUSPENDED` pada request berikutnya (status dibaca dari database setiap request, juga untuk TV),
  dan WebSocket monitor kasir & TV-nya diputus (sambung ulang ditolak).
- Rental bawaan adalah rental biasa (boleh dinonaktifkan). Tenant platform → **404**.
- Error lain: 400 (nilai tidak valid / tidak ada perubahan), 404 "Rental tidak ditemukan".
- Log: `tenant.rename`, `tenant.status`, `tenant.trial` (masing-masing hanya bila nilainya berubah).

`GET /admin/dashboard`:

```json
{ "summary": { … sama dengan /admin/tenants … }, "devices_online": 12,
  "today": { "transactions": 40, "revenue": 1250000 }, "last_30d": { "transactions": 900, "revenue": 31000000 },
  "subscription_month": { "payments": 3, "amount": 450000 },
  "signups": [ { "date": "2026-09-30", "count": 0 }, …30 hari…, { "date": "2026-10-29", "count": 2 } ],
  "expiring": [ AdminTenantResponse… ], "recent": [ AdminTenantResponse… ] }
```

`today`/`last_30d` = transaksi lunas semua rental (sejak 00:00 WIB / 30 hari terakhir);
`subscription_month` = pembayaran langganan dengan `paid_at` di bulan ini (WIB); `devices_online` = TV
rental yang sedang tersambung; `signups` = rental baru per hari (WIB), 30 hari sampai hari ini;
`expiring` = maks. 10 rental yang trial/langganannya berakhir ≤ 7 hari lagi; `recent` = 8 rental terbaru.

### Langganan

| Method | Path | Keterangan |
| --- | --- | --- |
| GET | `/admin/tenants/:id/payments` | `[]SubscriptionPayment` terbaru dulu |
| POST | `/admin/tenants/:id/payments` | `{amount, months, plan?, method, paid_at?, note?}` → **201** `{payment, tenant: AdminTenantResponse}` |
| DELETE | `/admin/tenants/:id/payments/:paymentId` | Hapus pembayaran salah catat → `{tenant: AdminTenantResponse}` |

`SubscriptionPayment`: `{id, tenant_id, amount, months, plan, method: cash|transfer|qris, paid_at, note,
period_start, period_end, recorded_by, created_at}`.

- Catat: `amount` 0–10.000.000.000, `months` 1–36, `method` `cash`·`transfer`·`qris`, `plan` ≤ 50 karakter
  (kosong → "Bulanan" / "Tahunan" / "N bulan"), `paid_at` RFC3339 (kosong = sekarang, tidak boleh lebih
  dari 24 jam ke depan), `note` ≤ 500. Masa yang dibayar mulai dari `max(sekarang, paid_until)` selama
  `months` bulan kalender (31 Jan + 1 bulan = 28/29 Feb); `paid_until` = akhirnya, `plan` disimpan, dan
  `status` menjadi `active` (rental nonaktif ikut aktif lagi).
- Hapus: masa langganan dihitung ulang dari pembayaran yang tersisa (urut dicatat, masing-masing mulai
  dari `max(waktu dicatat, akhir pembayaran sebelumnya)`). Bila tidak ada pembayaran tersisa,
  `paid_until = null`, `plan = ""`, dan rental yang `active` kembali ke status sebelum pembayaran
  pertamanya (mis. `trial`); rental yang sedang `suspended` tetap `suspended`.
- Log: `payment.create`, `payment.delete`.

### Bantuan pemilik

| Method | Path | Keterangan |
| --- | --- | --- |
| POST | `/admin/tenants/:id/users/:userId/reset-password` | → `{user: UserResponse, password}`. Password sementara 10 karakter, **hanya dikirim sekali di respons ini** (`Cache-Control: no-store`); login berikutnya `must_change_password: true` sampai pengguna mengganti password. |
| PATCH | `/admin/tenants/:id/users/:userId` | `{is_active: bool}` → `UserResponse`. Nonaktif = login 403, token lama 401. |
| GET | `/admin/tenants/:id/notes` | Catatan internal tim Sissi `[{id, tenant_id, body, author, created_at}]` terbaru dulu |
| POST | `/admin/tenants/:id/notes` | `{body}` (1–2000 karakter) → **201** catatan |
| DELETE | `/admin/tenants/:id/notes/:noteId` | Hapus catatan |

Akun / catatan yang bukan milik rental `:id` (atau milik tenant platform) → 404. Log:
`user.reset_password`, `user.activate`, `user.deactivate`, `note.create`, `note.delete`.

### Pengumuman & pengaturan platform

| Method | Path | Keterangan |
| --- | --- | --- |
| GET | `/admin/announcements` | Semua pengumuman `[{id, title, body, level, starts_at, ends_at, is_active, state, created_by, created_at, updated_at}]` |
| POST | `/admin/announcements` | `{title (1–120), body (≤ 1000), level: info|warning|danger, starts_at? (kosong = sekarang), ends_at? (null = tanpa akhir, harus > starts_at), is_active? (bawaan true)}` → **201** |
| PUT | `/admin/announcements/:id` | Body sama → pengumuman |
| DELETE | `/admin/announcements/:id` | |
| GET | `/admin/settings` | `{trial_days, contact_whatsapp, contact_email, pricing_note, show_pricing, enforce_expiry, enforce_env_override, updated_at, updated_by}` |
| PUT | `/admin/settings` | Kolom yang dikirim saja yang diubah: `trial_days` 1–365, `contact_whatsapp` (kosong atau 08…/62…/+62…), `contact_email` (kosong atau email valid), `pricing_note` ≤ 1000, `show_pricing`, `enforce_expiry` |

`state` pengumuman: `inactive` (dimatikan) · `scheduled` (belum mulai) · `ended` · `active`. Rental
melihatnya lewat `GET /announcements`. `trial_days` dipakai pendaftaran (sebelum diatur = env
`TRIAL_DAYS` / 14); `enforce_expiry` menyalakan pemblokiran trial/langganan habis (lihat
**Multi-tenant**); `enforce_env_override: true` = server dijalankan dengan `TRIAL_ENFORCE=true` sehingga
pemblokiran menyala apa pun nilai `enforce_expiry`. Perubahan langsung berlaku (cache server dibuang).
Log: `announcement.create|update|delete`, `settings.update` (detail = kolom yang berubah).

### Tim admin & log aktivitas

| Method | Path | Keterangan |
| --- | --- | --- |
| GET | `/admin/team` | Akun tenant platform `[{id, name, username, is_active, last_login_at, created_at, must_change_password, is_self}]` |
| POST | `/admin/team` | `{name, username (3–50: huruf, angka, . _ @ -)}` → **201** `{user, password}` — password sementara 12 karakter, sekali tampil, wajib diganti saat login pertama. Username yang sudah dipakai → 409. |
| PATCH | `/admin/team/:id` | `{is_active}` → anggota |
| POST | `/admin/team/:id/reset-password` | → `{user, password}` (sementara, wajib ganti) |
| DELETE | `/admin/team/:id` | |
| GET | `/admin/audit?tenant_id=&action=&from=YYYY-MM-DD&to=YYYY-MM-DD&page=1&limit=20` | Log aktivitas terbaru dulu + `pagination {page, limit, total, total_pages}`; `limit` ≤ 100; tanggal WIB, `to` ikut dihitung |

Tim: tidak bisa menonaktifkan, mereset, atau menghapus akun sendiri (400; ganti password sendiri lewat
`/auth/change-password`), dan tidak bisa menonaktifkan/menghapus admin aktif terakhir (400 "Minimal
harus ada satu Admin Sissi aktif"). Log: `admin.create`, `admin.activate`, `admin.deactivate`,
`admin.reset_password`, `admin.delete`.

Entri log: `{id, actor_id, actor_name, action, tenant_id, tenant_name, target, detail, created_at}`.
`action` salah satu dari aksi yang disebut di atas (selain itu → 400).

## Tarif berdasarkan jam

`StationResponse.price_per_hour` adalah harga **yang berlaku saat ini** (setelah aturan
happy hour / tarif malam), `base_price_per_hour` harga dasar, `active_rate_name` nama
aturannya. Argo dihitung menit demi menit: setiap menit main ditagih dengan harga yang
berlaku saat menit itu dimulai, jeda tidak ditagih. Durasi bebas & tambah waktu per menit
dihitung dengan cara yang sama untuk rentang waktu yang akan dimainkan.
`SessionResponse.current_price_per_hour` dipakai klien untuk memperkirakan argo di antara
dua potret server.

`StationResponse.next_booking` (bila ada, ≤ 24 jam ke depan): `{id, customer_name, start_at, end_at, duration_minutes}`.

**Bayar di muka.** `SessionResponse.prepaid` = sesi dibayar di muka; `rental_paid` = sewa yang
sudah dibayar; `paid_amount` = bagian `total_amount` yang sudah dibayar; `amount_due` = sisanya
(tambah waktu / pesanan yang belum dibayar). `orders[].paid` menandai pesanan yang sudah masuk
transaksi (tidak bisa dihapus). Sesi `prepaid` yang berhenti (waktu habis atau distop) dengan
`amount_due = 0` langsung berstatus `paid` dan stasiun kosong lagi, tanpa checkout; bila masih
ada kekurangan, sesi menunggu checkout seperti biasa. Membatalkan sesi bayar di muka ikut
membatalkan transaksinya (saldo member dikembalikan, uang tunai dikembalikan kasir); transaksi
sesi yang masih berjalan tidak bisa di-void sendiri (409). Stop lebih awal tidak mengembalikan uang.
`settings.prepay_packages` (`PUT /settings`, `null`/tidak dikirim = tidak diubah): kasir langsung meminta
pembayaran saat memulai paket (tombol paket cepat & dialog mulai). Server tetap menerima keduanya.

## Akses kasir, jenis usaha, saldo waktu member

- **Jenis usaha**: `settings.enable_console` / `enable_pc` (minimal satu `true`). Jenis yang mati
  tidak bisa memulai sesi baru (409) dan disembunyikan di kasir web.
- **Akses kasir**: `users.station_scope` = `all` · `console` · `pc` (`UserRequest.station_scope`,
  ikut di `UserResponse`). Pemilik selalu `all`. Dibaca dari database di setiap request, jadi
  perubahan langsung berlaku. Semua aksi sesi (mulai, tambah, jeda, stop, pindah, batal, pesanan,
  bayar, setujui panggilan TV) pada stasiun di luar akses → 403.
- **Saldo waktu member**: `members.time_minutes`, mutasinya di `MemberDetailResponse.time_ledger`
  (`buy · use · return · adjust · void`). Mulai sesi dengan
  `{billing_mode: "package", member_id, use_member_time: true, minutes?}` (`minutes` kosong = semua
  saldo); tambah waktu dengan `{use_member_time: true, minutes?}`. Sesi mencatat `member_minutes`;
  menit itu tidak ditagih lagi. Saat sesi dihentikan / dibayar sebelum habis, sisa menit penuh
  kembali ke member (`member_minutes_returned`); sesi dibatalkan = semua kembali.
