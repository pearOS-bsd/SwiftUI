# Read a copy of the Mac's x86_64h dyld shared cache (never committed).  DSC=<directory with the cache files>.
import glob, mmap, os, struct, re
base = os.path.join(os.environ.get('DSC', os.path.expanduser('~/.pear/dsc')), 'dyld_shared_cache_x86_64h')
maps = []
for f in [base] + sorted(glob.glob(base + '.0*')):
    fh = open(f, 'rb'); m = mmap.mmap(fh.fileno(), 0, access=mmap.ACCESS_READ)
    mo, mc = struct.unpack_from('<II', m, 16)
    for i in range(mc):
        a, s, o = struct.unpack_from('<QQQ', m, mo + 32 * i); maps.append((a, s, o, m))
def at(a):
    for va, s, o, m in maps:
        if va <= a < va + s: return m, o + a - va
    raise KeyError(hex(a))
def rd(a, n):
    m, o = at(a); return m[o:o+n]
def cstr(m, o): return m[o:m.find(b'\0', o)].decode('latin1')
def images():
    """(path, [dependencies], [(sectname, start, end)], [(segment start, end)]) of every image"""
    m = maps[0][3]
    io, ic = struct.unpack_from('<II', m, 0x1c0)
    if not ic: io, ic = struct.unpack_from('<II', m, 24)
    for i in range(ic):
        addr, _, _, po, _ = struct.unpack_from('<QQQII', m, io + 32 * i)
        h, o = at(addr); p = o + 32; deps = []; secs = []; segs = []
        for c in range(struct.unpack_from('<I', h, o + 16)[0]):
            cmd, sz = struct.unpack_from('<II', h, p)
            if cmd in (0xc, 0x80000018, 0x8000001f, 0x80000023, 0x20):
                deps.append(cstr(h, p + struct.unpack_from('<I', h, p + 8)[0]))
            elif cmd == 0x19 and h[p+8:p+18] != b'__LINKEDIT':
                va, vs = struct.unpack_from('<QQ', h, p + 24); segs.append((va, va + vs))
                for k in range(struct.unpack_from('<I', h, p + 64)[0]):
                    q = p + 72 + 80 * k
                    sa, ss = struct.unpack_from('<QQ', h, q + 32)
                    secs.append((h[q:q+16].split(b'\0')[0].decode(), sa, sa + ss))
            p += sz
        yield cstr(m, po), deps, secs, segs
def patches(files=('patches.txt', 'patchesui.txt')):
    """(name -> address of the export, address of a patched slot -> name) from `ipsw dyld patches -i IMAGE` output"""
    where = {}; slot = {}
    for f in files:
        sym = None
        for l in open(f):
            g = re.match(r'0x([0-9a-f]+): (\S+)', l)
            if g: sym = g.group(2); where[sym] = int(g.group(1), 16); continue
            g = re.match(r'\s+0x([0-9a-f]+): (.*)', l)
            if g and sym and 'weak_import' not in g.group(2): slot[int(g.group(1), 16)] = sym
    return where, slot
