#!/usr/bin/env python3
# Types Apple declares @frozen and ours does not.  A program built against Apple's SwiftUI passes a frozen value
# field by field and lays it out itself; without @frozen (we build with library evolution) ours takes a pointer, and
# the call crashes.
#
#   frozen-check.py INTERFACE ... -- SOURCE-DIR ...
#
# INTERFACE: Apple's *.swiftinterface files (from the SDK on a Mac).  Prints name and source file, counts at the end.
import os
import re
import sys

APPLE = re.compile(r'@frozen\b[^\n]*?\b(struct|enum)\s+(\w+)')
OURS = re.compile(r'\bpublic\s+(?:indirect\s+)?(struct|enum)\s+(\w+)')


def attributes(lines, i):
    """The line of a declaration with the attribute and comment lines above it."""
    j = i
    while j > 0 and lines[j - 1].lstrip().startswith(('@', '//')):
        j -= 1
    return '\n'.join(line for line in lines[j:i + 1] if not line.lstrip().startswith('//'))


def main():
    split = sys.argv.index('--')
    frozen = set()
    for path in sys.argv[1:split]:
        with open(path) as f:
            frozen.update(m.group(2) for m in APPLE.finditer(f.read()))
    count = 0
    for folder in sys.argv[split + 1:]:
        for root, _, files in os.walk(folder):
            for name in sorted(files):
                if not name.endswith('.swift'):
                    continue
                path = os.path.join(root, name)
                with open(path) as f:
                    text = f.read()
                lines = text.split('\n')
                for i, line in enumerate(lines):
                    m = OURS.search(line)
                    if m and not line.lstrip().startswith('//') and m.group(2) in frozen \
                            and '@frozen' not in attributes(lines, i):
                        print(f'{m.group(2)}\t{path}:{i + 1}')
                        count += 1
    print(f'apple frozen types: {len(frozen)}; ours declared without @frozen: {count}', file=sys.stderr)


if __name__ == '__main__':
    main()
