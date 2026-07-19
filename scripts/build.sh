#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$(realpath -m "${KERNEL_SOURCE:-$ROOT/sources/xiaomi-lavender-q}")"
TC64="$(realpath -m "${TOOLCHAIN64:-$ROOT/toolchains/aarch64-linux-android-4.9}")"
TC32="$(realpath -m "${TOOLCHAIN32:-$ROOT/toolchains/arm-linux-androideabi-4.9}")"
BOOT_IMAGE="$(realpath -m "${BOOT_IMAGE:-$ROOT/boot.img}")"
OUT="$(realpath -m "${KERNEL_OUT:-$ROOT/out/kernel}")"
WORK="$ROOT/work"
ARTIFACTS="$ROOT/artifacts"
STOCK_CONFIG="$WORK/stock.config"
FRAGMENT="$ROOT/configs/droidspaces-lavender.config"
SOURCE_PATCH="$ROOT/patches/droidspaces-lavender-non-gki.patch"
KERNEL64="$TC64/bin/aarch64-linux-android-"
KERNEL32="$TC32/bin/arm-linux-androideabi-"
IMAGE_GZ="$OUT/arch/arm64/boot/Image.gz"
IMAGE_STOCK_DTB="$WORK/Image.gz-stock-dtb"
BOOT_OUT="$ARTIFACTS/boot-droidspaces-lavender-unsigned.img"

for required in "$SRC/Makefile" "$SRC/scripts/extract-ikconfig" "$FRAGMENT" \
    "$SOURCE_PATCH" "${KERNEL64}gcc" "${KERNEL32}gcc" "$BOOT_IMAGE"; do
    if [[ ! -e "$required" ]]; then
        echo "Missing required file: $required" >&2
        exit 1
    fi
done

mkdir -p "$WORK" "$ARTIFACTS"
"$SRC/scripts/extract-ikconfig" "$BOOT_IMAGE" > "$STOCK_CONFIG"
if [[ ! -s "$STOCK_CONFIG" ]]; then
    echo "Failed to extract kernel config from stock boot image" >&2
    exit 1
fi

if git -C "$SRC" apply --reverse --check "$SOURCE_PATCH" 2>/dev/null; then
    echo "Droidspaces source patch already applied"
elif git -C "$SRC" apply --check "$SOURCE_PATCH"; then
    git -C "$SRC" apply "$SOURCE_PATCH"
else
    echo "Droidspaces source patch cannot be applied cleanly" >&2
    exit 1
fi

rm -rf "$OUT"
mkdir -p "$OUT"

export ARCH=arm64
export CROSS_COMPILE="$KERNEL64"
export CROSS_COMPILE_ARM32="$KERNEL32"
export KBUILD_BUILD_USER="droidspaces"
export KBUILD_BUILD_HOST="lavender"

(
    cd "$SRC"
    scripts/kconfig/merge_config.sh -m -O "$OUT" "$STOCK_CONFIG" "$FRAGMENT"
    make O="$OUT" olddefconfig
    make O="$OUT" HOSTCFLAGS=-fcommon -j"$(nproc)" Image.gz
)

"$ROOT/scripts/keep_stock_dtbs.py" \
    --stock-boot "$BOOT_IMAGE" \
    --kernel-gzip "$IMAGE_GZ" \
    --output "$IMAGE_STOCK_DTB"

"$ROOT/scripts/repack_boot.py" \
    --stock "$BOOT_IMAGE" \
    --kernel "$IMAGE_STOCK_DTB" \
    --output "$BOOT_OUT"

sha256sum "$BOOT_OUT"
