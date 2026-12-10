# Sissi Billing

Empat proyek dalam satu folder: `sissi-billing-service` (Go), `sissi-billing-web` (React),
`sissi-billing-tv` dan `sissi-billing-pc` (Flutter). Polanya sama dengan LokaKasir Billing
(`loka-kasir/lokakasir-billing`); tampilannya tetap gaya Sissi.

## Pemeriksaan

```sh
# service — tes integrasi membuat database sissi_billing_test* di PostgreSQL lokal
cd sissi-billing-service && go build ./... && go vet ./... && go test ./...

# web
cd sissi-billing-web && npm ci && npm run build && npm run lint && npm test

# tv / pc
cd sissi-billing-tv && flutter pub get && flutter analyze && flutter test
cd sissi-billing-pc && flutter pub get && flutter analyze && flutter test
```

Tangkapan layar TV: `mkdir -p /tmp/shots && SCREENSHOT_DIR=/tmp/shots flutter test test/screens_smoke_test.dart`.

Panduan PDF (`sissi-billing-web/public/panduan-sissi-billing.pdf`): sumbernya
`sissi-billing-web/scripts/guide/panduan.html` + `img/`. Buat ulang dengan
`cd sissi-billing-web && node scripts/guide/render.mjs` (butuh Google Chrome), lalu perbarui
`pages`/`size` `GUIDE_PDF` di `src/lib/download.ts`.

## Aturan gaya

- Web: pakai token warna di `src/index.css` (`primary`, `charcoal`, `peach`, `mint`, `line`, `sub`, …), bukan hex.
- Ikon web: `lucide-react`. Jangan menambah paket ikon lain.
- Flutter: `AppColors` di `lib/core/theme/app_colors.dart`.
- Workflow GitHub Actions ada di `.github/workflows` root monorepo, dengan `paths` dan
  `working-directory` per proyek.
