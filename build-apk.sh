#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Tracking Money — Android APK Build Script (macOS)
# Output otomatis disalin ke folder: ./apk/
#
# Penggunaan:
#   ./build-apk.sh           -> Build Release APK & Debug APK (default)
#   ./build-apk.sh release   -> Build Release APK saja
#   ./build-apk.sh debug     -> Build Debug APK saja
#   ./build-apk.sh install   -> Build Release APK lalu pasang ke HP via ADB
# ==============================================================================

MODE="${1:-both}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Gunakan OpenJDK 21 (atau 17) jika tersedia agar kompatibel dengan AGP/jlink
if [[ -z "${JAVA_HOME:-}" ]]; then
  if [[ -d "/opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home" ]]; then
    export JAVA_HOME="/opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home"
  elif [[ -d "/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home" ]]; then
    export JAVA_HOME="/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home"
  fi
fi

export NO_PROXY="${NO_PROXY:-127.0.0.1,localhost}"
export no_proxy="${no_proxy:-127.0.0.1,localhost}"

SRC_APK_DIR="build/app/outputs/flutter-apk"
OUT_APK_DIR="${SCRIPT_DIR}/apk"
APP_PREFIX="Tracking-Money"

copy_apk() {
  local src_name="$1"
  local dst_name="$2"
  if [[ -f "${SRC_APK_DIR}/${src_name}" ]]; then
    mkdir -p "$OUT_APK_DIR"
    cp -f "${SRC_APK_DIR}/${src_name}" "${OUT_APK_DIR}/${dst_name}"
  fi
}

echo "==> Tracking Money Android Build (mode: ${MODE})"
echo "==> JAVA_HOME: ${JAVA_HOME:-system default}"

case "$MODE" in
  both|all)
    flutter build apk --release
    copy_apk "app-release.apk" "${APP_PREFIX}-release.apk"
    flutter build apk --debug
    copy_apk "app-debug.apk" "${APP_PREFIX}-debug.apk"
    ;;
  release)
    flutter build apk --release
    copy_apk "app-release.apk" "${APP_PREFIX}-release.apk"
    ;;
  debug)
    flutter build apk --debug
    copy_apk "app-debug.apk" "${APP_PREFIX}-debug.apk"
    ;;
  install)
    flutter build apk --release
    copy_apk "app-release.apk" "${APP_PREFIX}-release.apk"
    TARGET_APK="${OUT_APK_DIR}/${APP_PREFIX}-release.apk"
    if ! command -v adb >/dev/null 2>&1; then
      echo "Error: adb tidak ditemukan di PATH." >&2
      exit 1
    fi
    echo "==> Memasang ${TARGET_APK} ke perangkat Android..."
    adb install -r "$TARGET_APK"
    ;;
  -h|--help|help)
    sed -n '4,13p' "$0"
    exit 0
    ;;
  *)
    echo "Mode tidak dikenal: '$MODE'" >&2
    echo "Gunakan salah satu: (kosong = release+debug) | release | debug | install" >&2
    exit 1
    ;;
esac

echo ""
echo "==> Hasil APK siap digunakan di folder: ${OUT_APK_DIR}"
ls -lh "${OUT_APK_DIR}/${APP_PREFIX}-release.apk" "${OUT_APK_DIR}/${APP_PREFIX}-debug.apk" 2>/dev/null || ls -lh "${OUT_APK_DIR}"/*.apk 2>/dev/null || true
