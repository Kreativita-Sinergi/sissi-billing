#!/usr/bin/env bash
#
# Pasang / update APK Sissi Billing TV ke satu atau banyak TV lewat jaringan (ADB).
#
# Di TV, aktifkan dulu: Setelan → Preferensi perangkat → Tentang → tekan "Build"
# 7× (Opsi developer), lalu Opsi developer → "USB debugging" / "Network
# debugging". Saat pertama tersambung, TV menampilkan dialog izin — pilih
# "Selalu izinkan dari komputer ini".
#
# Pakai:
#   ./scripts/install_tv.sh 192.168.1.21 192.168.1.22 192.168.1.23
#   ./scripts/install_tv.sh 4afb36aaf818        # serial perangkat USB (lihat `adb devices`)
#   APK=dist/berkas-lain.apk ./scripts/install_tv.sh 192.168.1.21
#
# Update (`install -r`) menjaga data aplikasi, jadi pairing TV tidak hilang.
#
# Sekalian memberi izin "Tampilkan di atas aplikasi lain" (overlay) dan izin
# runtime (notifikasi) lewat adb, supaya TV langsung melewati langkah izin di
# layar pertama. Set GRANT_OVERLAY=0 untuk tidak memberikannya.
#
# SET_HOME=1 sekalian menjadikan Sissi Billing aplikasi Beranda (launcher)
# TV, supaya tombol Home dan TV yang baru menyala langsung ke layar billing:
#   SET_HOME=1 ./scripts/install_tv.sh 192.168.1.21
# Kembalikan ke launcher bawaan lewat Setelan → Aplikasi → Aplikasi default.
#
set -euo pipefail

cd "$(dirname "$0")/.."

PACKAGE="com.sissi.sissi_billing_tv"

if [[ $# -eq 0 ]]; then
  echo "Pakai: $0 <ip-tv> [ip-tv lain…]" >&2
  exit 1
fi

APK="${APK:-$(ls -t dist/sissi-billing-tv-*.apk 2>/dev/null | grep -v -- '-arm\|-x86' | head -1 || true)}"
if [[ -z "$APK" || ! -f "$APK" ]]; then
  echo "❌ APK tidak ditemukan. Jalankan ./scripts/build_apk.sh dulu, atau set APK=<jalur>." >&2
  exit 1
fi

SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Library/Android/sdk}}"
ADB="$(command -v adb || echo "$SDK/platform-tools/adb")"
if [[ ! -x "$ADB" ]]; then
  echo "❌ adb tidak ditemukan (Android SDK platform-tools)." >&2
  exit 1
fi

echo "📦 APK: $APK"
OK=()
FAILED=()
for HOST in "$@"; do
  TARGET="$HOST"
  # Perangkat yang sudah tersambung (USB atau adb connect sebelumnya) dipakai
  # apa adanya; selain itu dianggap IP TV dan disambungkan lewat port 5555.
  if ! "$ADB" devices | awk 'NR>1 && $2=="device" {print $1}' | grep -qx "$TARGET"; then
    [[ "$TARGET" == *:* ]] || TARGET="${TARGET}:5555"
  fi
  echo ""
  echo "📺 $TARGET"
  if [[ "$TARGET" == *:* ]] && ! "$ADB" connect "$TARGET" | grep -q "connected"; then
    echo "   ❌ Tidak bisa tersambung (cek IP & network debugging di TV)."
    FAILED+=("$TARGET")
    continue
  fi
  if "$ADB" -s "$TARGET" install -r -g "$APK"; then
    if [[ "${GRANT_OVERLAY:-1}" == "1" ]]; then
      if "$ADB" -s "$TARGET" shell appops set "$PACKAGE" SYSTEM_ALERT_WINDOW allow >/dev/null 2>&1; then
        echo "   ✅ Izin tampil di atas aplikasi lain: aktif"
      else
        echo "   ⚠️  Izin overlay tidak bisa diberikan lewat adb — aktifkan di layar pertama aplikasi."
      fi
    fi
    if [[ "${SET_HOME:-0}" == "1" ]]; then
      if "$ADB" -s "$TARGET" shell cmd package set-home-activity "$PACKAGE/.MainActivity" 2>&1 | grep -qi "success"; then
        echo "   ✅ Jadi aplikasi Beranda TV"
      else
        echo "   ⚠️  TV ini tidak mengizinkan mengganti Beranda lewat adb (umum di Google TV)."
      fi
    fi
    # Buka aplikasinya supaya TV langsung tampil layar billing.
    "$ADB" -s "$TARGET" shell monkey -p "$PACKAGE" -c android.intent.category.LEANBACK_LAUNCHER 1 >/dev/null 2>&1 \
      || "$ADB" -s "$TARGET" shell monkey -p "$PACKAGE" 1 >/dev/null 2>&1 || true
    OK+=("$TARGET")
  else
    echo "   ❌ Gagal memasang."
    echo "      INSTALL_FAILED_UPDATE_INCOMPATIBLE: APK lama ditandatangani kunci lain."
    echo "      INSTALL_FAILED_VERSION_DOWNGRADE  : versi di TV lebih baru — naikkan 'version:'."
    echo "      Jalan terakhir: uninstall dulu di TV (pairing perlu diulang)."
    FAILED+=("$TARGET")
  fi
done

echo ""
echo "✅ Berhasil: ${#OK[@]}  ${OK[*]:-}"
if [[ ${#FAILED[@]} -gt 0 ]]; then
  echo "❌ Gagal  : ${#FAILED[@]}  ${FAILED[*]}"
  exit 1
fi
