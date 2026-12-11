#!/usr/bin/env bash
#
# Terbitkan installer server lokal Windows supaya bisa diunduh dari landing page:
#   https://billing.sissi.id/server  →  https://apibilling.sissi.id/download/Setup-Sissi-Billing-Server.exe
#
# Installer dirakit & diuji di Windows oleh GitHub Actions (workflow "Server
# installer"). Skrip ini mengambil hasil run yang LULUS untuk commit yang
# sedang di-checkout, lalu mengunggahnya.
#
# Pakai (dari folder sissi-billing-service):
#   ./deploy/windows/publish.sh                          # artifact CI untuk HEAD
#   FILE=dist/Setup-Sissi-Billing-Server.exe ./deploy/windows/publish.sh   # berkas lokal
#   YES=1 …                                              # tanpa pertanyaan konfirmasi
#
# Diunggah ke nama sementara lalu ditukar sekaligus; versi sebelumnya disimpan
# sebagai *.prev.exe. Setelah itu tautan publik diunduh ulang dan dicocokkan.
#
set -euo pipefail

cd "$(dirname "$0")/../.."

SERVER="${SERVER:-ubuntu@129.226.155.180}"
DIR=/var/www/sissi-billing/download
NAME=Setup-Sissi-Billing-Server.exe
PUBLIC_URL="https://apibilling.sissi.id/download/$NAME"

if [[ -z "${FILE:-}" ]]; then
  SHA="$(git rev-parse HEAD)"
  RUN="$(gh run list --workflow server-installer.yml --commit "$SHA" --status success --limit 1 --json databaseId --jq '.[0].databaseId // empty')"
  [[ -n "$RUN" ]] || { echo "❌ Belum ada run 'Server installer' yang lulus untuk $SHA. Push dulu dan tunggu CI." >&2; exit 1; }
  rm -rf dist/ci-installer && mkdir -p dist/ci-installer
  gh run download "$RUN" --name Setup-Sissi-Billing-Server --dir dist/ci-installer
  FILE="dist/ci-installer/$NAME"
fi
[[ -f "$FILE" ]] || { echo "❌ $FILE tidak ada." >&2; exit 1; }

SHA256="$(shasum -a 256 "$FILE" | cut -d ' ' -f 1)"
SIZE_MB="$(( ($(wc -c < "$FILE") + 524288) / 1048576 ))"
echo "📦 $FILE (${SIZE_MB} MB) · SHA-256 $SHA256"
if [[ -z "${YES:-}" ]]; then
  read -r -p "Terbitkan ke $PUBLIC_URL? Berkasnya bisa diunduh siapa pun. [y/N] " OK
  [[ "$OK" == "y" || "$OK" == "Y" ]] || { echo "Dibatalkan."; exit 1; }
fi

scp -q "$FILE" "$SERVER:$DIR/$NAME.new"
ssh "$SERVER" "set -e; cd $DIR; chmod 644 $NAME.new; [ -f $NAME ] && cp -p $NAME ${NAME%.exe}.prev.exe; mv $NAME.new $NAME"

echo "🔎 Memeriksa $PUBLIC_URL …"
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT
curl -fsSL -o "$TMP" "$PUBLIC_URL"
[[ "$(shasum -a 256 "$TMP" | cut -d ' ' -f 1)" == "$SHA256" ]] || { echo "❌ Berkas publik tidak cocok." >&2; exit 1; }
echo "✅ Terbit. Unduh: https://billing.sissi.id/server"
echo "   Isi SERVER_PKG.size di sissi-billing-web/src/lib/download.ts dengan '${SIZE_MB} MB'."
