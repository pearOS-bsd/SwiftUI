# usage: python3 -I gen.py gap.json > trap.s : a definition for every name ours lacks, for finding which of them a program
# really uses.  A code name writes "PEARMISSING <name>" to stderr and returns zeros, a data name is 512 zero bytes.
import json, sys
gap = json.load(open(sys.argv[1]))
code = sorted(s for s, v in gap.items() if v[0] == 'code')
data = sorted(s for s, v in gap.items() if v[0] != 'code')
print('.section __TEXT,__text,regular,pure_instructions')
# what the caller gets: a type metadata accessor gives () so that the runtime has a type
def result(s):
    if s.endswith('Ma'): return 'movq _$sytN@GOTPCREL(%rip),%rax'
    return 'xorl %eax,%eax'
for i, s in enumerate(code):
    print('.globl "%s"\n.p2align 4\n"%s":\n\tpushq %%rbp\n\tmovq %%rsp,%%rbp\n\tleaq Ln%d(%%rip),%%rdi\n\tcallq _pear_missing\n\t%s\n\txorl %%edx,%%edx\n\txorl %%ecx,%%ecx\n\tpopq %%rbp\n\tretq' % (s, s, i, result(s)))
print('.section __TEXT,__cstring,cstring_literals')
for i, s in enumerate(code):
    print('Ln%d: .asciz "%s"' % (i, s))
print('.section __DATA,__data')
for s in data:
    print('.globl "%s"\n.p2align 4\n"%s":\n\t.space 512' % (s, s))
