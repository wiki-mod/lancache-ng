#!/usr/bin/env python3
"""Suche nach gleicher Codeform in mehreren Funktionen (E-0170, Runde 3)."""
import collections
import re
import sys

KW = set('if then else elif fi for while until do done case esac in local return exit continue break die print_error print_warn print_ok print_step printf echo read mapfile'.split())


def norm(line: str) -> str:
    """Vereinheitlicht Texte, Variablennamen und Zahlen."""
    x = line.strip()
    x = re.sub(r'(die|print_\w+) .*', r'\1 T', x)
    x = re.sub(r'\$\{[!#]?\w+(\[[^\]]*\])?\}|\$\w+', '$V', x)
    x = re.sub(r'\$\{[!#]?\w+(\[[^\]]*\])?', '${V', x)
    x = re.sub(r'\b\w+(\[[^\]]*\])?(\+?=)(?!=)', r'V\2', x)
    x = re.sub(r'^(local|for|read|mapfile)( .*)$', lambda m: m[1] + re.sub(r'\b[a-z_]\w*\b(?! *\()', 'n', m[2]) if m[1] == 'local' else m[0], x)
    return re.sub(r'\b\d+\b', '0', x)


lines = open(sys.argv[1], encoding='utf-8').read().split('\n')
HAUPT = len(sys.argv) > 4
fn, funcs = None, {'HAUPTTEIL': []}
for i, l in enumerate(lines, 1):
    m = re.match(r'([A-Za-z_]\w*)\(\)', l)
    if m:
        fn = m[1]
        funcs[fn] = []
    elif fn and l in ('}', ')'):
        fn = None
    elif not fn and HAUPT and l.strip() and not l.strip().startswith('#'):
        funcs['HAUPTTEIL'].append((i, l.strip(), norm(l)))
    elif fn and l.strip() and not l.strip().startswith('#'):
        funcs[fn].append((i, l.strip(), norm(l)))
TRIV = re.compile(r'^(fi|done|else|esac|;;|\)|\}|then|do|local .*|return.*|continue.*|break.*|(die|print_\w+) T|V=0|V=""|V=\$V|exit.*)$')
n = int(sys.argv[2])
mind = int(sys.argv[3])
g = collections.defaultdict(list)
for f, b in funcs.items():
    for k in range(len(b) - n + 1):
        w = b[k:k + n]
        if sum(not TRIV.match(x[2]) for x in w) >= max(1, n - 1):
            g['\n'.join(x[2] for x in w)].append((f, w))
r = [(k, v) for k, v in g.items() if len(v) >= mind and (any(f == 'HAUPTTEIL' for f, _ in v) if HAUPT else len({f for f, _ in v}) >= 2)]
r.sort(key=lambda t: -len(t[1]))
print(len(r), 'Gruppen')
for k, v in r:
    print(f'## {len(v)}x', ' '.join(f'{f}:{w[0][0]}' for f, w in v[:7]))
    for x in v[0][1]:
        print('   ', x[1][:150])
