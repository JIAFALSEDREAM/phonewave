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

## Switching an existing board to system Mesa

For an installation with the private runtime above, build the four
`mesa-denial` packages from the image recipe and run
`./build-system-mesa /existing/output/directory` here. The resulting
`tb375fc-system-mesa` package requires the system Panfrost and PanVK
packages from 27.0.0_devel.20261103.98a55f45-8 or newer. Install the five
archives together with `pacman -U`. Keep the older board packages installed.

The selector masks the private Mesa drop-ins for Denial and both Droidloom
user units. The launcher picks the separate Panthor render node. Droidloom
keeps its allocator configuration. Applications with their own Mesa runtime
can still select it.

Save any desktop work before restarting the session. Run these commands
from the serial console as the Denial user.

```sh
sudo systemctl daemon-reload
systemctl --user daemon-reload
/usr/bin/denial-session --check
sudo systemctl restart denial
```

Check that the render driver is `panthor` and that `vulkaninfo --summary`
lists the Mali-G615 without a driver override. PanVK still reports a zero
conformance version on this GPU. To restore the private runtime, remove
`tb375fc-system-mesa` with `pacman -R` and repeat the reload and restart.
Remove the selector before downgrading the system Mesa packages.
