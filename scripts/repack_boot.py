#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Replace the kernel in an Android boot v0/v1 image and strip AVB data.

The output preserves the original header fields, rebuilds the boot image ID,
and intentionally stops at the end of the unsigned boot payload.  It does not
copy the stock AVB footer because that signature is invalid after modification.
"""

from __future__ import annotations

import argparse
import hashlib
import struct
from pathlib import Path


BOOT_MAGIC = b"ANDROID!"


def u32(data: bytes | bytearray, offset: int) -> int:
    return struct.unpack_from("<I", data, offset)[0]


def u64(data: bytes | bytearray, offset: int) -> int:
    return struct.unpack_from("<Q", data, offset)[0]


def align(value: int, alignment: int) -> int:
    return (value + alignment - 1) // alignment * alignment


def padded(blob: bytes, page_size: int) -> bytes:
    return blob + b"\0" * (align(len(blob), page_size) - len(blob))


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--stock", required=True, type=Path)
    parser.add_argument("--kernel", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    args = parser.parse_args()

    stock = args.stock.read_bytes()
    kernel = args.kernel.read_bytes()
    if stock[:8] != BOOT_MAGIC:
        raise SystemExit("not an Android boot image")

    old_kernel_size = u32(stock, 8)
    ramdisk_size = u32(stock, 16)
    second_size = u32(stock, 24)
    page_size = u32(stock, 36)
    header_version = u32(stock, 40)
    if header_version not in (0, 1):
        raise SystemExit(f"unsupported boot header version: {header_version}")
    if page_size not in (2048, 4096, 8192, 16384):
        raise SystemExit(f"unexpected page size: {page_size}")

    old_kernel_offset = page_size
    old_ramdisk_offset = align(old_kernel_offset + old_kernel_size, page_size)
    old_second_offset = align(old_ramdisk_offset + ramdisk_size, page_size)
    old_recovery_offset = align(old_second_offset + second_size, page_size)

    ramdisk = stock[old_ramdisk_offset : old_ramdisk_offset + ramdisk_size]
    second = stock[old_second_offset : old_second_offset + second_size]

    recovery = b""
    recovery_size = 0
    if header_version >= 1:
        recovery_size = u32(stock, 1632)
        recovery_offset_field = u64(stock, 1636)
        if recovery_size:
            if recovery_offset_field != old_recovery_offset:
                raise SystemExit(
                    "unexpected recovery_dtbo offset: "
                    f"header={recovery_offset_field:#x}, calculated={old_recovery_offset:#x}"
                )
            recovery = stock[
                recovery_offset_field : recovery_offset_field + recovery_size
            ]

    header_page = bytearray(stock[:page_size])
    struct.pack_into("<I", header_page, 8, len(kernel))

    new_ramdisk_offset = align(page_size + len(kernel), page_size)
    new_second_offset = align(new_ramdisk_offset + ramdisk_size, page_size)
    new_recovery_offset = align(new_second_offset + second_size, page_size)
    if header_version >= 1 and recovery_size:
        struct.pack_into("<Q", header_page, 1636, new_recovery_offset)

    image_id = hashlib.sha1()
    for blob in (kernel, ramdisk, second):
        image_id.update(blob)
        image_id.update(struct.pack("<I", len(blob)))
    if header_version >= 1:
        image_id.update(recovery)
        image_id.update(struct.pack("<I", len(recovery)))
    header_page[576:608] = image_id.digest() + b"\0" * 12

    output = bytes(header_page) + padded(kernel, page_size)
    output += padded(ramdisk, page_size) if ramdisk else b""
    output += padded(second, page_size) if second else b""
    output += padded(recovery, page_size) if recovery else b""

    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_bytes(output)
    digest = hashlib.sha256(output).hexdigest()
    print(f"header_version={header_version}")
    print(f"page_size={page_size}")
    print(f"kernel_size={len(kernel)}")
    print(f"output_size={len(output)}")
    print(f"sha256={digest}")
    print("avb_footer=cropped (unlocked bootloader required)")


if __name__ == "__main__":
    main()
