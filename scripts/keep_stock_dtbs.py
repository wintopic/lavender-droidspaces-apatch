#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Combine a newly built Image.gz with the DTB bundle from a stock boot."""

from __future__ import annotations

import argparse
import struct
import zlib
from pathlib import Path


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--stock-boot", required=True, type=Path)
    parser.add_argument("--kernel-gzip", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    args = parser.parse_args()

    boot = args.stock_boot.read_bytes()
    if boot[:8] != b"ANDROID!":
        raise SystemExit("not an Android boot image")
    kernel_size = struct.unpack_from("<I", boot, 8)[0]
    page_size = struct.unpack_from("<I", boot, 36)[0]
    stock_kernel_dtb = boot[page_size : page_size + kernel_size]

    inflater = zlib.decompressobj(16 + zlib.MAX_WBITS)
    inflater.decompress(stock_kernel_dtb)
    stock_dtbs = inflater.unused_data
    if not stock_dtbs.startswith(bytes.fromhex("d00dfeed")):
        raise SystemExit("stock kernel has no recognizable appended DTB bundle")

    combined = args.kernel_gzip.read_bytes() + stock_dtbs
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_bytes(combined)
    print(f"stock_dtb_bytes={len(stock_dtbs)}")
    print(f"fdt_count={stock_dtbs.count(bytes.fromhex('d00dfeed'))}")
    print(f"combined_kernel_bytes={len(combined)}")


if __name__ == "__main__":
    main()
