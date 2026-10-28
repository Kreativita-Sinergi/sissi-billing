# Sissi Billing API

Base URL: `http://<ip-server>:8080/api/v1`. Semua respons JSON berbentuk:

```json
{ "status": true, "message": "!OK", "data": { ... } }
```

Error: `status: false`, `message` berisi kalimat yang siap ditampilkan ke pengguna, detail di `error.code` / `error.details`.
Bentuk persis setiap objek ada di [`data/response/response.go`](data/response/response.go) (nama field JSON = tag `json`).
Uang selalu rupiah utuh (integer). Waktu ISO-8601 dengan zona.

## Aplikasi TV (Android TV)

| Method | Path | Keterangan |
| --- | --- | --- |
| POST | `/device/register` | Body `{model, app_version}` → `{device_id, token, pair_code}`. Simpan `token` permanen di TV. |
| GET | `/device/state` | Header `X-Device-Token`. → `DeviceStateResponse`. Bila 401: token hilang/dihapus → daftar ulang. |
| POST | `/device/call` | Header `X-Device-Token`. Body `{kind: help|order|extend|other, message, items?: [{product_id, qty}], package_id?}` → panggil kasir. `items` (pesanan) dan `package_id` (tambah waktu) membuat panggilan bisa disetujui kasir dengan satu klik. |
| PUT | `/device/inputs` | Header `X-Device-Token`. Body `{inputs: [{id, label}]}` — daftar input HDMI di TV (id dari `TvInputManager`). Dikirim setiap tersambung; daftar yang sama diabaikan. Pilihan kasir yang tidak ada lagi kembali ke otomatis. |
| WS | `/device/ws?token=<token>&app_version=<versi>` | Lihat pesan di bawah. `app_version` (opsional) memperbarui versi yang tampil di kasir. |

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

Login: `POST /auth/login {username, password}` → `{token, user, must_change_password}`. Lima kali salah dari IP + username yang sama → 429 selama 5 menit. Kirim `Authorization: Bearer <token>`.
Rute bertanda 👑 hanya untuk `role = owner`.

| Method | Path | Keterangan |
| --- | --- | --- |
| GET | `/auth/me` | Profil |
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
| GET | `/devices` | Daftar TV |
| POST | `/devices/pair` | `{pair_code, station_id, name}` |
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
| GET / POST 👑 / PUT 👑 / DELETE 👑 | `/users`, `/users/:id` | `{name, username, password, role, is_active}` |
| WS | `/ws?token=<jwt>` | Lihat di bawah |

Pesan WebSocket ke monitor:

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

## Tarif berdasarkan jam

`StationResponse.price_per_hour` adalah harga **yang berlaku saat ini** (setelah aturan
happy hour / tarif malam), `base_price_per_hour` harga dasar, `active_rate_name` nama
aturannya. Argo dihitung menit demi menit: setiap menit main ditagih dengan harga yang
berlaku saat menit itu dimulai, jeda tidak ditagih. Durasi bebas & tambah waktu per menit
dihitung dengan cara yang sama untuk rentang waktu yang akan dimainkan.
`SessionResponse.current_price_per_hour` dipakai klien untuk memperkirakan argo di antara
dua potret server.

`StationResponse.next_booking` (bila ada, ≤ 24 jam ke depan): `{id, customer_name, start_at, end_at, duration_minutes}`.
