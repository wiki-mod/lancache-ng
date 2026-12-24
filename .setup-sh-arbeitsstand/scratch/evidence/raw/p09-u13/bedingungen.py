"""Externe Werkzeuge, deren Exitcode als Bedingung dient: links von && und ||, in if, elif, while, until, nach !.
Aufruf: python3 -I bedingungen.py <json> <sh>"""
import json, sys
sys.setrecursionlimit(100000)
T = json.load(open(sys.argv[1])); L = open(sys.argv[2]).read().split('\n')
W = set('grep cmp diff git find jq docker systemctl rc-service rc-update rc-status realpath readlink curl wget getent ss ip awk sed tar zstd xz gzip stat mountpoint flock dig nslookup host timeout openssl python3 perl id apt-get apk dpkg modprobe sysctl journalctl sort comm rsync cp mv rm mkdir chmod chown ln mktemp df ps kill pgrep lsof nft iptables sha256sum touch test'.split())
out = {}; gut = set()
def lit(w):
    p = w.get('Parts') or []
    return ''.join(x.get('Value', '') for x in p if x.get('Type') == 'Lit') if p else ''
def cmds(st, neg=False):
    """Aufrufe, deren Exitcode die Bedingung bestimmt"""
    c = st.get('Cmd') or {}; t = c.get('Type')
    if t == 'CallExpr':
        a = c.get('Args') or []
        if a:
            n = lit(a[0]); i = 1
            while n in ('timeout', 'command', 'env', 'exec') and i < len(a):
                n2 = lit(a[i]); i += 1
                if n2 in W: n = n2; break
            if n in W: yield c['Pos']['Line'], n
        else:
            for s in c.get('Assigns') or []:
                for p in (s.get('Value') or {}).get('Parts') or []:
                    q = p.get('Parts') if p.get('Type') == 'DblQuoted' else [p]
                    for x in q or []:
                        if x.get('Type') == 'CmdSubst' and x.get('Stmts'): yield from cmds(x['Stmts'][-1])
    elif t == 'BinaryCmd': yield from cmds(c['X']); yield from cmds(c['Y'])
    elif t in ('Block', 'Subshell') and c.get('Stmts'): yield from cmds(c['Stmts'][-1])
def add(st, art):
    for l, n in cmds(st): out.setdefault((l, n), art)
def endet(st):
    """rechte Seite von ||: meldet den Fehler oder merkt sich den Exitcode"""
    c = st.get('Cmd') or {}; t = c.get('Type')
    if t in ('Block', 'Subshell'): return any(endet(x) for x in c.get('Stmts') or [])
    if t == 'BinaryCmd': return endet(c['X']) or endet(c['Y'])
    a = c.get('Args') or []
    n = lit(a[0]) if a else ''
    if n in ('die', 'print_warn', 'print_error'): return True
    s = json.dumps(c)
    return (n in ('exit', 'return', '') ) and '"Value": "?"' in s
def w(n):
    if isinstance(n, list): [w(x) for x in n]
    elif isinstance(n, dict):
        t = n.get('Type')
        if t == 'BinaryCmd':
            op = n['Op']
            if op == '&&' or op == '||' and not endet(n['Y']): add(n['X'], op)
            if op == '||' and endet(n['Y']): gut.update(cmds(n['X']))
        for k in ('Cond',):
            for s in n.get(k) or [] if isinstance(n.get(k), list) else []:
                add(s, 'if')
        if n.get('Negated'): add(n, '!')
        [w(v) for v in n.values()]
w(T)
for (l, n), a in sorted(out.items()):
    if (l, n) in gut and a != 'if' and a != '&&': continue
    print(l, a, n, L[l - 1].strip()[:200], sep='\t')
