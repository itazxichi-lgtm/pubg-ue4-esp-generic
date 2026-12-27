#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/native/esp_core.c"
ASSETS="$ROOT/app/src/main/assets"
OUT64="$ASSETS/esphelper64"
OUT32="$ASSETS/esphelper32"

# make sure assets directory exists before compiling
mkdir -p "$ASSETS"

NDK="${ANDROID_NDK_HOME:-}"
if [[ -z "$NDK" ]]; then
  SDK="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-/opt/sdk}}"
  NDK="$(find "$SDK/ndk" -maxdepth 1 -mindepth 1 -type d 2>/dev/null | sort -V | tail -1 || true)"
fi
[[ -n "$NDK" && -d "$NDK" ]] || { echo "NDK not found" >&2; exit 1; }

TOOLCHAIN="$NDK/toolchains/llvm/prebuilt/linux-x86_64"

# ---------- 64-bit (arm64-v8a) ----------
CC64="$TOOLCHAIN/bin/aarch64-linux-android24-clang"
if [[ -x "$CC64" ]]; then
  "$CC64" -O2 -Wall -Wextra -fPIE -pie -o "$OUT64" "$SRC" -lm
else
  RES="$TOOLCHAIN/lib64/clang/14.0.7"
  clang --target=aarch64-linux-android24 \
    --sysroot="$TOOLCHAIN/sysroot" -resource-dir="$RES" \
    -L"$RES/lib/linux/aarch64" \
    -O2 -Wall -Wextra -fPIE -pie -fno-lto -o "$OUT64" "$SRC" -lm
fi

# ---------- 32-bit (armeabi-v7a) ----------
CC32="$TOOLCHAIN/bin/armv7a-linux-androideabi24-clang"
if [[ -x "$CC32" ]]; then
  "$CC32" -O2 -Wall -Wextra -fPIE -pie -o "$OUT32" "$SRC" -lm
else
  RES="$TOOLCHAIN/lib64/clang/14.0.7"
  clang --target=armv7a-linux-androideabi24 \
    --sysroot="$TOOLCHAIN/sysroot" -resource-dir="$RES" \
    -L"$RES/lib/linux/arm" \
    -O2 -Wall -Wextra -fPIE -pie -fno-lto -o "$OUT32" "$SRC" -lm
fi

file "$OUT64" "$OUT32"
