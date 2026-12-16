"""Dynamischer errexit-Zustand je Funktion in setup.sh (statische Näherung).

Eingabe: shfmt --to-json (argv[1]). Für jede Funktion: Aufrufstellen mit Kontext
'on' (errexit wirkt), 'off' (Bedingung, links von &&/||, !, innerhalb $( )/<( )).
Ein Aufruf 'on' aus einer Funktion zählt nur dann als 'on', wenn die aufrufende Funktion
selbst mit errexit 'on' erreichbar ist (Fixpunkt). Ausgabe je Funktion: on/off/mixed und
die Zahl der Anweisungen, die sich in ihr auf errexit verlassen (wie errexit_census.py).
"""
import json
import sys
import os
STRICT_LOOPS = os.environ.get('LOOP_STRICT') == '1'
NEVERFAIL = set()

SAFE = {':', 'true', 'return', 'exit', 'shift', 'break', 'continue', 'echo',
        'printf', 'set', 'shopt', 'trap', 'unset', 'exec', 'wait', 'false', 'die'}


def lit(word):
    parts = word.get('Parts') or []
    if len(parts) == 1 and parts[0].get('Type') == 'Lit':
        return parts[0]['Value']
    return None


def main():
    tree = json.load(open(sys.argv[1], encoding='utf-8'))
    funcs = {}

    def collect(node):
        if isinstance(node, dict):
            if node.get('Type') == 'FuncDecl':
                funcs[node['Name']['Value']] = node
            for v in node.values():
                collect(v)
        elif isinstance(node, list):
            for v in node:
                collect(v)
    collect(tree)

    calls = []   # (caller, callee, ctx, line)
    bare = []    # (caller, callee, line): nackter Aufruf im Kontext 'on'
    indirect = set()
    rely = {}    # fn -> Liste (line, art)

    def words(node, fn):
        # Befehlssubstitutionen in Wörtern: Inhalt läuft mit errexit 'off'
        if isinstance(node, dict):
            if node.get('Type') in ('CmdSubst', 'ProcSubst'):
                stmts(node.get('Stmts'), 'off', fn)
                return
            if node.get('Type') == 'FuncDecl':
                return
            for k, v in node.items():
                if k in ('Stmts',):
                    continue
                words(v, fn)
        elif isinstance(node, list):
            for v in node:
                words(v, fn)

    def leaf(cmd, ctx, fn, line):
        t = cmd.get('Type')
        words(cmd, fn)
        if t == 'CallExpr':
            args = cmd.get('Args') or []
            w = lit(args[0]) if args else None
            for a in args[1:]:
                v = lit(a)
                if v in funcs:
                    # Dispatch ("$@") oder trap-Handler: konservativ Kontext der Anweisung,
                    # trap-Handler laufen mit dem errexit der Shell ('on')
                    calls.append((fn, v, 'on' if w == 'trap' else ctx, line))
                    indirect.add(v)
            if w in funcs:
                calls.append((fn, w, ctx, line))
                if ctx == 'on':
                    bare.append((fn, w, line))
                return
            if ctx != 'on':
                return
            if not args:
                if any(json.dumps(a).find('"CmdSubst"') >= 0 for a in cmd.get('Assigns') or []):
                    rely.setdefault(fn, []).append((line, 'assign_cmdsubst'))
                return
            if w in SAFE:
                return
            rely.setdefault(fn, []).append((line, 'command:' + str(w)))
        elif ctx == 'on' and t in ('TestClause', 'ArithmCmd', 'LetClause'):
            rely.setdefault(fn, []).append((line, t))

    def stmts(lst, ctx, fn):
        for s in lst or []:
            stmt(s, ctx, fn)

    def stmt(s, ctx, fn):
        c = 'off' if s.get('Negated') else ctx
        cmd = s.get('Cmd')
        if cmd is None:
            return
        line = s['Pos']['Line']
        t = cmd.get('Type')
        if t == 'BinaryCmd':
            if cmd['Op'] in ('&&', '||'):
                stmt(cmd['X'], 'off', fn)
                stmt(cmd['Y'], c, fn)
            else:
                stmt(cmd['X'], c, fn)
                stmt(cmd['Y'], c, fn)
        elif t == 'IfClause':
            node = cmd
            while node:
                stmts(node.get('Cond'), 'off', fn)
                stmts(node.get('Then'), c, fn)
                nxt = node.get('Else')
                if nxt and nxt.get('Cond'):
                    node = nxt
                else:
                    if nxt:
                        stmts(nxt.get('Then'), c, fn)
                    node = None
        elif t == 'WhileClause':
            stmts(cmd.get('Cond'), 'off', fn)
            stmts(cmd.get('Do'), c, fn)
        elif t == 'ForClause':
            words(cmd.get('Loop'), fn)
            stmts(cmd.get('Do'), c, fn)
        elif t == 'CaseClause':
            words(cmd.get('Word'), fn)
            for it in cmd.get('Items') or []:
                stmts(it.get('Stmts'), c, fn)
        elif t in ('Block', 'Subshell'):
            stmts(cmd.get('Stmts'), c, fn)
        elif t == 'FuncDecl':
            name = cmd['Name']['Value']
            stmt(cmd['Body'], 'on', name)
        else:
            leaf(cmd, c, fn, line)

    stmts(tree.get('Stmts'), 'on', '<top>')

    on = {'<top>'}
    changed = True
    while changed:
        changed = False
        for caller, callee, ctx, _ in calls:
            if ctx == 'on' and caller in on and callee not in on:
                on.add(callee)
                changed = True
    off = set()
    for caller, callee, ctx, _ in calls:
        if ctx == 'off' or caller not in on:
            off.add(callee)
    off_reach = set(off)
    changed = True
    while changed:
        changed = False
        for caller, callee, ctx, _ in calls:
            if caller in off_reach and callee not in off_reach:
                off_reach.add(callee)
                changed = True
    def last_stmt(fn_node):
        body = fn_node['Body'].get('Cmd') or {}
        st = body.get('Stmts') or []
        return st[-1] if st else None

    def returns_nonzero_literal(node):
        found = False
        def walk(n):
            nonlocal found
            if isinstance(n, dict):
                if n.get('Type') in ('CmdSubst', 'ProcSubst', 'FuncDecl') and n is not None:
                    if n.get('Type') == 'FuncDecl':
                        return
                    return
                if n.get('Type') == 'CallExpr':
                    a = n.get('Args') or []
                    if a and lit(a[0]) == 'return':
                        if len(a) == 1 or lit(a[1]) != '0':
                            found = True
                for v in n.values():
                    walk(v)
            elif isinstance(n, list):
                for v in n:
                    walk(v)
        walk(node['Body'])
        return found

    NEVER = {'die', 'exit', 'printf', 'echo', ':', 'true', 'local', 'shift', 'print_ok', 'print_warn',
             'print_step', 'print_error', 'print_skip', 'print_info'}

    def last_can_fail(s, canfail):
        if s is None:
            return False
        if s.get('Negated'):
            return True
        c = s.get('Cmd') or {}
        t = c.get('Type')
        if t in ('TestClause', 'ArithmCmd', 'LetClause'):
            return True
        if t == 'BinaryCmd':
            if c['Op'] == '||':
                return last_can_fail(c['Y'], canfail)
            return True
        if t == 'IfClause':
            node = c
            while node:
                th = node.get('Then') or []
                if th and last_can_fail(th[-1], canfail):
                    return True
                nxt = node.get('Else')
                if nxt and nxt.get('Cond'):
                    node = nxt
                else:
                    if nxt:
                        el = nxt.get('Then') or []
                        if el and last_can_fail(el[-1], canfail):
                            return True
                    node = None
            return False
        if t == 'CaseClause':
            for it in c.get('Items') or []:
                st = it.get('Stmts') or []
                if st and last_can_fail(st[-1], canfail):
                    return True
            return False
        if t == 'CallExpr':
            a = c.get('Args') or []
            if not a:
                return any(json.dumps(x).find('"CmdSubst"') >= 0 for x in c.get('Assigns') or [])
            w = lit(a[0])
            if w in funcs:
                return w in canfail
            if not STRICT_LOOPS and w in ('break', 'continue'):
                return False
            if not STRICT_LOOPS and w == 'return' and len(a) == 2 and lit(a[1]) == '0':
                return False
            return w not in NEVER
        if t in ('Block', 'Subshell'):
            st = c.get('Stmts') or []
            return last_can_fail(st[-1] if st else None, canfail)
        if t in ('WhileClause', 'ForClause'):
            # Stand 3: Schleifenstatus = Status der zuletzt ausgeführten Body-Anweisung
            # (0, wenn der Body nie läuft; break/continue liefern 0). Kann scheitern,
            # wenn die letzte Body-Anweisung scheitern kann. Mit LOOP_STRICT=1 wie Stand 2.
            if STRICT_LOOPS:
                return True
            st = c.get('Do') or []
            return last_can_fail(st[-1] if st else None, canfail)
        return False

    canfail = {f for f, n in funcs.items() if returns_nonzero_literal(n)}
    if not STRICT_LOOPS:
        # Stand 3, von Hand belegt (E-0122): liefern nie ungleich 0.
        # list_items_into: read -ra aus Here-String, Probe rc 0 für "", "a", "a,b", "a\nb", "   ".
        # ask: einziges nacktes return folgt auf wizard_introspect_record_prompt, das mit einer
        # Zuweisung endet oder die ruft; sonst endet ask mit einer Zuweisung ohne $( ).
        canfail -= {'ask'}
        NEVERFAIL.update({'list_items_into', 'ask'})
    changed = True
    while changed:
        changed = False
        for f, n in funcs.items():
            if f not in canfail and f not in NEVERFAIL and last_can_fail(last_stmt(n), canfail):
                canfail.add(f)
                changed = True

    summary = {}
    for fn in sorted(set(funcs) | {'<top>'}):
        a = fn in on
        b = fn in off_reach
        state = 'mixed' if a and b else ('on' if a else ('off' if b else 'uncalled'))
        n = len(rely.get(fn, []))
        summary[state] = summary.get(state, [0, 0])
        summary[state][0] += 1
        summary[state][1] += n
        detail = ';'.join(f'{l}:{k}' for l, k in rely.get(fn, [])) or '-'
        flags = ('canfail' if fn in canfail else '-') + (',indirect' if fn in indirect else '')
        print(f'{fn}\t{state}\t{n}\t{flags}\t{detail}')
    for k, (nf, nr) in sorted(summary.items()):
        sys.stderr.write(f'{k}\tfunktionen={nf}\trely={nr}\n')
    nb = [(c, f, l) for c, f, l in bare if c in on and f in canfail]
    sys.stderr.write(f'canfail_funktionen={len(canfail)}\n')
    sys.stderr.write(f'nackte_aufrufe_on_canfail={len(nb)} in_funktionen={len({c for c, _, _ in nb})} '
                     f'verschiedene_ziele={len({f for _, f, _ in nb})}\n')
    if len(sys.argv) > 3:
        # Zeuge je gemischter Funktion: kürzeste Kette rückwärts bis zu einem Aufruf
        # mit Kontext 'off' (oder aus einer nie 'on' erreichten Funktion).
        rev = {}
        for caller, callee, ctx, line in calls:
            rev.setdefault(callee, []).append((caller, ctx, line))
        def witness(fn):
            from collections import deque
            q = deque([(fn, [])]); seen = {fn}
            while q:
                cur, path = q.popleft()
                for caller, ctx, line in rev.get(cur, []):
                    step = path + [f'{caller}@{line}:{ctx}']
                    if ctx == 'off' or caller not in on:
                        return ' <- '.join(step)
                    if caller in off_reach and caller not in seen:
                        seen.add(caller); q.append((caller, step))
            return '?'
        with open(sys.argv[3], 'w', encoding='utf-8', newline='') as fw:
            for fn in sorted(f for f in funcs if f in on and f in off_reach):
                fw.write(f'{fn}\t{witness(fn)}\n')
    with open(sys.argv[2], 'w', encoding='utf-8', newline='') as fh:
        for c, f, l in nb:
            st = 'top' if c == '<top>' else ('mixed' if c in off_reach else 'on')
            fh.write(f'{l}\t{c}\t{f}\t{st}\n')


main()
