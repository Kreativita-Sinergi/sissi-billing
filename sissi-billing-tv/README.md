# Sissi Billing TV

Aplikasi Android TV untuk rental PlayStation **Sissi Billing**. Setiap TV di rental
menjalankan aplikasi ini; TV tersambung ke PlayStation lewat HDMI, dan aplikasi
menampilkan status stasiun, sisa waktu, tagihan berjalan, serta tombol untuk
memanggil kasir, memesan makanan, dan menambah waktu.

TV memakai server internet `https://apibilling.sissi.id` secara bawaan, atau
server lokal (Go) yang berjalan di PC rental — lihat
`../sissi-billing-service/API.md`.

## Alur di TV

1. **Izin** — layar pertama setelah dipasang: izinkan *tampil di atas aplikasi lain*
   (dilewati bila dipasang dengan `scripts/install_tv.sh`). TV langsung memakai
   server internet `https://apibilling.sissi.id` — tidak perlu memilih apa pun.
   Bila server belum terjangkau, TV menampilkan "Menghubungkan ke server…" dan
   mencoba ulang sendiri.

   **Server lokal (LAN, tetap jalan tanpa internet).** Di layar pairing atau
   layar "Menghubungkan ke server…", tekan **Ganti Server**. Layar *Pilih Server*
   berisi:
   - **Server internet (bawaan)** — `apibilling.sissi.id`;
   - **Server lokal di jaringan ini** — ditemukan otomatis lewat broadcast UDP
     (port 47900) ke PC server di Wi-Fi/LAN yang sama; **Cari Ulang** untuk
     mencari lagi;
   - **Alamat manual** — ketik IP dengan tombol angka remote / papan angka di
     layar (mis. `192.168.1.5`, port bawaan 8080), atau **Ketik** untuk keyboard
     layar (nama domain).

   Semua bisa dipilih dengan D-pad; **Kembali** membatalkan. Server yang dipilih
   tersimpan dan dipakai lagi setelah TV dinyalakan ulang. Ganti server = TV
   mendaftar ulang dan menampilkan kode pairing baru (pasangkan lagi di kasir
   server tersebut). Pastikan IP PC server tetap (DHCP reservation di router).
   Build dengan server bawaan lain:
   `flutter build apk --dart-define=SERVER_URL=http://192.168.1.5:8080`.
2. **Pasangkan** — TV mendaftar otomatis (`POST /device/register`) lalu
   menampilkan **kode 6 digit**. Di PC kasir buka **Sissi Billing → Perangkat TV →
   Pasangkan**, masukkan kode itu dan pilih stasiunnya. Layar TV berpindah sendiri
   begitu dipasangkan.
3. **Layar utama** mengikuti status stasiun:
   - *Idle* — nama stasiun besar, tarif per jam, daftar paket, tombol **Panggil Kasir**.
   - *Perawatan* — layar "Sedang Perawatan".
   - *Bermain / Dijeda* — hitung mundur (paket) atau hitung naik + perkiraan biaya
     (argo), tagihan berjalan, TV pindah sendiri ke HDMI PlayStation saat
     sesi mulai (**Mulai Main** untuk membukanya lagi),
     **Pesan Makanan**, **Tambah Waktu**, **Panggil Kasir**.
   - *Waktu Habis* — layar merah dengan total tagihan; aplikasi dibawa ke depan
     game secara otomatis. Sesi paket punya tombol **Tambah Waktu**; setelah kasir
     menyetujui, TV kembali ke game.

Selama game berjalan, 5 menit terakhir ditampilkan sebagai **badge hitung mundur** di pojok kanan atas layar (di atas game), memakai izin overlay di bawah.

Semua tombol bisa dipilih dengan D-pad remote (OK / Enter / tombol A gamepad).
Tombol **Kembali** tidak menutup layar billing.

## Dipasang di STB / TV box

Di STB, input HDMI PlayStation ada di TV, bukan di perangkat yang menjalankan
aplikasi, jadi Android tidak bisa membukanya. Kasir memilih cara lain di
**Perangkat → Input PlayStation**; perintahnya dijalankan aplikasi ini
(`lib/features/tv_control/`) karena hanya STB yang satu jaringan dengan alatnya:

- **Broadlink** — protokol UDP lokal (RM mini 3, RM4 mini/pro), tombol direkam dari kasir.
- **HTTP** — Tasmota IR, ESPHome, Home Assistant, pengendali CEC, HDMI switch.
- **HDMI-CEC** — eksperimental: node kernel Amlogic `/sys/class/cec/cmd`, langsung
  atau lewat `su`. STB yang tidak ter-root akan menjawab gagal.
- **Manual** — dipindah dengan remote.

"Terkirim" bukan berarti TV menurut: IR dan CEC tidak melaporkan keadaan layar.
Badge hitung mundur dan Toast tidak terlihat selama TV menampilkan PlayStation.

## Izin "Tampilkan di atas aplikasi lain" (wajib)

Saat PlayStation dimainkan, input HDMI berada di depan aplikasi. Agar layar
**Waktu Habis** bisa muncul di atas game, Android memerlukan izin
*Tampilkan di atas aplikasi lain* (`SYSTEM_ALERT_WINDOW`).

Izin ini diminta di **langkah pertama** saat aplikasi baru dipasang, sebelum
pairing. Tekan **Buka Pengaturan**, pilih **Sissi Billing**, aktifkan
izinnya, lalu tekan Kembali — aplikasi mendeteksinya dan lanjut sendiri.
Android tidak bisa memberi izin ini otomatis saat APK dipasang dari flashdisk/file
manager; kalau dipasang dengan `./scripts/install_tv.sh`, izinnya langsung
diberikan lewat adb dan langkah ini terlewati. Bila dilewati, buka manual di
*Setelan → Aplikasi → Akses aplikasi khusus → Tampilkan di atas aplikasi lain*
(nama menu berbeda-beda per merek TV).

Izin yang sama juga memungkinkan aplikasi terbuka otomatis setelah TV dinyalakan.

Aplikasi menjalankan *foreground service* ringan ("Sissi Billing aktif") supaya
koneksi ke server tetap hidup selama HDMI di depan. Peringatan sisa waktu tetap
muncul sebagai Toast di atas game.

## Jadikan aplikasi Beranda (disarankan)

Agar pelanggan tidak keluar dari aplikasi, jadikan Sissi Billing sebagai aplikasi
**Beranda/launcher** TV. Dari komputer cukup `SET_HOME=1 ./scripts/install_tv.sh <ip-tv>`; atau di TV: tekan tombol **Home** setelah aplikasi terpasang lalu
pilih **Sissi Billing → Selalu**, atau atur di
*Setelan → Aplikasi → Aplikasi default → Aplikasi beranda*.
Pada Google TV yang tidak mengizinkan launcher pihak ketiga, cukup aktifkan izin
overlay di atas — aplikasi tetap terbuka otomatis saat boot dan saat waktu habis.

## Pengembangan

Butuh Flutter 3.47+ dan Android SDK.

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # Freezed, json, Retrofit, Riverpod
flutter analyze
flutter test
```

Tes `test/screens_smoke_test.dart` merender setiap layar pada kanvas 1920×1080
(DPR 1.0 & 2.0) dengan font asli untuk menangkap overflow. Untuk menyimpan
tangkapan layar:

```bash
SCREENSHOT_DIR=/tmp/sissi-shots flutter test test/screens_smoke_test.dart
```

Struktur kode mengikuti `loka-kasir-app` (feature-first):

```
lib/
  app/        MaterialApp + GoRouter (rute mengikuti fase DeviceController)
  core/       config, network (Dio/Retrofit), platform (MethodChannel sissi/tv), storage, theme, utils
  shared/     widget TV (TvFocusable, TvButton, TvCanvas, latar animasi), motion
  features/
    setup/    layar "menghubungkan ke server" & pilih server (internet / LAN via UDP / manual)
    device/   model state, API, WebSocket, DeviceController, hitungan waktu
    pairing/  layar kode pasang
    station/  idle, perawatan, bermain, waktu habis
    calls/    panggil kasir, pesan makanan, tambah waktu
    alerts/   banner, toast, "Kenali TV", pengawas waktu
    system/   wakelock, foreground service, izin overlay
```

Kode native ada di `android/app/src/main/kotlin/com/sissi/sissi_billing_tv/`
(`TvChannel`, `KeepAliveService`, `BootReceiver`, `EngineHolder`).

## Build APK rilis

```bash
./scripts/build_apk.sh            # clean → codegen → analyze → test → APK rilis
./scripts/build_apk.sh --split    # + APK per ABI (lebih kecil; TV umumnya armeabi-v7a)
```

Hasil di `dist/sissi-billing-tv-<versi>-<tanggal>.apk`, ditandatangani kunci rilis.

- Saat pertama dijalankan, skrip membuat kunci rilis lewat `scripts/create_keystore.sh`
  di `~/.sissi-billing/` (di luar repo), dan `android/key.properties` menunjuk ke sana.
  **Backup folder itu.** Semua TV harus memakai APK dengan kunci yang sama; kalau
  kuncinya hilang, update ditolak dan setiap TV harus uninstall lalu dipasangkan ulang.
- Naikkan `version:` di `pubspec.yaml` setiap rilis.
- Skrip menolak APK yang ternyata ditandatangani kunci debug.

## Terbitkan untuk diunduh

```bash
./scripts/publish_apk.sh   # → https://billing.sissi.id/tv (landing page: bagian Aplikasi TV)
```

## Pasang ke TV

Aktifkan *Opsi developer → Network debugging* di TV, lalu dari komputer yang
satu jaringan:

```bash
./scripts/install_tv.sh 192.168.1.21 192.168.1.22 192.168.1.23
```

Skrip memasang/meng-update APK terbaru di `dist/` ke semua TV itu (`adb install -r`,
data dan pairing tetap), memberi izin *Tampilkan di atas aplikasi lain*, lalu
membuka aplikasinya. Bisa juga salin APK ke flashdisk
dan pasang lewat file manager TV.
