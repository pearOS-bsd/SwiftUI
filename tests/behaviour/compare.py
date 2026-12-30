#!/usr/bin/env python3
"""Compare the outputs of tests/behaviour: compare.py apple-dir ours-dir apple.txt ours.txt
Prints per case the sizes and, per image kind, the share of pixels that differ by more than 8/255."""
import os
import sys


def sizes(path):
    out = {}
    for line in open(path, errors="replace"):
        p = line.split()
        if len(p) == 4 and p[1] == "size":
            out[p[0]] = (float(p[2]), float(p[3]))
    return out


def pixels(path):
    if not os.path.exists(path):
        return None
    head, data = open(path, "rb").read().split(b"\n", 1)
    w, h = map(int, head.split())
    return w, h, data


def diff(a, b):
    if a is None and b is None:
        return "-"
    if a is None or b is None:
        return "MISSING" if b is None else "EXTRA"
    if a[:2] != b[:2]:
        return "SIZE %dx%d/%dx%d" % (a[0], a[1], b[0], b[1])
    x, y = a[2], b[2]
    n = a[0] * a[1]
    bad = sum(1 for i in range(0, 4 * n, 4) if any(abs(x[i + c] - y[i + c]) > 8 for c in range(4)))
    return "%.1f%%" % (100.0 * bad / n)


def main():
    ad, bd, at, bt = sys.argv[1:5]
    a, b = sizes(at), sizes(bt)
    for name, size in a.items():
        ours = b.get(name)
        s = "same size" if size == ours else "SIZE apple %g %g ours %s" % (size[0], size[1], "%g %g" % ours if ours else "none")
        w = diff(pixels("%s/window-%s.rgba" % (ad, name)), pixels("%s/window-%s.rgba" % (bd, name)))
        r = diff(pixels("%s/renderer-%s.rgba" % (ad, name)), pixels("%s/renderer-%s.rgba" % (bd, name)))
        print("%-18s window %-14s renderer %-14s %s" % (name, w, r, s))


main()
