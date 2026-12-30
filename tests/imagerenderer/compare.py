#!/usr/bin/env python3
# Same scenes, image sizes within 2 pixels (text is measured in whole points here, Apple's in pixels), ink boxes within 2 pixels and ink amounts within 12 %.
import re
import sys


def read(path):
    scenes = {}
    for line in open(path):
        name, _, rest = line.partition(': ')
        numbers = [int(n) for n in re.findall(r'\d+', rest)]
        if numbers:
            scenes[name] = numbers
    return scenes


apple, ours = read(sys.argv[1]), read(sys.argv[2])
bad = []
for name, want in apple.items():
    got = ours.get(name)
    if got is None or len(got) != len(want) or any(abs(a - b) > 2 for a, b in zip(want[:2], got[:2])):
        bad.append(name)
        continue
    boxes = all(abs(a - b) <= 2 for a, b in zip(want[2:6], got[2:6]))
    ink = all(abs(a - b) <= max(4, 0.12 * a) for a, b in zip(want[6:], got[6:]))
    if not boxes or not ink:
        bad.append(name)
print('differ: ' + (', '.join(bad) or 'none'))
sys.exit(1 if bad else 0)
