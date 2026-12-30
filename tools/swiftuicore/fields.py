# usage: python3 fields.py SYMBOL-OF-A-NOMINAL-TYPE-DESCRIPTOR(...Mn)=ADDRESS... : field / case names, in declaration
# order, from the reflection metadata of the cache.  The address may come from patches.txt (then give the symbol alone).
import struct, sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from dscread import *

def rel(a): return a + struct.unpack('<i', rd(a, 4))[0]
def name(a): return rd(a, 200).split(b'\0')[0].decode('latin1')

for arg in sys.argv[1:]:
    s, _, a = arg.partition('=')
    d = int(a, 16) if a else patches()[0][s]
    fd = rel(d + 16)
    _, _, kind, size, n = struct.unpack('<iiHHI', rd(fd, 16))
    out = []
    for i in range(n):
        r = fd + 16 + i * size
        out.append(name(rel(r + 8)) + ('(payload)' if struct.unpack('<i', rd(r + 4, 4))[0] else ''))
    print(s, kind, out)
