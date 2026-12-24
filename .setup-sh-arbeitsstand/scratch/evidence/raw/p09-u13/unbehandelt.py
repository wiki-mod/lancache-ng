"""Listet jede Anweisung in setup.sh, deren Fehler ohne set -e verloren ginge.

Eingabe: shfmt --to-json (argv[1]), Quelltext (argv[2]). Ausgabe TSV: Zeile, Funktion, Stellung, Art, Text.
Stellung: 'mitte' = Status wird verworfen; 'ende' = letzter Status der Funktion, geht an den Aufrufer.
Art: funktion:<name> (kann !=0 liefern), befehl:<name>, zuweisung, pipeline.
canfail wird bis zum Fixpunkt aus den Rückgabewegen berechnet: return mit Wert !=0/$?/ohne Wert nach Fehlschlag,
letzte Anweisung kann scheitern. Aufrufe mit || oder in Bedingungen gelten als behandelt.
"""
import json, sys
T = json.load(open(sys.argv[1])); SRC = open(sys.argv[2]).read().split('\n')
SAFE = {':', 'true', 'exit', 'shift', 'break', 'continue', 'echo', 'printf', 'set', 'shopt', 'trap', 'unset',
        'exec', 'wait', 'die', 'return', 'false', 'local', 'eval'}

def lit(w):
    p = w.get('Parts') or []
    return p[0]['Value'] if len(p) == 1 and p[0].get('Type') == 'Lit' else None

F = {}
def coll(n):
    if isinstance(n, dict):
        if n.get('Type') == 'FuncDecl': F[n['Name']['Value']] = n
        for v in n.values(): coll(v)
    elif isinstance(n, list):
        for v in n: coll(v)
coll(T)

def sub(n):
    if isinstance(n, dict):
        if n.get('Type') == 'CmdSubst': return True
        return any(sub(v) for v in n.values())
    return isinstance(n, list) and any(sub(v) for v in n)

def kind(cmd, can):
    t = cmd.get('Type')
    if t == 'CallExpr':
        a = cmd.get('Args') or []
        if not a: return 'zuweisung' if any(sub(x) for x in cmd.get('Assigns') or []) else None
        w = lit(a[0])
        if w in F: return 'funktion:' + w if w in can else None
        if w in SAFE: return None
        return 'befehl:' + str(w)
    if t in ('TestClause', 'ArithmCmd', 'LetClause'): return 'test'
    return None

def ends(s, can):
    """True, wenn die Anweisung als letzte einen Status != 0 liefern kann"""
    if s is None: return False
    if s.get('Negated'): return True
    c = s.get('Cmd') or {}; t = c.get('Type')
    last = lambda l: ends(l[-1], can) if l else False
    if t == 'BinaryCmd':
        if c['Op'] == '||': return ends(c['Y'], can)
        return True if c['Op'] == '&&' else (ends(c['X'], can) or ends(c['Y'], can))
    if t == 'IfClause':
        n = c
        while n:
            if last(n.get('Then') or []): return True
            n = n.get('Else')
        return False
    if t == 'CaseClause': return any(last(i.get('Stmts') or []) for i in c.get('Items') or [])
    if t == 'Subshell': return True    # exit und die darin beenden nur sie; der Aufrufer sieht den Status
    if t == 'Block': return last(c.get('Stmts') or [])
    if t in ('ForClause', 'WhileClause'): return last(c.get('Do') or [])
    if t == 'CallExpr' and (c.get('Args') or []) and lit(c['Args'][0]) in ('return', 'false', 'wait'):
        a = c['Args']; return not (lit(a[0]) == 'return' and len(a) > 1 and lit(a[1]) == '0')
    return kind(c, can) is not None

def rets(n, top=True):
    if isinstance(n, dict):
        if n.get('Type') in ('CmdSubst', 'ProcSubst') or (n.get('Type') == 'FuncDecl' and not top): return False
        if n.get('Type') == 'CallExpr':
            a = n.get('Args') or []
            if a and lit(a[0]) == 'return' and len(a) > 1 and lit(a[1]) != '0': return True
        return any(rets(v, False) for v in n.values())
    return isinstance(n, list) and any(rets(v, False) for v in n)

can = set(); ch = True
while ch:
    ch = False
    for f, n in F.items():
        if f not in can and (rets(n) or ends(n['Body'], can)): can.add(f); ch = True

# Aufrufe im selben Prozess: (Aufrufer, Ziel, in Bedingung)
CALLS = []
def ruf(n, fn, cond):
    if isinstance(n, list):
        for v in n: ruf(v, fn, cond)
        return
    if not isinstance(n, dict): return
    t = n.get('Type')
    if t in ('CmdSubst', 'ProcSubst', 'Subshell'):
        return                      # eigene Shell: exit beendet nur sie, der Status kommt oben an
    if t == 'FuncDecl':
        ruf(n['Body'], n['Name']['Value'], False); return
    if 'Cmd' in n or 'Position' in n or 'Pos' in n and 'Cmd' in n:
        cond = cond or bool(n.get('Negated'))
    if t == 'BinaryCmd':
        eigen = n['Op'] not in ('&&', '||')
        if eigen: return            # Pipeline: jede Seite eigene Shell
        ruf(n['X'], fn, True); ruf(n['Y'], fn, cond); return
    if t in ('IfClause', 'WhileClause') or ('Then' in n and 'Cond' in n):
        ruf(n.get('Cond'), fn, True); ruf(n.get('Then') or n.get('Do'), fn, cond)
        e = n.get('Else')
        if e: ruf(e.get('Cond'), fn, True); ruf(e.get('Then'), fn, cond); ruf(e.get('Else'), fn, cond)
        return
    if t == 'CallExpr':
        a = n.get('Args') or []
        w = lit(a[0]) if a else None
        if w in F: CALLS.append((fn, w, cond))
        for x in a[1:]:
            if lit(x) in F: CALLS.append((fn, lit(x), cond or w != 'trap'))   # über "$@" gerufen
        return
    for v in n.values(): ruf(v, fn, cond)
ruf(T['Stmts'], '<top>', False)
RET = {z for _, z, b in CALLS if b}; ch = True
while ch:
    ch = False
    for f, z, _ in CALLS:
        if f in RET and z not in RET: RET.add(z); ch = True

# argv[3]: Namen, die schon vorher !=0 liefern konnten; '-' schreibt diese Liste nach stdout
if len(sys.argv) > 3 and sys.argv[3] == '-':
    print('\n'.join(sorted(can))); sys.exit()
BASIS = set(open(sys.argv[3]).read().split()) if len(sys.argv) > 3 else can
def wort(f): return 'return' if f in RET and f in BASIS else 'exit'
out = []; und = [0]
def bare_return(s):
    c = s.get('Cmd') or {}; a = c.get('Args') or []
    # ein einfacher Befehl, der $? liest, behandelt die Anweisung davor
    if c.get('Type') == 'CallExpr' and '"Value": "?"' in json.dumps(c) and '"CmdSubst"' not in json.dumps(c): return True
    if not a or lit(a[0]) != 'return': return False
    p = (a[1].get('Parts') or [{}])[0] if len(a) > 1 else None
    return p is None or (p.get('Type') == 'ParamExp' and p['Param']['Value'] == '?')
RAW = open(sys.argv[2], 'rb').read()
def SRC_OP(x): return RAW[x['OpPos']['Offset']:x['Word']['Pos']['Offset']].decode().strip()
def SRC_W(x): return RAW[x['Word']['Pos']['Offset']:x['Word']['End']['Offset']].decode()
def endpos(s):
    for x in s.get('Redirs') or []:
        if 'Hdoc' in x: return RAW.index(b'\n', x['OpPos']['Offset'])
    return s['End']['Offset'] - (1 if RAW[s['End']['Offset'] - 1:s['End']['Offset']] == b';' else 0)
def stmts(l, handled, fn, tail):
    l = l or []
    for i, s in enumerate(l):
        # eine Anweisung direkt vor bloßem 'return' oder 'return $?' ist der Rückgabewert
        stmt(s, handled, fn, (tail and i == len(l) - 1) or (i + 1 < len(l) and bare_return(l[i + 1])))
def inner(n, fn):
    """Befehlsersetzungen: Rumpf ist eine eigene Shell; nur nicht-letzte Anweisungen gehen verloren"""
    if isinstance(n, dict):
        if n.get('Type') in ('CmdSubst', 'ProcSubst'): stmts(n.get('Stmts'), False, fn, True); return
        for k, v in n.items():
            if k != 'Stmts': inner(v, fn)
    elif isinstance(n, list):
        for v in n: inner(v, fn)
def stmt(s, handled, fn, tail):
    c = s.get('Cmd')
    if c is None or s.get('Background'): return
    t = c.get('Type'); line = s['Pos']['Line']
    if s.get('Negated'): handled = True
    # Umleitung in eine Datei kann auch bei printf, { } und Schleifen scheitern
    datei = [x for x in s.get('Redirs') or [] if 'Hdoc' not in x and x.get('Word') and SRC_OP(x) in ('>', '>>', '<')
             and SRC_W(x) != '/dev/null' and not SRC_W(x).startswith('&')]
    if datei and not handled and (t != 'CallExpr' or kind(c, can) is None):
        out.append((line, fn, 'ende' if tail else 'mitte', 'umleitung:' + SRC_W(datei[0]), endpos(s), und[0]))
    if t == 'BinaryCmd' and c['Op'] in ('&&', '||'):
        stmt(c['X'], True, fn, False); und[0] += c['Op'] == '&&'
        stmt(c['Y'], handled, fn, tail); und[0] -= c['Op'] == '&&'
    elif t == 'BinaryCmd':
        for x in ('X', 'Y'): inner(c[x], fn)
        if not handled: out.append((line, fn, 'ende' if tail else 'mitte', 'pipeline', endpos(s), und[0]))
    elif t == 'IfClause':
        n = c
        while n:
            stmts(n.get('Cond'), True, fn, False); stmts(n.get('Then'), handled, fn, tail); n = n.get('Else')
    elif t == 'WhileClause': stmts(c.get('Cond'), True, fn, False); stmts(c.get('Do'), handled, fn, tail)
    elif t == 'ForClause': inner(c.get('Loop'), fn); stmts(c.get('Do'), handled, fn, tail)
    elif t == 'CaseClause':
        inner(c.get('Word'), fn)
        for i in c.get('Items') or []: stmts(i.get('Stmts'), handled, fn, tail)
    elif t == 'Block': stmts(c.get('Stmts'), handled, fn, tail)
    elif t == 'Subshell':
        stmts(c.get('Stmts'), handled, fn, True)
        if not handled: out.append((line, fn, 'ende' if tail else 'mitte', 'subshell', endpos(s), und[0]))
    elif t == 'FuncDecl': stmt(c['Body'], False, c['Name']['Value'], True)
    else:
        inner(c, fn); k = kind(c, can)
        if k and not handled: out.append((line, fn, 'ende' if tail else 'mitte', k, endpos(s), und[0]))
stmts(T['Stmts'], False, '<top>', False)
for r in sorted(set(out)): print(*r[:4], f"{r[4]}:{r[5]}:{wort(r[1])}", SRC[r[0] - 1].strip()[:140], sep='\t')
print('neu canfail:', *sorted(can - BASIS), file=sys.stderr)
print(f'canfail {len(can)}, return-Funktionen {len(RET)} von {len(F)}', file=sys.stderr)
