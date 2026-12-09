# Mali graphics for Denial Mobile 2026.11.15

The official 2026.11.15 image needs the Panfrost Mesa runtime for the
Mali-G615. This recipe builds an isolated Mesa 26.3.1 EGL, GBM and
experimental PanVK runtime. The Denial service drop-in selects that
runtime and the session configuration finds the Panthor render node.

Set these environment variables to absolute paths before running the scripts.

| Variable | Input |
| --- | --- |
| `SYSROOT` | Extracted official ARM64 Arch root with Mesa build headers and libraries |
| `CROSS_DEV` | Extracted GCC 14 AArch64 C++ and compiler development packages |
| `MESA_SOURCE` | Mesa 26.3.1 source tree |
| `MESA_TOOLS` | Prefix containing the native Mesa shader compiler tools in `bin/` |
| `WAYLAND_PROTOCOLS` | Prefix containing the Wayland protocol XML and pkg-config file |
| `WORK` | Fresh build workspace |
| `OUTPUT` | Destination for the pacman archive |

Run `build` followed by `package` from this directory or by absolute
path. Include `tb375fc-denial-mesa-26.3.1-1-aarch64.pkg.tar.zst` in
`tools/build-userdata` or install it on an existing system with `pacman -U`.
