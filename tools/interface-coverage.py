#!/usr/bin/env python3
# SPDX-License-Identifier: BSD-2-Clause
"""Declarations of a reference .swiftinterface that a candidate .swiftinterface also declares.

usage: interface-coverage.py --ref A.swiftinterface [--ref B ...] --cand C.swiftinterface [--cand D ...]
       [--imports SYMBOLS.txt] [--missing OUT.txt]

Files of one side are merged and module qualifiers are dropped, so SwiftUI + SwiftUICore count as one.
Only public API is counted: declarations unavailable on macOS, and names starting with "_", are left out
(the second group is reported separately).  A match is by owner, kind, name and argument labels ("name")
or also by the whole normalised declaration ("signature").  Stubs with a matching declaration count as
covered: this measures the surface, not the behaviour.
"""
import argparse, collections, re, sys

TYPE_KINDS = ('struct', 'class', 'enum', 'protocol', 'actor')
MODULES = r'\b(?:SwiftUIKernel|SwiftUICore|SwiftUI|Swift)\.'
DECL = re.compile(r'(?<![\w.`])(struct|class|enum|protocol|actor|extension|func|var|let|subscript|init|typealias|'
                  r'associatedtype|case|deinit|macro|precedencegroup|operator)(?![\w`:])')


def strip_attributes(line):
    """Remove leading @attr / @attr(...) words; return (attributes, rest)."""
    attrs = []
    s = line.strip()
    while s.startswith('@') or s.startswith('nonisolated(') :
        i = 1
        while i < len(s) and (s[i].isalnum() or s[i] in '_.'):
            i += 1
        if i < len(s) and s[i] == '(':
            depth = 0
            while i < len(s):
                depth += {'(': 1, ')': -1}.get(s[i], 0)
                i += 1
                if depth == 0:
                    break
        attrs.append(s[:i])
        s = s[i:].lstrip()
    return attrs, s


def unavailable_on_mac(attrs):
    for a in attrs:
        if not a.startswith('@available('):
            continue
        body = a[len('@available('):-1]
        parts = [p.strip() for p in body.split(',')]
        if parts[0] in ('macOS', 'OSX', '*') and ('unavailable' in parts or any(p.startswith('obsoleted') for p in parts)):
            return True
    return False


def split_top(s, sep=','):
    out, depth, cur = [], 0, ''
    prev = ''
    for c in s:
        if c in '([<{':
            depth += 1
        elif c in ')]}' or (c == '>' and prev != '-'):
            depth -= 1
        if c == sep and depth == 0:
            out.append(cur)
            cur = ''
        else:
            cur += c
        prev = c
    out.append(cur)
    return [x.strip() for x in out if x.strip()]


def labels(rest):
    """rest starts at the parameter list; return "a:b:"."""
    start = rest.find('(')
    depth = 0
    for i in range(start, len(rest)):
        depth += {'(': 1, ')': -1}.get(rest[i], 0)
        if depth == 0:
            break
    res = ''
    for p in split_top(rest[start + 1:i]):
        _, p = strip_attributes(p)
        head = p.split(':', 1)[0].split()
        res += (head[0] if head else '_') + ':'
    return res


def owner_name(s):
    s = re.sub(MODULES, '', s)
    return re.sub(r'<.*', '', s).strip()


def parse(path, decls):
    """decls: {(owner, kind, name): set(signatures)}"""
    stack = []  # (kind, owner, hidden, extension_public)
    pending = []  # attributes on their own lines
    for raw in open(path, encoding='utf-8'):
        line = raw.split('//')[0] if raw.lstrip().startswith('//') else raw
        line = re.sub(r'"(?:[^"\\]|\\.)*"', '""', line).strip()
        if not line or line.startswith('#'):
            continue
        opens, closes = line.count('{'), line.count('}')
        attrs, s = strip_attributes(line)
        attrs = pending + attrs
        if not s:
            pending = attrs
            continue
        pending = []
        top = stack[-1] if stack else ('file', '', False, False)
        in_body = top[0] == 'body'
        m = None if in_body else DECL.search(s)
        pushed = None
        if m and not s.startswith(('get', 'set', '}', 'import ')):
            kind = m.group(1)
            modifiers = s[:m.start()].split()
            if kind == 'class' and re.match(r'class\s+(func|var|subscript)\b', s[m.start():]):
                m = DECL.search(s, m.end())
                kind = m.group(1)
            rest = s[m.end():].strip()
            hidden = top[2] or unavailable_on_mac(attrs)
            public = (any(w in ('public', 'open') for w in modifiers) or top[0] == 'protocol'
                      or (kind == 'case' and top[0] == 'enum') or kind in ('extension', 'macro')
                      or (top[0] == 'extension' and top[3]))
            if any(w in ('internal', 'private', 'fileprivate', 'package') for w in modifiers):
                public = False
            owner = top[1]
            if kind == 'extension':
                head = rest.split('{')[0].split(' where ')[0]
                name, _, protos = head.partition(':')
                name = owner_name(name)
                if not hidden:
                    for p in split_top(protos):
                        decls[(name, 'conformance', owner_name(p))].add('')
                pushed = ('extension', name, hidden, 'public' in modifiers)
            elif kind in TYPE_KINDS:
                name = re.match(r'[`\w]+', rest).group(0).strip('`')
                full = f'{owner}.{name}' if owner else name
                pushed = (kind if kind == 'protocol' or kind == 'enum' else 'type', full, hidden or not public, False)
                if public and not hidden:
                    decls[(owner, kind, name)].add('')
                    head = rest.split('{')[0].split(' where ')[0]
                    if ':' in head:
                        for p in split_top(head.split(':', 1)[1]):
                            decls[(full, 'conformance', owner_name(p))].add('')
            elif public and not hidden:
                body = rest.split(' {')[0]
                sig = re.sub(MODULES, '', f'{kind} {body}')
                sig = re.sub(r'\s+', ' ', sig)
                if 'static' in modifiers or 'class' in modifiers:
                    sig = 'static ' + sig
                if kind in ('init', 'subscript'):
                    name = kind + '(' + labels(rest) + ')'
                elif kind == 'func':
                    name = re.split(r'[(<]', rest, maxsplit=1)[0].strip().strip('`')
                    # skip a generic parameter list before the parameters
                    after, depth = rest[len(re.split(r'[(<]', rest, maxsplit=1)[0]):], 0
                    if after.startswith('<'):
                        prev = ''
                        for i, c in enumerate(after):
                            if c == '<':
                                depth += 1
                            elif c == '>' and prev != '-':
                                depth -= 1
                            prev = c
                            if depth == 0:
                                after = after[i + 1:]
                                break
                    name += '(' + labels(after) + ')'
                elif kind == 'case':
                    for c in split_top(rest):
                        decls[(owner, 'case', re.match(r'[`\w]+', c).group(0).strip('`'))].add(sig)
                    name = None
                else:
                    nm = re.match(r'[`\w]+', rest)
                    name = nm.group(0).strip('`') if nm else rest.split(' ')[0]  # operators
                if name:
                    decls[(owner, kind, name)].add(sig)
        # braces
        net = opens - closes
        if net > 0:
            stack.append(pushed or ('body', top[1], top[2], False))
            for _ in range(net - 1):
                stack.append(('body', top[1], top[2], False))
        else:
            for _ in range(-net):
                if stack:
                    stack.pop()
    if stack:
        print(f'warning: {path}: unbalanced braces ({len(stack)})', file=sys.stderr)


def underscored(key):
    owner, _, name = key
    return any(p.startswith('_') for p in owner.split('.') if p) or (name.startswith('_') and not name.startswith('_:'))


def group(kind):
    if kind in TYPE_KINDS:
        return 'types'
    return {'func': 'methods', 'init': 'initialisers', 'var': 'properties', 'let': 'properties',
            'subscript': 'subscripts', 'conformance': 'conformances', 'case': 'enum cases'}.get(kind, 'other')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--ref', action='append', required=True)
    ap.add_argument('--cand', action='append', required=True)
    ap.add_argument('--missing')
    ap.add_argument('--names', help='file of type names to report one by one')
    a = ap.parse_args()
    ref, cand = collections.defaultdict(set), collections.defaultdict(set)
    for f in a.ref:
        parse(f, ref)
    for f in a.cand:
        parse(f, cand)

    def norm(sigs):
        return {re.sub(r'\b(public|open|final|@\w+(\([^)]*\))?)\s*', '', x) for x in sigs}

    for title, keys in (('public API', [k for k in ref if not underscored(k)]),
                        ('underscored public API', [k for k in ref if underscored(k)])):
        tot, byname, bysig = collections.Counter(), collections.Counter(), collections.Counter()
        for k in keys:
            g, sigs = group(k[1]), norm(ref[k])
            tot[g] += len(sigs)
            if k in cand:
                byname[g] += len(sigs)
                bysig[g] += len(sigs & norm(cand[k]))
        print(f'\n{title}\n{"kind":14}{"Apple":>8}{"name":>8}{"%":>7}{"signature":>11}{"%":>7}')
        for g in sorted(tot, key=tot.get, reverse=True) + ['all']:
            t, n, s = ((sum(tot.values()), sum(byname.values()), sum(bysig.values())) if g == 'all'
                       else (tot[g], byname[g], bysig[g]))
            print(f'{g:14}{t:8}{n:8}{100 * n / max(t, 1):7.1f}{s:11}{100 * s / max(t, 1):7.1f}')

    if a.names:
        print(f'\n{"type":40}{"members":>8}{"found":>7}')
        for t in open(a.names).read().split():
            keys = [k for k in ref if k[0] == t and not underscored(k)]
            declared = any(k[2] == t and k[1] in TYPE_KINDS and not k[0] for k in cand)
            print(f'{t:40}{len(keys):8}{sum(k in cand for k in keys):7}{"" if declared else "  TYPE MISSING"}')
    if a.missing:
        with open(a.missing, 'w') as f:
            for k in sorted(ref):
                if k not in cand and not underscored(k):
                    f.write('\t'.join(k) + '\n')


if __name__ == '__main__':
    main()
