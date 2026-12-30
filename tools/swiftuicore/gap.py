# usage: python3 gap.py OURS-BINARY : which names the shared cache's images take from SwiftUICore/SwiftUI that ours lacks.
# Needs patches.txt/patchesui.txt (ipsw dyld patches) in the current directory.  Writes need.json (image -> names) and
# gap.json (name -> [code|data, section, client images]).  Needs numpy.
import bisect, json, struct, sys
import numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from dscread import *

def defined(f):
    d = open(f, 'rb').read(); p = 32
    for c in range(struct.unpack_from('<I', d, 16)[0]):
        cmd, sz = struct.unpack_from('<II', d, p)
        if cmd == 2: so, n, st, ss = struct.unpack_from('<IIII', d, p + 8)
        p += sz
    out = set()
    for k in range(n):
        sx, t = struct.unpack_from('<IB', d, so + 16 * k)
        if t & 1 and t & 0xe: out.add(cstr(d, st + sx))
    return out

ours = defined(sys.argv[1])
where, slot = patches()
imgs = list(images())
segs = sorted((s, e, p) for p, _, _, sg in imgs for s, e in sg)
secs = sorted((s, e, n) for _, _, sc, _ in imgs for n, s, e in sc)
starts = [s[0] for s in segs]; cstarts = [s[0] for s in secs]

def owner(a, l, st):
    i = bisect.bisect_right(st, a) - 1
    return l[i][2] if i >= 0 and a < l[i][1] else '?'

slots = np.array(sorted(slot), dtype=np.int64)
F = '/System/Library/Frameworks/'
own = {F + x + '.framework/Versions/A/' + x for x in ('SwiftUI', 'SwiftUICore')}
need = {}
# a slot inside an image belongs to it (GOT, data); the others are the cache's shared GOT, found from the code
for a, v in slot.items():
    o = owner(a, segs, starts)
    if o != '?': need.setdefault(o, set()).add(v)
for path, deps, _, sg in imgs:
    if not own & set(deps): continue
    for s, e in sg:
        h, o = at(s); buf = h[o:o+(e-s)]
        for sh in range(4):
            a = np.frombuffer(buf, dtype='<i4', offset=sh, count=(len(buf)-sh)//4).astype(np.int64)
            pos = s + sh + 4 * np.arange(len(a), dtype=np.int64)
            for t in (pos + 4 + a, pos + (a & ~1)):
                i = np.searchsorted(slots, t); i[i == len(slots)] = 0
                for x in np.unique(t[slots[i] == t]): need.setdefault(path, set()).add(slot[int(x)])
for p in own: need.pop(p, None)
json.dump({p: sorted(v) for p, v in need.items()}, open('need.json', 'w'))
gap = {}
for p, v in need.items():
    for s in v - ours:
        sec = owner(where[s], secs, cstarts)
        gap.setdefault(s, ['code' if sec in ('__text', '__stubs', '__objc_stubs') else 'data', sec, []])[2].append(p.split('/')[-1])
json.dump(gap, open('gap.json', 'w'))
ak = {s for s, v in gap.items() if set(v[2]) & {'AppKit', 'DesignLibrary'}}
print('ours exports', len(ours), 'missing', len(gap), 'code', sum(v[0] == 'code' for v in gap.values()))
for x in ('AppKit', 'DesignLibrary', 'JetUI'): print(x, 'missing', sum(x in v[2] for v in gap.values()))
print('AppKit+DesignLibrary', len(ak))
