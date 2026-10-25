"""Add function entry points the loader's OPD-bounded ranges swallowed.

Each entry address that falls inside an existing [start,end) range splits it: the
old range ends at the new address and a new range runs to the old end, inheriting
toc. Idempotent. Entries come from "[ppu] unresolved indirect call -> 0x..." logs.
usage: python -I split_functions.py <functions.json> <hex addr> [...]"""
import json, sys

path = sys.argv[1]
funcs = json.load(open(path))
for h in sys.argv[2:]:
    a = int(h, 16)
    if any(int(f["start"], 16) == a for f in funcs):
        print(f"0x{a:X}: already an entry")
        continue
    for f in funcs:
        s, e = int(f["start"], 16), int(f["end"], 16)
        if s < a < e:
            f["end"] = hex(a)
            funcs.append({"start": hex(a), "end": hex(e), "toc": f["toc"]})
            print(f"0x{a:X}: split 0x{s:X}..0x{e:X}")
            break
    else:
        print(f"0x{a:X}: not inside any range")
funcs.sort(key=lambda f: int(f["start"], 16))
json.dump(funcs, open(path, "w"), indent=1)
