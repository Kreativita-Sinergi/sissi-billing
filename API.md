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
- Masa uji coba (`trial_ends_at`, `days_left`) hanya ditampilkan; **belum** memblokir. Bila server
  dijalankan dengan `TRIAL_ENFORCE=true`, trial yang habis → **402** `error.code = "TRIAL_EXPIRED"`
  untuk semua rute kecuali `GET /auth/me` (login tetap boleh).
- Username unik di seluruh server (dipakai untuk login). Data yang ada sebelum multi-tenant milik
  rental bawaan `00000000-0000-0000-0000-000000000001`.

Objek `tenant`:

```json
{ "id": "uuid", "name": "Rental Budi", "status": "trial", "trial_ends_at": "2026-11-11T21:00:41+07:00", "days_left": 14, "is_platform": false }
```

`days_left` = sisa hari dibulatkan ke atas (0 bila sudah lewat); `null` bila bukan `trial`.
`is_platform: true` hanya untuk tenant internal tim Sissi (lihat **Admin Sissi**); untuknya
`trial_ends_at` & `days_left` selalu `null`.

### Pendaftaran rental

`POST /auth/register` (tanpa login):

```json
{ "business_name": "Rental Budi", "name": "Budi", "email": "budi@example.com", "phone": "081234567890", "password": "minimal8" }
```

→ **201** dengan `data` sama persis dengan login: `{token, user, must_change_password, tenant}`.
Membuat tenant (`trial`, `trial_ends_at` = sekarang + `TRIAL_DAYS` hari, default 14), pengaturan
(nama rental & HP), akun pemilik dengan `username` = email (huruf kecil), serta tarif awal
"Reguler PS4" Rp8.000/jam & "Reguler PS5" Rp12.000/jam (minimal 30 menit, blok 5 menit) dan paket
1/2/3 Jam per konsol. Belum ada stasiun maupun menu. Semua dalam satu transaksi database.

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
| `unpaired` | `null` atau `{deleted: true}` — TV dilepas. Bila `deleted`, hapus token lalu daftar ulang. |

`DeviceStateResponse.hdmi_input_id`: input HDMI pilihan kasir untuk tombol "Mulai Main" (`""` = HDMI pertama).

`DeviceStateResponse.station.status`: `idle` · `running` · `paused` · `ended` (waktu habis, menunggu bayar) · `maintenance`.
`station.session` (bila ada): `billing_mode` `open` (argo, hitung naik dari `played_seconds`) atau `package`
(hitung mundur dari `remaining_seconds`). Hitung waktu lokal dari selisih `server_time` agar jam TV yang
melenceng tidak berpengaruh: `played = played_seconds + (now - server_time)` saat `status == running`.

## Monitor kasir (Windows)

Login: `POST /auth/login {username, password}` → `{token, user, must_change_password, tenant}`. `username` boleh username
atau email pemilik, tanpa membedakan huruf besar/kecil. Lima kali salah dari IP + username yang sama → 429 selama 5 menit.
Kirim `Authorization: Bearer <token>` (JWT berisi `user_id`, `tenant_id`, `role`).
Rute bertanda 👑 hanya untuk `role = owner`.

| Method | Path | Keterangan |
| --- | --- | --- |
| GET | `/auth/me` | Profil: field `UserResponse` + `tenant` (`is_platform_admin` = akun Admin Sissi, lihat bawah) |
| POST | `/auth/change-password` | `{old_password, new_password}` |
| GET | `/dashboard` | `DashboardResponse` |
| GET | `/stations` | `[]StationResponse` (dengan sesi & perangkat) |
| POST 👑 / PUT 👑 / DELETE 👑 | `/stations`, `/stations/:id` | `{code, name, console_type, rate_plan_id, sort_order, is_active, note}` |
| POST | `/stations/:id/start` | `{billing_mode: open|package, package_id?, minutes?, customer_name, note}` → `StationResponse` |
| GET | `/sessions?from&to` | Riwayat sesi |
| GET | `/sessions/:id` | `SessionResponse` + `events` + `orders` |
| POST | `/sessions/:id/extend` | `{package_id?}` atau `{minutes}` (hanya sesi paket) |
| POST | `/sessions/:id/pause` · `/resume` · `/stop` · `/cancel` | → `StationResponse` |
| POST | `/sessions/:id/move` | `{station_id}` |
| POST | `/sessions/:id/orders` | `{product_id, qty}` → `SessionResponse` |
| DELETE | `/sessions/:id/orders/:orderId` | → `SessionResponse` |
| POST | `/sessions/:id/checkout` | `{discount, payment_method: cash|qris|transfer|debit|balance, paid, note, member_id?}` → `TransactionResponse` (`balance` memotong saldo member) |
| GET | `/transactions?from&to&search&method&status&page&limit` | + `pagination`, `summary` |
| GET | `/transactions/:id` | dengan `items` |
| POST | `/transactions/sale` | Jual F&B tanpa sesi: `{items:[{product_id, qty}], customer_name, discount, payment_method, paid}` |
| POST 👑 | `/transactions/:id/void` | Batalkan transaksi (stok dikembalikan) |
| GET 👑 | `/reports?from=YYYY-MM-DD&to=YYYY-MM-DD` | `ReportResponse` |
| GET / POST 👑 / PUT 👑 / DELETE 👑 | `/products`, `/packages`, `/rate-plans` | Data master |
| GET / PUT 👑 | `/settings` | Pengaturan rental |
| GET · PUT 👑 · DELETE 👑 | `/settings/qris` | Gambar QRIS statis `{image}` (data URL PNG/JPEG/WebP, ≤ 1 MB). `GET` → `{image, updated_at}`; `/settings` hanya membawa `has_qris`. |
| GET | `/devices` | TV milik rental ini saja (TV yang menunggu pairing tidak ditampilkan; terpasang = `station_id` terisi) |
| POST | `/devices/pair` | `{pair_code, station_id, name}` — klaim TV yang menunggu pairing ke rental ini & stasiunnya. 404 bila kode tidak ada / sudah dipakai. TV lama di stasiun itu dilepas. |
| PUT | `/devices/:id` | `{name, station_id, hdmi_input_id?}` — `hdmi_input_id` harus salah satu `hdmi_inputs` TV itu, `""` = otomatis. |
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

## Admin Sissi (lintas rental)

Untuk tim Sissi mengelola rental yang mendaftar sendiri. Akun Admin Sissi **bukan pemilik rental**:
ia berada di tenant platform internal `00000000-0000-0000-0000-0000000000ad` ("Sissi (Admin)",
`kind = 'platform'`, migrasi `000007`) DAN `username`-nya tercantum di env **`PLATFORM_ADMINS`**
(pisahkan koma, huruf besar/kecil bebas, mis. `PLATFORM_ADMINS=sissi-admin`). Kosong = tidak ada
admin. Akun di rental mana pun — termasuk `admin` di rental bawaan — tidak pernah menjadi admin
walau tercantum di `PLATFORM_ADMINS`. `PLATFORM_TENANT_ID` tidak lagi dibaca.
Login dan `GET /auth/me` membawa `user.is_platform_admin: true` dan `tenant.is_platform: true` untuk
akun itu. Login memakai halaman yang sama dengan rental (`POST /auth/login`).

Akun dibuat dengan subperintah binary server (membaca `.env` di folder kerja, menjalankan migrasi,
tidak menyalakan server):

```sh
./sissi-billing create-platform-admin [--username sissi-admin] [--name "Admin Sissi"] [--reset-password]
```

Password acak 20 karakter ditulis ke `platform-admin-credentials.txt` (mode 600, ditimpa) di folder
kerja — tidak pernah dicetak. `--reset-password` membuat password baru untuk akun yang sudah ada di
tenant platform (sekaligus mengaktifkannya lagi). Username yang dipakai rental mana pun ditolak.

Tenant platform tidak tampil di daftar, ringkasan, maupun detail di bawah, tidak bisa diubah atau
dinonaktifkan (404), dan database menolak tenant platform lain. Akun di tenant platform hanya boleh
memanggil `GET /auth/me`, `POST /auth/change-password`, dan `/admin/*`; rute rental lain (stasiun,
pengguna, pengaturan, `/ws`, …) → **403** `error.code = "PLATFORM_ACCOUNT"`.

Semua rute di bawah memakai JWT biasa + middleware `RequirePlatformAdmin` (akun dicek ulang ke
database setiap request). Bukan admin → **403** `error.code = "FORBIDDEN"` "Halaman ini khusus Admin Sissi".
Hanya rute-rute ini yang membaca data lintas rental (`repository.PlatformAdminRepository`).

| Method | Path | Keterangan |
| --- | --- | --- |
| GET | `/admin/tenants?search=&status=` | `{items: []AdminTenantResponse, summary}` terbaru dulu (hanya rental, tanpa tenant platform). `search` mencocokkan nama rental, nama/email pemilik, HP. `status`: `trial` (masih berjalan) · `trial_expired` · `active` · `suspended` (kosong = semua). `summary` selalu untuk semua rental. |
| GET | `/admin/tenants/:id` | `AdminTenantResponse` + `today: {transactions, revenue}` (lunas sejak 00:00 WIB) + `users: []UserResponse` |
| PATCH | `/admin/tenants/:id` | `{status?, trial_ends_at?, extend_trial_days?, name?}` → `AdminTenantResponse` |

`AdminTenantResponse`:

```json
{
  "id": "uuid", "name": "Rental Budi", "status": "trial", "trial_ends_at": "2026-11-11T21:00:41+07:00",
  "days_left": 14, "trial_expired": false, "is_own": false,
  "created_at": "…", "updated_at": "…",
  "owner": { "name": "Budi", "username": "budi@example.com", "phone": "081234567890" },
  "counts": { "stations": 4, "devices": 3, "users": 2 },
  "activity": { "last_session_at": "…", "last_login_at": "…", "sessions_30d": 120, "revenue_30d": 2450000 }
}
```

`summary`: `{total, trial, trial_expired, active, suspended}` (`trial` tidak termasuk yang sudah habis).
`counts.devices` = TV yang sudah dipasangkan; `activity.*_30d` = 30 hari terakhir (sesi selain batal,
transaksi lunas). `is_own` = rental akun admin yang login (selalu `false` sejak admin berada di tenant
platform; dipertahankan untuk kompatibilitas).

PATCH (semua opsional, minimal satu):

- `status`: `trial` · `active` · `suspended`. Jadi `active` tidak mengubah `trial_ends_at`.
  `trial` wajib punya tanggal akhir (sudah ada atau dikirim).
- `trial_ends_at` (RFC3339) **atau** `extend_trial_days` (1–365), tidak boleh keduanya. Perpanjangan
  dihitung dari `trial_ends_at` bila masih berjalan, dari sekarang bila sudah habis.
- `name`: 1–100 karakter.
- `suspended` berlaku seketika: login rental itu → 403 `TENANT_SUSPENDED`, token yang sudah ada → 403
  `TENANT_SUSPENDED` pada request berikutnya (status dibaca dari database setiap request, juga untuk TV),
  dan WebSocket monitor kasir & TV-nya diputus (sambung ulang ditolak).
- Rental bawaan adalah rental biasa (boleh dinonaktifkan). Tenant platform → **404**.
- Error lain: 400 (nilai tidak valid / tidak ada perubahan), 404 "Rental tidak ditemukan".

## Tarif berdasarkan jam

`StationResponse.price_per_hour` adalah harga **yang berlaku saat ini** (setelah aturan
happy hour / tarif malam), `base_price_per_hour` harga dasar, `active_rate_name` nama
aturannya. Argo dihitung menit demi menit: setiap menit main ditagih dengan harga yang
berlaku saat menit itu dimulai, jeda tidak ditagih. Durasi bebas & tambah waktu per menit
dihitung dengan cara yang sama untuk rentang waktu yang akan dimainkan.
`SessionResponse.current_price_per_hour` dipakai klien untuk memperkirakan argo di antara
dua potret server.

`StationResponse.next_booking` (bila ada, ≤ 24 jam ke depan): `{id, customer_name, start_at, end_at, duration_minutes}`.
