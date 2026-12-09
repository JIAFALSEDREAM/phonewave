#!/usr/bin/env python3
"""Stage the selected modules and their dependencies from a kernel object tree."""

import os
from pathlib import Path
import subprocess
import sys

BOARD_MODULES = """
mt6359-auxadc thermal-generic-adc nu2115_charger mtk-pmic-keys mt6779-keypad mm8013
leds-sgm37604a led_bl tps65132-regulator phy-mtk-mipi-dsi-drv panel-novatek-nt36532
mediatek-dpu nt36536_ts mt6363-regulator mt7921e snd-soc-mt6368 snd-soc-aw88395
snd-soc-mt6897-afe mt6897-mt6368 uhid uinput rfcomm bnep btmtkbeif mediatek-cpufreq-hw
lvts_thermal panthor tcpci_mt6375 mt6375-charger mtk-smi mtk_iommu mtk-dvfsrc
mt6897-vcp mt6897-vdec snd-usb-audio zsmalloc zram
"""


def module_name(name):
    return name.replace("-", "_")


def main(build, dest, extra):
    paths = [(build / entry).with_suffix(".ko")
             for entry in (build / "modules.order").read_text().splitlines()]
    modules = {}
    for path in paths:
        modules.setdefault(module_name(path.stem), []).append(path)

    (dest / "kernel").mkdir(parents=True)
    strip = os.environ.get("LLVM_STRIP", "llvm-strip-19")
    staged = set()

    def stage(name):
        name = module_name(name)
        if name in staged:
            return
        matches = modules.get(name, [])
        if len(matches) != 1:
            sys.exit(f"Expected one built module named {name}, found {len(matches)}")
        source, = matches
        depends = subprocess.check_output(["modinfo", "-F", "depends", source], text=True)
        for dependency in filter(None, depends.strip().split(",")):
            stage(dependency)
        target = dest / "kernel" / source.name
        subprocess.run([strip, "--strip-debug", source, "-o", target], check=True)
        target.chmod(0o644)
        staged.add(name)

    for name in [*BOARD_MODULES.split(), *extra]:
        stage(name)

    (dest / "modules.order").write_text("".join(
        f"kernel/{path.name}\n" for path in paths if module_name(path.stem) in staged
    ))


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3:])
