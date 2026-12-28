#!/usr/bin/env python3
"""Compare two dumps of tests/probe (Apple SwiftUI vs ours): layout trace, image size, pixels.
usage: probe-diff.py apple.txt ours.txt [--strict]   exit 0 = identical (or not strict), 1 = differs (strict), 2 = a side has no image."""
import sys

def load(path):
    d = {"impl": None, "images": [], "scenes": {}}
    cur = None
    for line in open(path):
        line = line.rstrip("\n")
        if line.startswith("IMPL "): d["impl"] = line[5:]
        elif line.startswith("IMAGE "): d["images"].append(line[6:])
        elif line.startswith("TYPE "): d["types"] = line[5:]
        elif line.startswith("SCENE "):
            cur = d["scenes"].setdefault(line[6:], {"layout": set(), "size": None, "viewsize": None, "rows": [], "result": None})
        elif cur is None: continue
        elif line.startswith("LAYOUT "): cur["layout"].add(line[7:])
        elif line.startswith("VIEWSIZE "): cur["viewsize"] = line[9:]
        elif line.startswith("SIZE "): cur["size"] = tuple(map(int, line[5:].split()))
        elif line.startswith("ROW "): cur["rows"].append([tuple(int(p[i:i+2], 16) for i in (0, 2, 4, 6)) for p in line[4:].split()])
        elif line.startswith("RESULT "): cur["result"] = line[7:]
    return d

def compare(name, a, b):
    print(f"--- scene {name}")
    diffs = 0
    only_a, only_b = sorted(a["layout"] - b["layout"]), sorted(b["layout"] - a["layout"])
    print(f"  layout trace: {len(a['layout'])} lines in A, {len(b['layout'])} in B, {len(a['layout'] & b['layout'])} common")
    for l in only_a: print("    only A:", l)
    for l in only_b: print("    only B:", l)
    diffs += len(only_a) + len(only_b)
    print(f"  view size: A {a['viewsize']}  B {b['viewsize']}", "(same)" if a["viewsize"] == b["viewsize"] else "(DIFFERENT)")
    diffs += a["viewsize"] != b["viewsize"]
    if a["result"] != "ok" or b["result"] != "ok":
        print(f"  no image: A {a['result']}, B {b['result']}"); return diffs + 1
    print(f"  image size: A {a['size']}  B {b['size']}", "(same)" if a["size"] == b["size"] else "(DIFFERENT)")
    if a["size"] != b["size"]: return diffs + 1
    n = bad = worst = 0
    for ra, rb in zip(a["rows"], b["rows"]):
        for pa, pb in zip(ra, rb):
            n += 1; m = max(abs(x - y) for x, y in zip(pa, pb)); worst = max(worst, m); bad += m > 2
    print(f"  pixels: {n}, differing by more than 2/255: {bad}, worst channel delta: {worst}")
    return diffs + bad

def main():
    args = [x for x in sys.argv[1:] if not x.startswith("--")]
    strict = "--strict" in sys.argv
    a, b = load(args[0]), load(args[1])
    print(f"A = {a['impl']}   B = {b['impl']}")
    print("A types:", a.get("types"), "  B types:", b.get("types"))
    for tag, d in (("A", a), ("B", b)):
        print(f"{tag} loaded:", ", ".join(i.rsplit('/', 1)[-1] for i in d["images"]) or "(none of SwiftUI/AttributeGraph/RenderBox/Compute)")
    total = bad_scenes = 0
    for name in sorted(set(a["scenes"]) | set(b["scenes"])):
        if name not in a["scenes"] or name not in b["scenes"]:
            print(f"--- scene {name}: only on one side"); bad_scenes += 1; continue
        k = compare(name, a["scenes"][name], b["scenes"][name]); total += k; bad_scenes += k > 0
    n = len(set(a["scenes"]) | set(b["scenes"]))
    print(f"SUMMARY: {n - bad_scenes} of {n} scenes identical, {total} differences")
    return 1 if (total and strict) else 0

sys.exit(main())
