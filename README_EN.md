# Redmi Note 7 (lavender) Droidspaces + APatch kernel

This repository contains the reproducible kernel changes used to add Droidspaces container support to Xiaomi's Android Q / Linux 4.4.192 kernel for the Redmi Note 7 (`lavender`) while retaining stock Wi-Fi and exFAT modules.

It intentionally excludes stock or patched boot images, APatch SuperKeys, private keys, vendor modules, firmware and device data.

## Build

```bash
./scripts/bootstrap_sources.sh
cp /path/to/stock/boot.img ./boot.img
./scripts/build.sh
```

The unsigned output is written to:

```text
artifacts/boot-droidspaces-lavender-unsigned.img
```

The script extracts the stock kernel config and keeps the stock DTB bundle. Source and toolchain revisions are pinned in [SOURCE_REVISIONS.md](SOURCE_REVISIONS.md).

## APatch

The build system has no SuperKey input and does not store a key. Patch the unsigned result with the official [APatch](https://github.com/bmax121/APatch) application and enter your own SuperKey only in that application.

Test before permanently flashing:

```bash
fastboot boot apatch-patched.img
fastboot flash boot apatch-patched.img
fastboot reboot
```

Do not modify or flash `vbmeta`. An unlocked bootloader is required. Keep a backup of the original boot image.

See the Chinese [README](README.md) for the complete change list and safety notes.
