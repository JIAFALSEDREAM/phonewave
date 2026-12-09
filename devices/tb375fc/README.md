# Lenovo Xiaoxin Pad Pro 12.7 (2025)

TB375FC uses the MediaTek MT6897 with a 2944×1840 Tianma display on dual
DSI, a Novatek SPI touchscreen and pen, and a Mali-G615 GPU. This port uses
the PRC ZUXOS 1.1.04.082 boot and vendor layout. The earlier bring-up
reached Phonewave rescue and the Arch desktop on one tablet running that
firmware. Other firmware versions and regional variants still need testing.

## Kernel and boot image

Set `KERNEL_SRC` to the linux-perpetua checkout of `tb375fc-kernel`. It
provides the built-in TB375FC mobile DTB, the MT7921 SoC Wi-Fi support and
the Android GKI packer. Run these commands from any working directory
with the paths set for your build.
[Kernel branch](https://github.com/JIAFALSEDREAM/linux-perpetua/tree/tb375fc-kernel) ·
[Host dependencies](tools/dependencies.md)

```sh
export KERNEL_SRC=/path/to/linux-perpetua
device=/path/to/phonewave/devices/tb375fc

"$device/tools/build-kernel" "$obj"
"$device/boot/build-boot.sh" --public "$obj" "$firmware" "$stock_boot" "$avb_key" "$boot_out"
(cd "$boot_out" && sha256sum -c SHA256SUMS)
```

Use an out-of-tree object directory and a new boot output directory.
`stock_boot` is the original 64 MiB PRC 082 `boot.img`. Use a local RSA
2048 development AVB key and a bootloader that can boot a development
image. The packer checks the stock hash, builds the Android boot v4
image with a legacy LZ4 kernel and a page-aligned EROFS tail, signs it,
and verifies the signature and both payloads. LK supplies the ramdisks
from the stock `vendor_boot` and Phonewave's `init_boot`. Phonewave
mounts the tail at `/usr/lib/modules` and selects the release matching
the running kernel.

Provide the three paths in [public.sha256](boot/firmware/public.sha256)
under `firmware`. The pinned Mali CSF firmware comes from Alpine
`linux-firmware-arm` 20251125-r1 and the regulatory database and signature
come from `wireless-regdb` 2025.07.10-r0. The EROFS tail carries the
[upstream license notices](boot/firmware/licenses/).

`--public` is the default. `--public-droidloom` adds veth and nftables/NAT
modules. `--public-droidloom-keyboard` also adds generic HID and
`--public-droidloom-keyboard-peripherals` adds USB HID and FUSE. These
profiles select kernel modules. For Droidloom on the 2026.11.15 base, build
[the optional Droidloom graphics package](packaging/droidloom/) and add it
to the first-boot queue alongside the Mesa package.

## Arch Linux ARM and device support

Use the published Denial Mobile 2026.11.15 release as the base. Verify the
download before extraction and check the included image checksums. The
[installation manual](https://manual.denialwm.org/docs/install-on-a-phone/)
covers the shared installer and Fastboot.

Build the device support package from [rootfs/](rootfs/). It provides the
ALSA UCM profile, speaker calibration, Bluetooth provisioning and a
device-tree-gated mask for the Qualcomm SSC sensor daemon. The runtime
uses the installed system's ALSA, BlueZ and systemd packages. For the
2026.11.15 image, build the [Mali Mesa package](packaging/graphics/) and
include it in the first-boot queue alongside `tb375fc-support`.

```sh
"$device/tools/build-rootfs-package" "$packages"
"$device/tools/build-userdata" "$release/userdata.img" "$common_out" \
    "$packages/tb375fc-support-1-1-any.pkg.tar.zst" \
    "$packages/tb375fc-denial-mesa-26.3.1-1-aarch64.pkg.tar.zst"
```

The userdata builder checks the pinned official sparse image, sets
DSI-1 to 120 Hz, and stages the archives in
`/var/lib/phonewave-system/flashed` for Phonewave's first-boot installer.
For an already installed system, install the local package with
`pacman -U`. The support package supersedes the older split
`tb375fc-audio`, `tb375fc-bluetooth`, `tb375fc-factory-unit` and
`tb375fc-steinerd-gate` packages. Remove those packages before installing
`tb375fc-support` on an earlier development image. The same static files
can be staged via the Phonewave Makefile target `install-device DEVICE=tb375fc`.

## Prepare stock firmware and install

Before replacing Android, extract the three files listed in
[vendor.sha256](boot/firmware/vendor.sha256) from the matching stock 082
`/vendor/firmware`. These are the Novatek touch firmware and the two
AW883xx speaker profiles. Use a locally extracted stock vendor image, or
use authorized `adb pull` from the tablet running stock firmware.

```sh
"$device/tools/personalize-userdata" "$common_out/userdata.img" "$stock_vendor" "$private_out"
(cd "$private_out" && sha256sum -c SHA256SUMS)
```

The helper verifies all three stock hashes and adds the files to
`/etc/tb375fc/factory/vendor` in a new sparse userdata image. At boot,
Phonewave's stock firmware hook verifies the files and exposes them via
`/run` for the kernel's firmware loader. The stock companion can also
be prepared independently with `tools/prepare-companion` and installed at
that path as root with mode 0600 on the files and root-owned directories
protected against group or other writes.

Each tablet supplies its own factory radio and speaker data. The early
Wi-Fi hook reads `nvdata` on internal UFS, and the systemd provisioner
reads Bluetooth from `nvdata` and speaker calibration from `persist`.
These mounts are read-only with journal replay disabled. To check the
three records from Phonewave rescue, copy `tools/check-factory` and
`boot/firmware/validate.awk` to rescue and run
`sh check-factory ./validate.awk` there.

Back up the current slot's boot and init_boot and all required user
data. Flash `$boot_out/boot.img` and the official `$release/init_boot.img`
to the current slot following the manual. Leave `vendor_boot`, `nvdata`
and `persist` in place. Reboot into the installer and confirm
`fastboot getvar denial-install` reports `yes`. Flash the prepared
`$private_out/userdata.img` via the official rescue flow. Writing
userdata erases the existing system, accounts and user files.

Keep stock dumps, AVB keys, per-tablet exports and prepared installation
images local. The manifests record the expected firmware bytes for the
082 build.
