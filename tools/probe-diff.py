#!/usr/bin/env python3
"""Compare two dumps of tests/openswiftui (Apple SwiftUI vs OpenSwiftUI): layout trace, image size, pixels.
usage: probe-diff.py apple.txt ours.txt [--strict]   exit 0 = identical (or not strict), 1 = differs (strict), 2 = a side has no image."""
import sys

def load(path):
    d = {"layout": set(), "size": None, "rows": [], "result": None, "impl": None}
    for line in open(path):
        line = line.rstrip("\n")
        if line.startswith("LAYOUT "): d["layout"].add(line[7:])
        elif line.startswith("SIZE "): d["size"] = tuple(map(int, line[5:].split()))
        elif line.startswith("ROW "): d["rows"].append([tuple(int(p[i:i+2], 16) for i in (0, 2, 4, 6)) for p in line[4:].split()])
        elif line.startswith("RESULT "): d["result"] = line[7:]
        elif line.startswith("IMPL "): d["impl"] = line[5:]
    return d

def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    strict = "--strict" in sys.argv
    a, b = load(args[0]), load(args[1])
    print(f"A = {a['impl']} ({a['result']})   B = {b['impl']} ({b['result']})")
    if a["result"] != "ok" or b["result"] != "ok":
        print("one side produced no image"); return 2
    diffs = 0
    only_a, only_b = sorted(a["layout"] - b["layout"]), sorted(b["layout"] - a["layout"])
    print(f"layout trace: {len(a['layout'])} lines in A, {len(b['layout'])} in B, {len(a['layout'] & b['layout'])} common")
    for l in only_a: print("  only A:", l)
    for l in only_b: print("  only B:", l)
    diffs += len(only_a) + len(only_b)
    print(f"image size: A {a['size']}  B {b['size']}", "(same)" if a["size"] == b["size"] else "(DIFFERENT)")
    if a["size"] != b["size"]: diffs += 1
    else:
        n = bad = worst = 0
        for ra, rb in zip(a["rows"], b["rows"]):
            for pa, pb in zip(ra, rb):
                n += 1; m = max(abs(x - y) for x, y in zip(pa, pb)); worst = max(worst, m); bad += m > 2
        print(f"pixels: {n}, differing by more than 2/255: {bad}, worst channel delta: {worst}")
        diffs += bad
    print("IDENTICAL" if diffs == 0 else f"DIFFERENT ({diffs} differences)")
    return 1 if (diffs and strict) else 0

sys.exit(main())
