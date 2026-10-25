"""Rename lifted functions that the port replaces with a native implementation.

The port defines the original symbol itself (port/pain_coro.cpp); the lifted body
stays in the tree as <name>_lifted for reference. Idempotent.
usage: python -I postlift.py <recompiled_dir> func_XXXXXXXX [...]"""
import glob, os, re, sys

rdir, names = sys.argv[1], sys.argv[2:]
for path in glob.glob(os.path.join(rdir, "ppu_recomp_[0-9]*.cpp")):
    src = open(path, encoding="utf-8", errors="surrogateescape").read()
    new = src
    for n in names:
        new = re.sub(rf"^void {n}\(ppu_context\* ctx\) \{{", f"void {n}_lifted(ppu_context* ctx) {{",
                     new, flags=re.M)
    if new != src:
        open(path, "w", encoding="utf-8", errors="surrogateescape").write(new)
        print(f"patched {os.path.basename(path)}")
