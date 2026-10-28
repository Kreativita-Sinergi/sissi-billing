#!/usr/bin/env bash
#
# Membuat kunci penandatangan APK rilis Sissi Billing TV (sekali saja).
#
# Kunci disimpan DI LUAR repo (~/.sissi-billing/) supaya tidak ikut terhapus
# oleh `git clean` atau clone ulang, lalu android/key.properties menunjuk ke
# sana. Password dibuat acak dan hanya ditulis ke key.properties (chmod 600).
#
# PENTING: backup folder ~/.sissi-billing/ ke tempat aman (mis. drive kantor).
# Kalau kunci ini hilang, APK berikutnya tidak bisa meng-update aplikasi yang
# sudah terpasang di TV — semua TV harus uninstall lalu dipasangkan ulang.
#
# Pakai:
#   ./scripts/create_keystore.sh
#
set -euo pipefail

cd "$(dirname "$0")/.."

KEY_DIR="${SISSI_KEY_DIR:-$HOME/.sissi-billing}"
KEYSTORE="${KEY_DIR}/sissi-billing-tv-release.jks"
PROPS="android/key.properties"
ALIAS="sissi-billing-tv"

if [[ -f "$PROPS" ]]; then
  echo "✅ $PROPS sudah ada — kunci rilis tidak dibuat ulang."
  exit 0
fi

if [[ -f "$KEYSTORE" ]]; then
  echo "❌ $KEYSTORE sudah ada, tapi $PROPS tidak." >&2
  echo "   Pulihkan $PROPS dari backup (berisi password kunci). Kunci TIDAK dibuat ulang" >&2
  echo "   karena kunci baru membuat APK tidak bisa meng-update aplikasi di TV." >&2
  exit 1
fi

# keytool ikut JDK; di Mac biasanya hanya ada di dalam Android Studio.
KEYTOOL="$(command -v keytool || true)"
if [[ -z "$KEYTOOL" ]] || ! "$KEYTOOL" -help >/dev/null 2>&1; then
  for candidate in \
    "${JAVA_HOME:-}/bin/keytool" \
    "/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin/keytool"; do
    if [[ -x "$candidate" ]]; then KEYTOOL="$candidate"; break; fi
  done
fi
if [[ -z "$KEYTOOL" ]] || ! "$KEYTOOL" -help >/dev/null 2>&1; then
  echo "❌ keytool tidak ditemukan. Pasang JDK 17 atau Android Studio." >&2
  exit 1
fi

PASSWORD="$(openssl rand -hex 24)"

mkdir -p "$KEY_DIR"
chmod 700 "$KEY_DIR"

echo "🔑 Membuat kunci rilis di $KEYSTORE …"
"$KEYTOOL" -genkeypair -v \
  -keystore "$KEYSTORE" \
  -storetype PKCS12 \
  -alias "$ALIAS" \
  -keyalg RSA -keysize 4096 -validity 10000 \
  -storepass "$PASSWORD" -keypass "$PASSWORD" \
  -dname "CN=Sissi Billing TV, O=Sissi Kreatif Teknologi, C=ID" >/dev/null
chmod 600 "$KEYSTORE"

umask 077
cat >"$PROPS" <<EOF
storeFile=$KEYSTORE
storePassword=$PASSWORD
keyPassword=$PASSWORD
keyAlias=$ALIAS
EOF
cp "$PROPS" "$KEY_DIR/key.properties"

echo ""
echo "✅ Kunci rilis siap."
echo "   Kunci : $KEYSTORE"
echo "   Config: $PROPS (salinan: $KEY_DIR/key.properties)"
echo ""
echo "⚠️  Backup folder $KEY_DIR sekarang. Tanpa kunci ini, update APK di TV gagal."
