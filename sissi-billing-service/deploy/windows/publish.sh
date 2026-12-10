#!/usr/bin/env bash
#
# Terbitkan paket server lokal Windows supaya bisa diunduh dari landing page:
#   https://billing.sissi.id/server  →  https://apibilling.sissi.id/download/sissi-billing-server-windows.zip
#
# Pakai (dari folder sissi-billing-service):
#   ./deploy/windows/publish.sh            # rakit ulang (package.sh) lalu terbitkan
#   NO_BUILD=1 ./deploy/windows/publish.sh # terbitkan dist/ yang sudah ada
#   YES=1 …                                # tanpa pertanyaan konfirmasi
#
# Diunggah ke nama sementara lalu ditukar sekaligus; versi sebelumnya disimpan
# sebagai *.prev.zip. Setelah itu tautan publik diunduh ulang dan dicocokkan.
#
set -euo pipefail

cd "$(dirname "$0")/../.."

SERVER="${SERVER:-ubuntu@129.226.155.180}"
DIR=/var/www/sissi-billing/download
NAME=sissi-billing-server-windows.zip
PUBLIC_URL="https://apibilling.sissi.id/download/$NAME"
FILE="dist/$NAME"

[[ -n "${NO_BUILD:-}" ]] || ./deploy/windows/package.sh
[[ -f "$FILE" ]] || { echo "❌ $FILE tidak ada. Jalankan ./deploy/windows/package.sh dulu." >&2; exit 1; }

SHA256="$(shasum -a 256 "$FILE" | cut -d ' ' -f 1)"
echo "📦 $FILE ($(du -h "$FILE" | cut -f1)) · SHA-256 $SHA256"
if [[ -z "${YES:-}" ]]; then
  read -r -p "Terbitkan ke $PUBLIC_URL? Berkasnya bisa diunduh siapa pun. [y/N] " OK
  [[ "$OK" == "y" || "$OK" == "Y" ]] || { echo "Dibatalkan."; exit 1; }
fi

scp -q "$FILE" "$SERVER:$DIR/$NAME.new"
ssh "$SERVER" "set -e; cd $DIR; chmod 644 $NAME.new; [ -f $NAME ] && cp -p $NAME ${NAME%.zip}.prev.zip; mv $NAME.new $NAME"

echo "🔎 Memeriksa $PUBLIC_URL …"
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT
curl -fsSL -o "$TMP" "$PUBLIC_URL"
[[ "$(shasum -a 256 "$TMP" | cut -d ' ' -f 1)" == "$SHA256" ]] || { echo "❌ Berkas publik tidak cocok." >&2; exit 1; }
echo "✅ Terbit. Unduh: https://billing.sissi.id/server"
echo "   Ingat perbarui ukuran di sissi-billing-web/src/lib/download.ts bila berubah."
