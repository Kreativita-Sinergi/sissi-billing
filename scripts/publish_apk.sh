#!/usr/bin/env bash
#
# Terbitkan APK rilis ke server supaya bisa diunduh dari landing page:
#   https://billing.sissi.id/tv  →  https://apibilling.sissi.id/download/sissi-billing-tv.apk
#
# Pakai (setelah ./scripts/build_apk.sh):
#   ./scripts/publish_apk.sh                      # APK universal terbaru di dist/
#   ./scripts/publish_apk.sh dist/berkas-lain.apk
#
# Berkas diunggah ke nama sementara lalu ditukar sekaligus, jadi orang yang
# sedang mengunduh tidak mendapat berkas setengah jadi. Setelah itu tautan
# publiknya diunduh ulang dan dicocokkan checksum-nya. Versi sebelumnya
# disimpan sebagai sissi-billing-tv.prev.apk.
#
set -euo pipefail

cd "$(dirname "$0")/.."

SERVER="${SERVER:-ubuntu@129.226.155.180}"
DIR=/var/www/sissi-billing/download
NAME=sissi-billing-tv.apk
PUBLIC_URL="https://apibilling.sissi.id/download/$NAME"

APK="${1:-$(ls -t dist/sissi-billing-tv-*.apk 2>/dev/null | grep -v -- '-arm\|-x86' | head -1 || true)}"
if [[ -z "$APK" || ! -f "$APK" ]]; then
  echo "❌ APK tidak ditemukan. Jalankan ./scripts/build_apk.sh dulu, atau beri jalurnya." >&2
  exit 1
fi

SHA256="$(shasum -a 256 "$APK" | cut -d ' ' -f 1)"
VERSION="$(sed -n 's/^version: *\([^ ]*\).*/\1/p' pubspec.yaml)"
echo "📦 $APK ($(du -h "$APK" | cut -f1)) · versi $VERSION"
echo "   SHA-256: $SHA256"
read -r -p "Terbitkan ke $PUBLIC_URL? Berkasnya bisa diunduh siapa pun. [y/N] " OK
[[ "$OK" == "y" || "$OK" == "Y" ]] || { echo "Dibatalkan."; exit 1; }

scp -q "$APK" "$SERVER:$DIR/$NAME.new"
ssh "$SERVER" "set -e; cd $DIR; chmod 644 $NAME.new; [ -f $NAME ] && cp -p $NAME sissi-billing-tv.prev.apk; mv $NAME.new $NAME"

echo "🔎 Memeriksa $PUBLIC_URL …"
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT
curl -fsSL -o "$TMP" "$PUBLIC_URL"
if [[ "$(shasum -a 256 "$TMP" | cut -d ' ' -f 1)" != "$SHA256" ]]; then
  echo "❌ Berkas publik tidak cocok dengan APK lokal." >&2
  exit 1
fi
echo "✅ Terbit. Unduh: https://billing.sissi.id/tv"
echo "   Ingat perbarui versi & ukuran di sissi-billing-web/src/lib/download.ts bila berubah."
