# TB375FC host dependencies

- Kernel build. GNU make, LLVM, Clang and LLD 19 (`LLVM=-19`), flex, bison,
  bc, OpenSSL headers, libelf headers, pahole, and the usual Linux kernel
  build tools. Set `JOBS` to change parallelism. Set `LLVM` and `LLVM_STRIP`
  together if using a differently named toolchain.
- Boot. Bash, GNU coreutils and findutils, Python 3, kmod (`depmod`,
  `modinfo`), llvm-strip-19, erofs-utils with LZ4HC support, lz4,
  Android `unpack_bootimg`, and `avbtool` with OpenSSL.
- Userdata and stock companion. Bash, GNU coreutils, e2fsprogs,
  Android sparse-image tools (`simg2img` and `img2simg`), GNU tar,
  and zstd. Use a temporary filesystem with room for two expanded
  ext4 images and one sparse image. `adb` can retrieve the three stock
  files from a tablet running firmware 082. `fastboot` installs the images.
- Optional Mesa for the 2026.11.15 image. Mesa 26.3.1 sources and the
  matching native `mesa_clc` and `precomp-compiler`, Meson, Ninja, Clang
  with LLD and LLVM tools, QEMU user-mode (`qemu-aarch64`), pkg-config,
  Wayland protocols, and GCC 14 AArch64 cross-development headers
  and objects. The target headers and libraries come from an extracted
  official Arch Linux ARM root.
