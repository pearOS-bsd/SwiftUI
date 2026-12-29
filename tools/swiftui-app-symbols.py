#!/usr/bin/env python3
# Which SwiftUI symbols do the Mac's applications import that our build does not define?  (macOS only)
#
#   swiftui-app-symbols.py --ours DIR_OR_OBJECT ... --out DIR [--apps DIR ...] [--top N]
#
# --ours  object files or folders holding them: the SwiftUI.build and SwiftUIKernel.build folders of a SwiftPM build.
# Imports: `nm -m -u -arch x86_64` of every application's main executable, lines "(from SwiftUI)" / "(from SwiftUICore)".
# Ours:    `nm -gUj` of the objects.
#
# The counts and the names grouped by declaration go to stdout.  --out receives the raw symbol lists, which come from
# Apple's programs: keep them on the machine, never commit them.
import argparse
import collections
import os
import plistlib
import re
import subprocess
import sys

DEFAULT_APPS = ['/System/Applications', '/System/Applications/Utilities', '/Applications', '/Applications/Utilities']
IMPORT = re.compile(r'external (\S+) \(from (SwiftUI|SwiftUICore)\)')


def executables(folders):
    for folder in folders:
        if not os.path.isdir(folder):
            continue
        for entry in sorted(os.listdir(folder)):
            if not entry.endswith('.app'):
                continue
            contents = os.path.join(folder, entry, 'Contents')
            try:
                with open(os.path.join(contents, 'Info.plist'), 'rb') as f:
                    name = plistlib.load(f)['CFBundleExecutable']
            except (OSError, KeyError, plistlib.InvalidFileException):
                continue
            path = os.path.join(contents, 'MacOS', name)
            if os.path.isfile(path):
                yield entry[:-4], path


def imports(path):
    run = subprocess.run(['nm', '-m', '-u', '-arch', 'x86_64', path], capture_output=True, text=True)
    return {m.group(1) for m in IMPORT.finditer(run.stdout)}


def uses_catalyst_swiftui(path):
    run = subprocess.run(['otool', '-arch', 'x86_64', '-L', path], capture_output=True, text=True)
    return '/System/iOSSupport/System/Library/Frameworks/SwiftUI.framework/' in run.stdout


def defined(paths):
    objects = []
    for path in paths:
        if os.path.isdir(path):
            for root, _, files in os.walk(path):
                objects += [os.path.join(root, f) for f in files if f.endswith('.o')]
        else:
            objects.append(path)
    if not objects:
        sys.exit('no object files under ' + ' '.join(paths))
    names = set()
    for start in range(0, len(objects), 200):
        run = subprocess.run(['nm', '-gUj'] + objects[start:start + 200], capture_output=True, text=True)
        names.update(line for line in run.stdout.splitlines() if line.startswith('_'))
    return names


def demangle(symbols):
    run = subprocess.run(['xcrun', 'swift-demangle'], input='\n'.join(symbols) + '\n', capture_output=True, text=True)
    return dict(zip(symbols, run.stdout.splitlines()))


def declaration(text):
    """The declaration a symbol belongs to: `ScrollViewReader`, `View.alert`, `ShapeStyle`, ..."""
    text = text.replace('(extension in SwiftUI):', '').replace('(extension in SwiftUICore):', '')
    found = re.search(r'\bSwiftUI(?:Core)?\.(\w+)(?:\.(\w+))?', text)
    if not found:
        return 'other'
    owner, member = found.group(1), found.group(2)
    if owner in ('View', 'Scene') and member:
        return owner + '.' + member
    return owner


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--ours', nargs='+', required=True)
    parser.add_argument('--out', required=True)
    parser.add_argument('--apps', nargs='+', default=DEFAULT_APPS)
    parser.add_argument('--top', type=int, default=60)
    args = parser.parse_args()

    ours = defined(args.ours)
    wanted = {}
    for app, path in executables(args.apps):
        names = imports(path)
        if names:
            wanted[app] = names
    if not wanted:
        sys.exit('no application imports SwiftUI')

    users = collections.defaultdict(set)
    for app, names in wanted.items():
        for name in names:
            users[name].add(app)
    missing = sorted((s for s in users if s not in ours), key=lambda s: (-len(users[s]), s))
    have = len(users) - len(missing)

    print(f'applications importing SwiftUI: {len(wanted)}')
    catalyst = sorted(app for app, path in executables(args.apps) if app in wanted and uses_catalyst_swiftui(path))
    if catalyst:
        print('Mac Catalyst (they load /System/iOSSupport SwiftUI, which ours does not replace): ' + ', '.join(catalyst))
    print(f'distinct symbols imported: {len(users)}; defined by ours: {have} ({100 * have / len(users):.1f} %); '
          f'missing: {len(missing)}')
    print('\n| application | imported | defined | % |\n|---|---|---|---|')
    for app, names in sorted(wanted.items(), key=lambda item: len(item[1] & ours) / len(item[1]), reverse=True):
        count = len(names & ours)
        print(f'| {app} | {len(names)} | {count} | {100 * count / len(names):.1f} |')

    text = demangle(missing)
    groups = collections.defaultdict(list)
    for symbol in missing:
        groups[declaration(text[symbol])].append(symbol)
    ranked = sorted(groups.items(),
                    key=lambda item: (-len(set().union(*(users[s] for s in item[1]))), -len(item[1]), item[0]))
    print(f'\nmissing declarations, by the number of applications that need them (top {args.top} of {len(ranked)})')
    print('| declaration | applications | missing symbols |\n|---|---|---|')
    for name, symbols in ranked[:args.top]:
        print(f'| {name} | {len(set().union(*(users[s] for s in symbols)))} | {len(symbols)} |')

    os.makedirs(args.out, exist_ok=True)
    with open(os.path.join(args.out, 'missing.tsv'), 'w') as f:
        for symbol in missing:
            f.write(f'{len(users[symbol])}\t{declaration(text[symbol])}\t{symbol}\t{text[symbol]}\t'
                    f'{",".join(sorted(users[symbol]))}\n')


if __name__ == '__main__':
    main()
