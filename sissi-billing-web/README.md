# Sissi Billing — Kasir Web

Kasir & monitor rental PlayStation **Sissi Billing**, dibuka dari browser mana pun
dan bisa dipasang sebagai aplikasi (PWA) di PC kasir Windows atau tablet. Ini
satu-satunya aplikasi kasir (kasir Flutter lama sudah dihapus).

Stack sama dengan loka-kasir-web: Vite · React 19 · TypeScript · Tailwind 4 ·
TanStack Query · zustand · motion · recharts · lucide-react · Radix UI.

## Menjalankan

```bash
npm install
cp .env.example .env.local   # opsional: VITE_API_TARGET (default http://127.0.0.1:8080)
npm run dev                  # http://localhost:5173 — /api & WebSocket diteruskan ke server Go
npm run build                # → dist/
npm run lint && npm test
```

## Produksi

Server Go menyajikan hasil build ini sendiri: isi `WEB_DIR` di `.env` server
dengan folder `dist` (lihat `sissi-billing-service/.env.example`). Kasir lalu cukup
membuka alamat server:

- Server di internet: `https://billing.sissi.id`
- Server di PC rental: `http://<IP-PC-server>:8080`

`sissi-billing-service/deploy/linux/deploy.sh` ikut membangun repo ini dan
mengirimnya ke server.

**Pasang di PC kasir Windows:** buka alamat server di Chrome/Edge → menu ⋮ →
*Instal Sissi Billing*. Kasir mendapat ikon di desktop, terbuka tanpa bilah
browser, dan diperbarui otomatis setiap kali server di-deploy.

Alamat server API tertanam saat build (`VITE_API_URL`; di Vercel
`https://apibilling.sissi.id`) dan tidak bisa diganti dari layar login. Bila
kosong, web memakai origin-nya sendiri (disajikan server Go).

`billing.sissi.id` (proyek Vercel `sissi-billing-web`) ter-deploy otomatis setiap push ke
`main` repo `Kreativita-Sinergi/sissi-billing` yang mengubah folder ini; perubahan di luar
folder ini dilewati.

## Struktur

```
src/
  api/          klien axios (amplop {status,message,data}), kunci & hook query bersama
  store/        auth (zustand, persist) · realtime (WebSocket /api/v1/ws + potret stasiun)
  lib/          format rupiah/waktu, jam server & hitung argo, struk 80 mm, CSV, bunyi
  components/   ui/ (tombol, dialog, toast, …), PaymentDialog, MemberPicker
  features/     satu folder per halaman (monitor, booking, member, pos, …)
```

Hitung mundur di layar memakai `server_time` dari server (lihat `lib/clock.ts`),
jadi jam PC kasir yang melenceng tidak berpengaruh. Pintasan: F1 Beranda, F2
Monitor, F3 Kasir F&B, F4 Transaksi, F5 Shift, F6 Perangkat TV, F7 Booking, F8 Member.
