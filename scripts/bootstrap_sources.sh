#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

KERNEL_URL="https://github.com/MiCode/Xiaomi_Kernel_OpenSource.git"
KERNEL_REV="b16ba644a26986cc4cc3cf526eb497b9fa91a043"
TC64_URL="https://github.com/LineageOS/android_prebuilts_gcc_linux-x86_aarch64_aarch64-linux-android-4.9.git"
TC64_REV="a61b4b9ea2a5098dbf113999526978aec683753b"
TC32_URL="https://github.com/LineageOS/android_prebuilts_gcc_linux-x86_arm_arm-linux-androideabi-4.9.git"
TC32_REV="0e7d16580dd5fb78734174d56887f1e681d0ee4a"

clone_revision() {
    local url="$1"
    local revision="$2"
    local destination="$3"
    local branch="${4:-}"

    if [[ -e "$destination" && ! -d "$destination/.git" ]]; then
        echo "Refusing to replace non-git path: $destination" >&2
        exit 1
    fi

    if [[ ! -d "$destination/.git" ]]; then
        mkdir -p "$(dirname "$destination")"
        if [[ -n "$branch" ]]; then
            git clone --single-branch --branch "$branch" "$url" "$destination"
        else
            git clone "$url" "$destination"
        fi
    fi

    if [[ "$(git -C "$destination" rev-parse HEAD)" != "$revision" ]]; then
        if [[ -n "$(git -C "$destination" status --porcelain)" ]]; then
            echo "Refusing to change revision of dirty repository: $destination" >&2
            exit 1
        fi
        git -C "$destination" fetch origin "$revision"
        git -C "$destination" checkout --detach "$revision"
    fi
}

clone_revision "$KERNEL_URL" "$KERNEL_REV" \
    "$ROOT/sources/xiaomi-lavender-q" "lavender-q-oss"
clone_revision "$TC64_URL" "$TC64_REV" \
    "$ROOT/toolchains/aarch64-linux-android-4.9"
clone_revision "$TC32_URL" "$TC32_REV" \
    "$ROOT/toolchains/arm-linux-androideabi-4.9"

echo "Pinned kernel source and toolchains are ready."
