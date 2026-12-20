#!/usr/bin/env bash
#
# Terbitkan APK rilis ke server supaya bisa diunduh dari landing page:
#   https://billing.sissi.id/tv  →  https://apibilling.sissi.id/download/sissi-billing-tv.apk
#
# Pakai (setelah ./scripts/build_apk.sh):
#   ./scripts/publish_apk.sh                      # APK universal terbaru di dist/
#   ./scripts/publish_apk.sh dist/berkas-lain.apk
#   NOTES="Perbaikan cetak struk | Laporan lebih cepat" ./scripts/publish_apk.sh
#                                                 # poin "Yang baru" di layar pembaruan
#   FORCE=1 ./scripts/publish_apk.sh              # pembaruan wajib (layar penuh, tanpa tombol "Nanti")
#
# Bersama APK diterbitkan sissi-billing-tv.json (versi, ukuran, SHA-256, catatan). Aplikasi yang
# terpasang membacanya saat dibuka dan menawarkan pembaruan di dalam aplikasi
# bila versionCode (angka setelah + di pubspec.yaml) lebih besar — jadi naikkan
# angka itu di setiap rilis.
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
JSON_NAME=sissi-billing-tv.json

APK="${1:-$(ls -t dist/sissi-billing-tv-*.apk 2>/dev/null | grep -v -- '-arm\|-x86' | head -1 || true)}"
if [[ -z "$APK" || ! -f "$APK" ]]; then
  echo "❌ APK tidak ditemukan. Jalankan ./scripts/build_apk.sh dulu, atau beri jalurnya." >&2
  exit 1
fi

SHA256="$(shasum -a 256 "$APK" | cut -d ' ' -f 1)"
VERSION="$(sed -n 's/^version: *\([^ ]*\).*/\1/p' pubspec.yaml)"
VERSION_NAME="${VERSION%%+*}"
VERSION_CODE="${VERSION##*+}"
SIZE="$(wc -c < "$APK" | tr -d ' ')"
MANIFEST="$(mktemp)"
VERSION_CODE="$VERSION_CODE" VERSION_NAME="$VERSION_NAME" URL="$PUBLIC_URL" SIZE="$SIZE" \
  SHA256="$SHA256" NOTES="${NOTES:-}" FORCE="${FORCE:-}" python3 -c '
import json, os, sys
e = os.environ
json.dump({
    "versionCode": int(e["VERSION_CODE"]),
    "versionName": e["VERSION_NAME"],
    "url": e["URL"],
    "size": int(e["SIZE"]),
    "sha256": e["SHA256"],
    # Satu poin per baris; "|" juga memisahkan poin.
    "notes": "\n".join(l.strip() for l in e["NOTES"].replace("|", "\n").splitlines() if l.strip()),
    "force": e["FORCE"] in ("1", "true", "yes"),
}, sys.stdout, ensure_ascii=False, indent=2)
' > "$MANIFEST"
trap 'rm -f "$MANIFEST"' EXIT
echo "📦 $APK ($(du -h "$APK" | cut -f1)) · versi $VERSION"
echo "   SHA-256: $SHA256"
echo "   Pembaruan dalam aplikasi: versionCode $VERSION_CODE${FORCE:+ (wajib)}${NOTES:+ · $NOTES}"
read -r -p "Terbitkan ke $PUBLIC_URL? Berkasnya bisa diunduh siapa pun. [y/N] " OK
[[ "$OK" == "y" || "$OK" == "Y" ]] || { echo "Dibatalkan."; exit 1; }

scp -q "$APK" "$SERVER:$DIR/$NAME.new"
scp -q "$MANIFEST" "$SERVER:$DIR/$JSON_NAME.new"
# APK dulu, baru JSON: aplikasi tidak pernah ditawari versi yang berkasnya belum ada.
ssh "$SERVER" "set -e; cd $DIR; chmod 644 $NAME.new $JSON_NAME.new; [ -f $NAME ] && cp -p $NAME sissi-billing-tv.prev.apk; mv $NAME.new $NAME; mv $JSON_NAME.new $JSON_NAME"

echo "🔎 Memeriksa $PUBLIC_URL …"
TMP="$(mktemp)"
trap 'rm -f "$TMP" "$MANIFEST"' EXIT
curl -fsSL -o "$TMP" "$PUBLIC_URL"
if [[ "$(shasum -a 256 "$TMP" | cut -d ' ' -f 1)" != "$SHA256" ]]; then
  echo "❌ Berkas publik tidak cocok dengan APK lokal." >&2
  exit 1
fi
echo "✅ Terbit. Unduh: https://billing.sissi.id/tv"
echo "   Ingat perbarui versi & ukuran di sissi-billing-web/src/lib/download.ts bila berubah."
