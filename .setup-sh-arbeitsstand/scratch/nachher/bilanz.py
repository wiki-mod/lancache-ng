#!/usr/bin/env python3
"""Messgrößen nach Auftrag §16 an einer setup.sh: Zeilen, Funktionen, Aufrufstellen, globale Namen."""
import re
import sys
s = open(sys.argv[1], encoding='utf-8').read()
L = s.split('\n')[:-1]
code = [x for x in L if x.strip() and not x.lstrip().startswith('#')]
fn = set(re.findall(r'^\s*([A-Za-z_]\w*)\(\)', s, re.M))
t = '\n'.join(re.sub(r"'[^']*'", "''", x) for x in code)
calls = sum(1 for m in re.finditer(r'(?<![\w$.{/-])([A-Za-z_]\w*)(?![\w=(-])', t) if m[1] in fn)
glob = set(re.findall(r'(?:^|[;\s(])(?:export |declare (?:-\w+ )*|readonly )?([A-Z][A-Z0-9_]{2,})(?:\[[^\]]*\])?\+?=', t))
print(len(L), len(code), len(fn), calls, len(glob))
