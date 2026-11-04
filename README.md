# Sissi Billing PC

Klien billing untuk **PC warnet / PC gaming** (Windows). Satu aplikasi per PC:
layar kunci saat PC kosong, timer kecil di pojok saat sesi berjalan, dikendalikan
penuh dari kasir web (Mulai, Tambah waktu, Jeda, Stop, Kunci, Buka, Restart, Matikan).

## Perilaku

| Keadaan | Tampilan PC |
| --- | --- |
| Belum dipasangkan | Layar penuh dengan kode pairing 6 digit |
| Kosong / perawatan | Layar kunci: nama PC, tarif & paket, booking berikutnya, tombol *Panggil kasir* |
| Sesi berjalan | Desktop terbuka; timer kecil (sisa waktu / durasi + tagihan) di pojok kanan atas, bisa digeser. Klik → panel *Tambah waktu · Pesan makanan · Kasir* |
| Dijeda / waktu habis / dikunci kasir | Layar kunci + rincian tagihan |
| Offline | **Paket**: tetap hitung mundur & terkunci tepat waktu. **Argo**: terbuka paling lama *masa tenggang offline* (pengaturan server, bawaan 10 menit), lalu terkunci sampai tersambung |

Selama terkunci (mode kios), tombol Windows, Alt+Tab, Alt+F4, Alt+Esc, Ctrl+Esc,
dan Ctrl+Shift+Esc diblokir lewat hook keyboard di runner (`windows/runner/kiosk.cpp`).
Ctrl+Alt+Del tidak bisa diblokir aplikasi; kunci Task Manager lewat Group Policy
bila perlu. Game *exclusive fullscreen* bisa menutupi timer; peringatan waktu
tetap muncul begitu game di-minimize, dan PC tetap terkunci tepat waktu.

## Pengaturan admin

Tekan **Ctrl+Shift+F12** di layar kunci (atau ikon ⚙ di panel), lalu masukkan PIN
admin (bawaan `2580`, **ganti setelah dipasang**). Isinya: status, alamat server,
daftar ulang (kode pairing baru), ganti PIN, keluar aplikasi.

## Build & pasang

**Cara biasa: unduh dari GitHub Actions.** Setiap push ke `main`, GitHub mem-build
aplikasi di Windows (`.github/workflows/build-windows.yml`). Buka tab **Actions**
→ run terbaru → **Artifacts** → unduh `sissi-billing-pc-…-windows-x64.zip`.
Tag `v*` (mis. `git tag v1.0.0 && git push --tags`) juga menerbitkan zip-nya di
**Releases**. Untuk unduhan publik di landing page (**billing.sissi.id/pc**), jalankan
`./scripts/publish_windows.sh` (mengambil build sukses terbaru dan mengunggahnya). Zip sudah berisi runtime Visual C++, jadi tidak perlu instal apa pun.
Untuk build dengan server lokal bawaan: **Actions → Build Windows → Run workflow**,
isi `server_url` (mis. `http://192.168.1.5:8080`).

Build sendiri di PC Windows:

```bash
flutter build windows --release \
  --dart-define=SERVER_URL=http://192.168.1.5:8080   # opsional, bisa diganti di admin
```

Ekstrak zip (atau salin folder `build/windows/x64/runner/Release/`) ke tiap PC, mis.
`C:\SissiBilling\`, jalankan
`sissi_billing_pc.exe` sekali. Aplikasi mendaftarkan diri ke *Run* Windows (menyala
otomatis tiap login) dan hanya bisa jalan satu instance. Di kasir: **Perangkat →
Pasangkan**, masukkan kode yang tampil di PC, pilih stasiunnya.

## Pengembangan

```bash
dart run build_runner build -d
flutter analyze && flutter test
flutter run -d windows                     # mode kios mati di debug
flutter run -d windows --dart-define=KIOSK=true   # uji layar kunci sungguhan
```

Kode: `lib/features/device` (koneksi, state, aturan kunci `lock_policy.dart`),
`lib/features/ui` (layar & state UI), `lib/core/platform` (jendela & Windows).
