#!/usr/bin/env bash
#
# Rakit paket server lokal untuk Windows (server + kasir web + skrip pasang):
#   dist/sissi-billing-server-windows.zip
#
# Pakai (dari folder sissi-billing-service, repo sissi-billing-web di sebelahnya):
#   ./deploy/windows/package.sh
#
# Kasir web di-build TANPA VITE_API_URL supaya memakai server yang
# menyajikannya (http://<IP-PC-server>:8080), bukan server internet.
#
set -euo pipefail

cd "$(dirname "$0")/../.."
ROOT="$PWD"
WEB="${WEB_REPO:-$ROOT/../sissi-billing-web}"
[[ -f "$WEB/package.json" ]] || { echo "❌ Repo sissi-billing-web tidak ditemukan di $WEB (atur WEB_REPO)." >&2; exit 1; }

VERSION="1.0.0+$(git rev-parse --short HEAD)"
NAME=sissi-billing-server
STAGE="$(mktemp -d)/$NAME"
mkdir -p "$STAGE" dist
trap 'rm -rf "$(dirname "$STAGE")"' EXIT

echo "🔨 Server Windows ($VERSION)…"
GOOS=windows GOARCH=amd64 CGO_ENABLED=0 go build -trimpath \
  -ldflags="-s -w -X main.AppVersion=$VERSION" -o "$STAGE/sissi-billing-server.exe" .

echo "🔨 Kasir web…"
(
  cd "$WEB"
  [[ -d node_modules ]] || npm ci
  npx tsc -b
  VITE_API_URL= npx vite build --outDir "$STAGE/web" --emptyOutDir >/dev/null
)

cp deploy/windows/*.bat deploy/windows/*.vbs "$STAGE/"
cp deploy/windows/README.md "$STAGE/BACA-DULU.md"
# .env contoh untuk PC server di rental: mode rilis, kasir disajikan dari web\.
# JWT_SECRET sengaja kosong — install.bat mengisinya dengan rahasia acak.
sed -e 's/^GIN_MODE=.*/GIN_MODE=release/' \
    -e 's/^JWT_SECRET=.*/JWT_SECRET=/' \
    -e 's|^# WEB_DIR=.*|WEB_DIR=web|' \
    .env.example > "$STAGE/.env.example"
# Baris CRLF supaya rapi di Notepad lama.
for f in "$STAGE"/*.bat "$STAGE"/*.vbs "$STAGE/.env.example" "$STAGE/BACA-DULU.md"; do
  perl -pi -e 's/\r?\n/\r\n/' "$f"
done

OUT="$ROOT/dist/$NAME-windows.zip"
rm -f "$OUT"
(cd "$(dirname "$STAGE")" && zip -qr -X "$OUT" "$NAME")
echo "📦 $OUT ($(du -h "$OUT" | cut -f1)) · versi $VERSION"
