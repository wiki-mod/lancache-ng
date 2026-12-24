"""Funktionen, die vorher nie !=0 lieferten, enden bei Fehlern mit exit: '|| return $?' -> '|| exit $?'.
argv: ast.json quelle basisliste ziel"""
import json, sys
T = json.load(open(sys.argv[1])); raw = open(sys.argv[2], 'rb').read(); B = set(open(sys.argv[3]).read().split()); C = []
lit = lambda w: (w.get('Parts') or [{}])[0].get('Value') if len(w.get('Parts') or []) == 1 else None
def w(n, f):
    if isinstance(n, dict):
        if n.get('Type') == 'FuncDecl': f = n['Name']['Value']
        if n.get('Type') == 'BinaryCmd' and n['Op'] == '||' and f and f not in B:
            a = (n['Y'].get('Cmd') or {}).get('Args') or []
            if len(a) == 2 and lit(a[0]) == 'return' and (a[1]['Parts'][0].get('Param') or {}).get('Value') == '?':
                C.append((a[0]['Pos']['Offset'], f))
        for v in n.values(): w(v, f)
    elif isinstance(n, list):
        for v in n: w(v, f)
w(T, None)
for o, f in sorted(C, reverse=True):
    assert raw[o:o + 6] == b'return'; raw = raw[:o] + b'exit' + raw[o + 6:]
open(sys.argv[4], 'wb').write(raw); print(len(C), 'auf exit:', *sorted({f for _, f in C}))
