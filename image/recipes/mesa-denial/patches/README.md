# Mesa patches

Patches for GPUs that Mesa main does not run right yet. The recipe applies
the ones `_patches` in `../PKGBUILD` lists, in that order. To change the set,
edit the list, raise `pkgrel` and run `image/pack mesa-denial`.

- `turnip-no-BV-pipe-on-the-Adreno-722.patch`: the A722 has no BV pipe, so
  Turnip keeps concurrent binning off and registers no BV bin preamble on it.
  Before, the BV amble replaced the BR one, and a render pass resumed after
  preemption ran without its CCU setup for GMEM: CCU write faults at IOVA 0x0
  to 0x1240 and corrupted tiles in GPUI apps. Main at 98a55f45 still
  glitches on the Edge 70 without it (2026-11-04).
- `panfrost-add-the-Mali-G78.patch`: the Pixel 6's GPU (product ID 0x9202)
  is not in panfrost's model table at 98a55f45, which has its smaller
  sibling, the G68. One entry with the G68's values.
- `panvk-add-Valhall-v9-JM-support.patch`: enables PanVK on Valhall v9 Job
  Manager GPUs (Mali-G57, G68, G77, G78) used by the Nord CE 2 (ivan) and
  Pixel 6 (oriole), pairing Valhall descriptors, ISA, and IDVS
  MALLOC_VERTEX_JOB with the panfrost JM submission backend.

- `nir-bound-copy-prop-var-buckets.patch` bounds the NIR copy propagation
  cache for large arrays. On the Mali-G615, the Vulkan CTS large
  specialization-constant test otherwise spends minutes comparing dereferences.

- `nir-bound-dead-write-tracking.patch` bounds the worklist used by NIR dead
  write elimination on the same path. Eviction discards only bookkeeping.

- `panvk-g615-fix-mirrored-repeat-nearest.patch` corrects offsets that cross
  an odd number of mirrored periods on Mali-G615, including gather and
  samples that select the nearest mip level.

- `panvk-g615-add-single-mip-sampler.patch` reserves a private sampler
  descriptor for selecting a single mip during linear mip filtering.

- `panvk-g615-fix-mirrored-repeat-linear.patch` samples both mip levels when
  their mirror directions differ. It uses the native gradients and the
  hardware blend weights, including the narrower blend interval used
  with anisotropic filtering.

- `panvk-g615-respect-image-view-min-lod.patch` uses Vulkan's integer
  image-view minimum LOD alternative on the G615 and accounts for that
  minimum when computing the mirror phase.

- `panvk-g615-fix-implicit-compute-mip-offset.patch` applies the trilinear
  correction to implicit LOD sampling in compute derivative groups.

- `panvk-enable-mt6897-g615.patch` enables Vulkan enumeration by default
  for the MT6897 Mali-G615 MC6 r1p3 tested on TB375FC. Other v11 GPUs
  still need explicit opt-in. The non-conformance warning and zero
  conformance version remain in place.

- `vulkan-wsi-wayland-fix-fifo-commit-clock.patch` sends automatic FIFO
  deadlines in the compositor's clock domain. This restores normal frame
  pacing on Weston when it advertises CLOCK_MONOTONIC_RAW.

- `vulkan-wsi-wayland-fix-present-wait2-forward-progress.patch` makes
  `vkWaitForPresent2KHR` use the `vkWaitForPresentKHR` implementation. Both
  are only exposed with presentation feedback, and the shared implementation
  unblocks a wait for the last queued present when the surface is occluded or
  otherwise not presented. Without it, a wait on the second of two swapchains
  in the headless Weston kiosk session times out.

- `panvk-nir-licr-dowhile-trap.patch` adds a NIR loop invariant condition
  removal pass and enables LICM/LICR for PanVK vertex shaders. Valhall IDVS
  may spawn vertex invocations for non-existing vertices; if such an
  invocation reads a zero vertex attribute, the dynamic do-while trap test can
  loop forever. An invariant sole loop terminator is forced to its terminating
  value so the extra invocation finishes instead of hanging the GPU. The
  condition check also rejects direct `load_deref` conditions whose variable
  is written inside the loop (even when LICM hoists the dereference) and
  loop-varying dereference chains, so loop-carried conditions are preserved.

## Chasing GPU faults

A devcoredump watcher keeps every fault, not just the first:

    systemd-run --unit gpu-capture sh -c 'while :; do
      for d in /sys/class/devcoredump/devcd*; do [ -e "$d/data" ] || continue
        cat "$d/data" > /var/tmp/gpu-capture/devcd-$(date +%H%M%S).txt
        echo 1 > "$d/data"; done; sleep 0.3; done'

The msm tracepoints show who preempted whom, and when, next to each submit:

    T=/sys/kernel/tracing
    echo 1 > $T/events/drm_msm_gpu/msm_gpu_preemption_trigger/enable
    echo 1 > $T/events/drm_msm_gpu/msm_gpu_submit/enable
    echo 8192 > $T/buffer_size_kb; echo 1 > $T/tracing_on

Capture an app's submits with `FD_RD_DUMP=enable FD_RD_DUMP_PATH=DIR`. Each
submit becomes one .rd file. Don't use `FD_RD_DUMP=full`: it waits on every
submit, so preemption never happens and the bug goes away.

The freedreno tools come from the same Mesa source, built with
`-Dtools=freedreno -Dfreedreno-kmds=msm -Dgallium-drivers= -Dvulkan-drivers=
-Dplatforms= -Dglx=disabled -Degl=disabled -Dgbm=disabled -Dllvm=disabled`
and `debug/replay-overlap-and-preempt.patch` applied. Plain `replay` waits on
every submit too. With the patch, two replays on different priorities preempt
each other, the way the compositor (ring 0) preempts Turnip (ring 2):

    FD_REPLAY_PRIO=2 FD_REPLAY_REPEAT=20 replay app.rd &
    FD_REPLAY_PRIO=0 FD_REPLAY_REPEAT=20 FD_REPLAY_GAP_US=500 replay other.rd

Keep repeat counts small. A GPU stuck in hangcheck recovery blocks a software
reboot, and the phone then needs a hard reboot. `crashdec` reads the saved
dumps once their revision line names the GPU.
