#!/usr/bin/env bash
#
# Build APK rilis Sissi Billing TV dengan cache bersih.
#
# Masalah yang dicegah: `flutter build apk` kadang memakai cache kernel/dill lama
# sehingga APK rilis berisi kode Dart basi (fitur baru tidak ikut). Skrip ini
# selalu `flutter clean` + regenerate codegen dulu agar APK dibangun dari source
# terkini, lalu analyze + test sebelum build.
#
# Pakai:
#   ./scripts/build_apk.sh               # APK universal (semua ABI)
#   ./scripts/build_apk.sh --split       # juga APK per ABI (lebih kecil, arm64/armv7)
#   ./scripts/build_apk.sh --skip-tests  # lewati analyze + test (darurat saja)
#
# Hasil: dist/sissi-billing-tv-<versi>-<tanggal>.apk
# Pasang ke TV: ./scripts/install_tv.sh <ip-tv> [ip-tv lain…]
#
set -euo pipefail

cd "$(dirname "$0")/.."

SPLIT=false
SKIP_TESTS=false
for arg in "$@"; do
  case "$arg" in
    --split) SPLIT=true ;;
    --skip-tests) SKIP_TESTS=true ;;
    *) echo "❌ Opsi tidak dikenal: $arg" >&2; exit 1 ;;
  esac
done

VERSION="$(sed -n 's/^version: *\([^+ ]*\).*/\1/p' pubspec.yaml)"
BUILD_NUMBER="$(sed -n 's/^version: *[^+ ]*+\([0-9]*\).*/\1/p' pubspec.yaml)"
SYMBOLS_DIR="build/app/outputs/symbols"

if [[ -z "$VERSION" || -z "$BUILD_NUMBER" ]]; then
  echo "❌ Gagal membaca version (x.y.z+n) dari pubspec.yaml" >&2
  exit 1
fi

echo "🔑 [1/6] Memeriksa kunci rilis…"
if [[ ! -f android/key.properties ]]; then
  echo "   android/key.properties belum ada — membuat kunci rilis baru."
  ./scripts/create_keystore.sh
fi
STORE_FILE="$(sed -n 's/^storeFile=//p' android/key.properties)"
if [[ ! -f "$STORE_FILE" ]]; then
  echo "❌ Kunci rilis tidak ditemukan: $STORE_FILE" >&2
  echo "   Pulihkan dari backup ~/.sissi-billing/ sebelum build." >&2
  exit 1
fi

echo "🧹 [2/6] Membersihkan cache build (flutter clean)…"
flutter clean

echo "📦 [3/6] Mengambil dependency (flutter pub get)…"
flutter pub get

echo "⚙️  [4/6] Regenerasi codegen (freezed/json/retrofit/riverpod)…"
dart run build_runner build --delete-conflicting-outputs

if [[ "$SKIP_TESTS" == true ]]; then
  echo "⏭️  [5/6] Analyze + test dilewati (--skip-tests)."
else
  echo "🧪 [5/6] Analyze dan test sebelum build APK…"
  flutter analyze
  flutter test
fi

echo "🔨 [6/6] Build APK rilis v${VERSION}+${BUILD_NUMBER}…"
flutter build apk --release \
  --obfuscate \
  --split-debug-info="$SYMBOLS_DIR"

if [[ "$SPLIT" == true ]]; then
  # Tanpa flag ini Flutter menambah 1000×ABI ke versionCode APK per-ABI
  # (mis. 1 → 2001). TV yang dipasang APK per-ABI lalu menolak APK universal
  # versi sama sebagai "downgrade". Semua APK dibuat ber-versionCode sama.
  flutter build apk --release \
    --split-per-abi \
    -P force-version-code-ignoring-abi=true \
    --obfuscate \
    --split-debug-info="$SYMBOLS_DIR"
fi

APK_PATH="build/app/outputs/flutter-apk/app-release.apk"

# Pastikan APK benar-benar ditandatangani kunci rilis, bukan kunci debug —
# APK debug-signed tidak bisa meng-update aplikasi yang dipasang dari APK rilis.
SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Library/Android/sdk}}"
BUILD_TOOLS="$(ls -d "$SDK"/build-tools/* 2>/dev/null | sort -V | tail -1 || true)"
# apksigner butuh Java; di Mac Java biasanya hanya ada di dalam Android Studio.
STUDIO_JBR="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
if [[ -z "${JAVA_HOME:-}" && -d "$STUDIO_JBR" ]]; then
  export JAVA_HOME="$STUDIO_JBR"
fi
if [[ -n "$BUILD_TOOLS" && -x "$BUILD_TOOLS/apksigner" ]]; then
  if ! CERT="$("$BUILD_TOOLS/apksigner" verify --print-certs "$APK_PATH" 2>&1)"; then
    echo "❌ Verifikasi tanda tangan APK gagal:" >&2
    echo "$CERT" >&2
    exit 1
  fi
  CERT="$(grep -m1 'certificate DN' <<<"$CERT")"
  if grep -q "Android Debug" <<<"$CERT"; then
    echo "❌ APK ditandatangani kunci DEBUG. Periksa android/key.properties." >&2
    exit 1
  fi
  echo "   Signer: ${CERT#*: }"
else
  echo "⚠️  apksigner tidak ditemukan — tanda tangan APK tidak diperiksa."
fi

# Kumpulkan artefak final ke satu folder root: dist/
DIST_DIR="dist"
STAMP="$(date +%Y%m%d-%H%M)"
BASE="sissi-billing-tv-${VERSION}-${STAMP}"
DEST="${DIST_DIR}/${BASE}.apk"
mkdir -p "$DIST_DIR"
cp "$APK_PATH" "$DEST"

if [[ "$SPLIT" == true ]]; then
  for ABI in arm64-v8a armeabi-v7a x86_64; do
    SRC="build/app/outputs/flutter-apk/app-${ABI}-release.apk"
    [[ -f "$SRC" ]] && cp "$SRC" "${DIST_DIR}/${BASE}-${ABI}.apk"
  done
fi

SHA256="$(shasum -a 256 "$DEST" | cut -d ' ' -f 1)"

echo ""
echo "✅ Selesai. APK disalin ke: ${DEST}"
echo "   Versi  : ${VERSION} (build ${BUILD_NUMBER})"
echo "   Ukuran : $(du -h "$DEST" | cut -f1)"
echo "   SHA-256: ${SHA256}"
if [[ "$SPLIT" == true ]]; then
  echo "   Per ABI: ${DIST_DIR}/${BASE}-<abi>.apk (TV umumnya armeabi-v7a atau arm64-v8a)"
fi
echo "   Simbol debug (untuk membaca crash obfuscated): ${SYMBOLS_DIR}"
echo ""
echo "   Pasang ke TV: ./scripts/install_tv.sh <ip-tv> [ip-tv lain…]"
echo "   Naikkan 'version:' di pubspec.yaml setiap rilis agar TV mau di-update."
