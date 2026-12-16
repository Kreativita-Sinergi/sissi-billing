# Sissi Billing Pemilik

Aplikasi Android untuk pemilik (dan kasir) rental Sissi Billing. Isinya sama dengan kasir
web (`../sissi-billing-web`), disusun ulang untuk layar HP: Beranda, Monitor, Booking,
Kasir F&B, Transaksi, Shift, Member, Stasiun & Tarif, Produk, Perangkat, Laporan,
Pengguna, dan Pengaturan. Login memakai akun yang sama dengan di web; menu milik Pemilik
tidak tampil untuk kasir.

Tidak ikut: menu Admin Sissi, halaman depan, dan halaman publik pelanggan — tetap di web.

## Server

Bawaannya server internet `https://apibilling.sissi.id`. Untuk server lokal di rental, ketuk
alamat server di halaman masuk lalu isi alamatnya (mis. `192.168.1.5:8080`); HP harus di
Wi-Fi yang sama. Bawaan lain: `--dart-define=SERVER_URL=… --dart-define=WEB_URL=…`.

## Batasan

- Bunyi & pemberitahuan (panggilan TV, waktu habis) hanya muncul selama aplikasi terbuka;
  belum ada push notification.
- Tablet (sisi terpendek ≥ 600 dp): menu pindah ke samping, isi halaman berkolom, form tampil
  sebagai dialog, dan Kasir F&B punya panel pesanan tetap. HP memakai menu bawah.
- Struk: printer Bluetooth klasik (SPP) yang sudah dipasangkan di Setelan HP, aplikasi
  RawBT (juga untuk printer BLE/USB), atau dialog cetak Android.

## Pengembangan

```sh
flutter pub get && flutter analyze && flutter test
flutter run --dart-define=SERVER_URL=http://10.0.2.2:8080   # emulator → server di komputer
dart run build_runner build                                 # setelah mengubah core/models
SCREENSHOT_DIR=/tmp/shots flutter test                      # tangkapan layar tiap halaman
```

| Folder | Isi |
| --- | --- |
| `lib/app` | Aplikasi, rute, daftar menu |
| `lib/core` | API, login, realtime (WebSocket), model, cetak struk, format |
| `lib/shared/widgets` | Komponen bersama (kartu, lembar bawah, tombol, kolom isian) |
| `lib/features/<fitur>` | Satu folder per halaman, padanan `src/features` di web |
| `test/support` | Server palsu + data contoh (`test/fixtures/api.json`) |

## Rilis

```sh
./scripts/build_apk.sh      # dist/sissi-billing-owner-<versi>-<tanggal>.apk
./scripts/publish_apk.sh    # unggah ke server unduhan (meminta konfirmasi)
```

Build pertama membuat kunci rilis di `~/.sissi-billing/` (atau `SISSI_KEY_DIR`). **Backup
kunci itu**: tanpa kunci yang sama, APK baru tidak bisa meng-update aplikasi yang sudah
terpasang. Naikkan `version:` di `pubspec.yaml` setiap rilis.
