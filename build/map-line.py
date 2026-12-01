#!/usr/bin/env python3
"""Map a compiled AutoIt line number back to its source file and line.

An AutoIt crash dialog reports a line in the *compiled* script, where #include
directives have been expanded in place. This resolves that number to the file and
line a human can open.

    python build/map-line.py 6598
"""
import sys, os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MAIN = os.path.join(ROOT, 'src', 'MyBrowser.au3')


def read(path):
    with open(path, encoding='utf-8', errors='surrogateescape') as fh:
        return fh.read().replace('\r\n', '\n').split('\n')


def build_map():
    main = read(MAIN)
    compiled = []            # (compiled_line, source_file, source_line, text)
    n = 0
    for i, line in enumerate(main):
        stripped = line.strip()
        if stripped.lower().startswith('#include'):
            rel = stripped.split('"')[1].replace('\\', os.sep)
            inc = os.path.join(os.path.dirname(MAIN), rel)
            if os.path.exists(inc):
                for j, sub in enumerate(read(inc), 1):
                    n += 1
                    compiled.append((n, os.path.relpath(inc, ROOT), j, sub))
                continue
        n += 1
        compiled.append((n, 'src/MyBrowser.au3', i + 1, line))
    return compiled


def main():
    if len(sys.argv) != 2 or not sys.argv[1].isdigit():
        print(__doc__)
        return 2
    target = int(sys.argv[1])
    compiled = build_map()
    if target < 1 or target > len(compiled):
        print(f'compiled line {target} is outside 1..{len(compiled)}')
        return 1
    lo, hi = max(1, target - 3), min(len(compiled), target + 3)
    for c in compiled[lo - 1:hi]:
        mark = '>>' if c[0] == target else '  '
        print(f'{mark} {c[0]:6}  {c[1]}:{c[2]:6}  {c[3].strip()[:100]}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
