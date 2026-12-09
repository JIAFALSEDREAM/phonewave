# Droidloom on TB375FC PRC 082

Use a boot image built with [build-boot.sh](../../boot/build-boot.sh)'s `--public-droidloom` mode and
install the package produced by `./build-graphics /existing/output/directory`
using Phonewave's first-boot queue or pacman on an existing system.

The Denial compositor already selected the board Mesa stack. Its environment
did not reach the systemd user units for Droidloom's Wayland frontend and GPU
service. On the 082 tablet the original frontend repeatedly logged
`panthor: driver missing` and exited before starting the cell. The device
package selects the same isolated libraries for these two services.

The Android vendor minigbm library includes a linear DMA-heap allocator.
With the default native DRM allocation profile, Android started its service
manager and zygote but repeatedly waited for the graphics allocator and
SurfaceFlinger. The `droidloomd` system service now checks the generated cell
configuration before starting. On this board with the Panthor render node it
changes the upstream `drm` default to `drm_dma_heap`. The GPU still renders
through DRM. Only the allocation path changes. The helper preserves the other
settings and skips an already configured alternative backend.

The boot profile also carries veth and the conntrack, nftables and NAT modules
used by Droidloom's network setup. The published Denial Mobile base supplies the Droidloom runtime.

From the Denial user's terminal, check actual Android readiness and launch
an app with:

```sh
droidloomctl status
droidloomctl applications
droidloomctl launch com.android.settings
```

The PRC 082 board reported Android ready and listed Files and Settings.
Settings obtained an Android task and a compositor display. This test covers
the bundled application. Third-party APKs and Google services were outside
the test.
