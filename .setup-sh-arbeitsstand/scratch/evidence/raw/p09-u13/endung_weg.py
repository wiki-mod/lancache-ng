"""Entfernt überflüssige Endungen, die nichts bewirken (argv: ast.json quelle ziel).
- '|| return $?' an der letzten Anweisung einer Funktion: ihr Status ist schon der Rückgabewert.
- '|| exit $?' / '|| return $?' hinter reinem printf/print_ok, wenn sonst kein printf so behandelt ist.
"""
import json, sys
raw = open(sys.argv[2], 'rb').read(); T = json.loads(open(sys.argv[1]).read()); cut = []
lit = lambda w: (w.get('Parts') or [{}])[0].get('Value') if len(w.get('Parts') or []) == 1 else None
def isq(s):
    c = s.get('Cmd') or {}; a = c.get('Args') or []
    if c.get('Type') != 'CallExpr' or len(a) != 2 or lit(a[0]) not in ('return', 'exit'): return None
    p = a[1].get('Parts') or []
    return lit(a[0]) if len(p) == 1 and p[0].get('Type') == 'ParamExp' and p[0]['Param']['Value'] == '?' else None
def st(s, tail):
    c = s.get('Cmd') or {}; t = c.get('Type')
    if t == 'BinaryCmd' and c['Op'] == '||' and isq(c['Y']):
        x = c['X'].get('Cmd') or {}; w = lit((x.get('Args') or [{}])[0]) if x.get('Args') else None
        if (tail and isq(c['Y']) == 'return') or (x.get('Type') == 'CallExpr' and w in ('printf', 'print_ok')):
            cut.append((c['X']['End']['Offset'] if not heredoc(c['X']) else c['OpPos']['Offset'] - 1, c['Y']['End']['Offset']))
            return
    if t == 'BinaryCmd':
        st(c['X'], False); st(c['Y'], tail)
    elif t == 'IfClause':
        n = c
        while n: ls(n.get('Cond'), False); ls(n.get('Then'), tail); n = n.get('Else')
    elif t in ('WhileClause', 'ForClause'): ls(c.get('Do'), False)
    elif t == 'CaseClause':
        for i in c.get('Items') or []: ls(i.get('Stmts'), tail)
    elif t in ('Block', 'Subshell'): ls(c.get('Stmts'), tail)
    elif t == 'FuncDecl': st(c['Body'], True)
def heredoc(s): return any('Hdoc' in r for r in s.get('Redirs') or [])
def ls(l, tail):
    l = l or []
    for i, s in enumerate(l): st(s, tail and i == len(l) - 1)
ls(T['Stmts'], False)
for a, b in sorted(cut, reverse=True):
    assert b' || ' in raw[a:b] or raw[a:b].strip().startswith(b'||'), raw[a:b]
    print(raw[:a].count(b'\n') + 1, raw[a:b].decode()); raw = raw[:a] + raw[b:]
open(sys.argv[3], 'wb').write(raw)
print(len(cut), 'entfernt')
