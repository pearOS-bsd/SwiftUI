#!/usr/bin/env python3
# SPDX-License-Identifier: BSD-2-Clause
"""How many function bodies of a source tree are real, and how many are stubs.

usage: stub-count.py DIR...   (Swift, C, C++, Objective-C sources; tests and Checkouts are skipped)

A body is "trap" if it only calls an unimplemented / unreachable / fatalError function, "warning" if it
logs an unimplemented warning (and maybe returns a default), "empty" if it has no statement, "default" if
it only returns a constant (nil, false, 0, [] ...), else "real".  This is a text heuristic: empty and
default bodies can be correct code, and a "real" body can still do only part of what Apple's does.
"""
import collections, os, re, sys

TRAP = re.compile(r'^(?:return\s+)?\w*(?:UnimplementedFailure|UnreachableCode|UnreachableError|_unimplemented_failure|'
                  r'fatalError|preconditionFailure|assertionFailure|abort|_unimplemented)\w*\s*\(')
WARN = re.compile(r'\w*(?:UnimplementedWarning|_unimplemented_log|_unimplemented_warning)\w*\s*\(')
CONST = re.compile(r'^(?:return\s+)?(?:nil|NULL|nullptr|false|true|NO|YES|0|0\.0|\.zero|\[\]|\[:\]|""|\{\s*\}|self|\.init\(\))?;?$')
EXT = ('.swift', '.c', '.cpp', '.cc', '.m', '.mm')
NOTFUNC = {'if', 'for', 'while', 'switch', 'guard', 'catch', 'else', 'do', 'return', 'synchronized'}


def clean(text):
    """Remove comments and string contents, keeping braces balanced."""
    return re.sub(r'//[^\n]*|/\*.*?\*/|"""(?:.|\n)*?"""|"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\'',
                  lambda m: '""' if m.group(0)[0] in '"\'' else ' ', text, flags=re.S)


def bodies(text, swift):
    """Yield the text of each outermost function body."""
    stack, last = [], 0
    for m in re.finditer(r'[{};]', text):
        c, i = m.group(0), m.start()
        if c == '{':
            head = text[last:i].strip()
            if swift:
                is_func = bool(re.search(r'(?<![\w.`])(func\s+[\w`<>=!+\-*/|&^~?%.]+|init[?!]?\s*[(<]|subscript\s*[(<]|deinit\b)', head)) \
                    or bool(re.search(r'(?<![\w.])var\s+`?\w+`?\s*:[^=]*$', head))
            else:
                first = re.match(r'[\w~:]*', head.split('\n')[-1].strip()).group(0)
                is_func = (head.startswith(('-', '+')) or bool(re.search(r'\)\s*(const|noexcept|override|final|\s)*$', head))
                           or bool(re.search(r'(^|\n)\s*[-+]\s*\(', head))) and first not in NOTFUNC
            stack.append((is_func, i + 1))
        elif c == '}':
            if stack:
                is_func, start = stack.pop()
                if is_func and not any(f for f, _ in stack):
                    yield text[start:i]
        last = i + 1


def classify(body, swift):
    b = body.strip()
    if swift:
        b = re.sub(r'^get\s*\{(.*)\}\s*(set\s*(\(\w+\))?\s*\{.*\})?$', r'\1', b, flags=re.S).strip()
    if not b:
        return 'empty'
    if WARN.search(b) and len([x for x in b.splitlines() if x.strip()]) <= 3:
        return 'warning'
    if TRAP.match(b) and len([x for x in b.splitlines() if x.strip()]) <= 3:
        return 'trap'
    if CONST.match(b):
        return 'default'
    return 'real'


def main():
    order = ('real', 'trap', 'warning', 'empty', 'default')
    print(f'{"module":44}{"bodies":>7}' + ''.join(f'{k:>9}' for k in order) + f'{"real %":>8}{"lines":>8}')
    for top in sys.argv[1:]:
        per = collections.defaultdict(collections.Counter)
        lines = collections.Counter()
        for root, dirs, files in os.walk(top):
            dirs[:] = [d for d in dirs if d not in ('Checkouts', 'Tests', '.build')]
            for f in files:
                if not f.endswith(EXT):
                    continue
                rel = os.path.relpath(os.path.join(root, f), top).split(os.sep)
                mod = os.path.basename(top.rstrip('/'))
                if 'Sources' in rel[:-1]:
                    mod += '/' + rel[rel.index('Sources') + 1]
                raw = open(os.path.join(root, f), encoding='utf-8', errors='replace').read()
                lines[mod] += raw.count('\n')
                swift = f.endswith('.swift')
                for body in bodies(clean(raw), swift):
                    per[mod][classify(body, swift)] += 1
        total = collections.Counter()
        for mod in sorted(per):
            total.update(per[mod])
        rows = [(m, per[m], lines[m]) for m in sorted(per)] + [(os.path.basename(top.rstrip('/')) + ' TOTAL', total, sum(lines.values()))]
        for name, c, n in rows:
            t = sum(c.values())
            print(f'{name:44}{t:7}' + ''.join(f'{c[k]:9}' for k in order) + f'{100 * c["real"] / max(t, 1):8.1f}{n:8}')


if __name__ == '__main__':
    main()
