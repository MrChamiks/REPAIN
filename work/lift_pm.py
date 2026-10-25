"""Lift a raw SPURS policy module (dumped by SPU_DUMP_MISS) for the PAIN port.

A policy module is loaded at LS 0xA00 and entered there
(see runtime/spu/spu_workload.h, spu_run_policy_module).
usage: python -I lift_pm.py <ps3recomp> <pm.bin> <out_dir> <symbol_prefix>
"""
import os, subprocess, sys

ps3recomp, pm_path, out_dir, prefix = sys.argv[1:5]
tools = os.path.join(ps3recomp, "tools")
sys.path.insert(0, tools)
from wrap_spu_elf import wrap  # noqa: E402

BASE = 0xA00
raw = open(pm_path, "rb").read()
os.makedirs(out_dir, exist_ok=True)
tmp_elf = os.path.join(out_dir, "_pm.elf")
with open(tmp_elf, "wb") as f:
    f.write(wrap(raw, base=BASE, entry=BASE))

cmd = [sys.executable, os.path.join(tools, "spu_lifter.py"),
       "--auto-functions", tmp_elf, "--base", hex(BASE),
       "--symbol-prefix", prefix, "-o", out_dir,
       "--source-name", "spu_recomp.c", "--header-name", "spu_recomp.h",
       "--report", os.path.join(out_dir, "report.txt")]
sys.exit(subprocess.run(cmd).returncode)
