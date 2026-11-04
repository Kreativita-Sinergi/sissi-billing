#!/usr/bin/env bash
#
# Terbitkan zip aplikasi PC warnet (hasil GitHub Actions) supaya bisa diunduh
# dari landing page:
#   https://billing.sissi.id/pc  →  https://apibilling.sissi.id/download/sissi-billing-pc-windows.zip
#
# Pakai:
#   ./scripts/publish_windows.sh            # build sukses terbaru di main
#   ./scripts/publish_windows.sh <run-id>   # build tertentu
#   YES=1 …                                 # tanpa pertanyaan konfirmasi
#
# Repo ini privat, jadi zip diambil dengan `gh run download` lalu diunggah ke
# server billing. Diunggah ke nama sementara lalu ditukar sekaligus; versi
# sebelumnya disimpan sebagai *.prev.zip.
#
set -euo pipefail

cd "$(dirname "$0")/.."

SERVER="${SERVER:-ubuntu@129.226.155.180}"
DIR=/var/www/sissi-billing/download
NAME=sissi-billing-pc-windows.zip
PUBLIC_URL="https://apibilling.sissi.id/download/$NAME"

RUN="${1:-$(gh run list --workflow build-windows.yml --branch main --status success --limit 1 --json databaseId -q '.[0].databaseId')}"
[[ -n "$RUN" ]] || { echo "❌ Belum ada build sukses di main." >&2; exit 1; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
gh run download "$RUN" -D "$TMP/artifact"
ZIP="$(find "$TMP/artifact" -name '*.zip' | head -1)"
[[ -n "$ZIP" ]] || { echo "❌ Zip tidak ditemukan di artifact run $RUN." >&2; exit 1; }
FILE="$TMP/$NAME"
mv "$ZIP" "$FILE"

SHA256="$(shasum -a 256 "$FILE" | cut -d ' ' -f 1)"
echo "📦 $(basename "$ZIP") → $NAME ($(du -h "$FILE" | cut -f1)) · run $RUN"
echo "   SHA-256: $SHA256"
if [[ -z "${YES:-}" ]]; then
  read -r -p "Terbitkan ke $PUBLIC_URL? Berkasnya bisa diunduh siapa pun. [y/N] " OK
  [[ "$OK" == "y" || "$OK" == "Y" ]] || { echo "Dibatalkan."; exit 1; }
fi

scp -q "$FILE" "$SERVER:$DIR/$NAME.new"
ssh "$SERVER" "set -e; cd $DIR; chmod 644 $NAME.new; [ -f $NAME ] && cp -p $NAME ${NAME%.zip}.prev.zip; mv $NAME.new $NAME"

echo "🔎 Memeriksa $PUBLIC_URL …"
curl -fsSL -o "$TMP/check.zip" "$PUBLIC_URL"
[[ "$(shasum -a 256 "$TMP/check.zip" | cut -d ' ' -f 1)" == "$SHA256" ]] || { echo "❌ Berkas publik tidak cocok." >&2; exit 1; }
echo "✅ Terbit. Unduh: https://billing.sissi.id/pc"
echo "   Ingat perbarui versi & ukuran di sissi-billing-web/src/lib/download.ts bila berubah."
