"""Zählt Anweisungen in setup.sh, die sich auf errexit (set -e) verlassen.

Eingabe: shfmt --to-json von setup.sh (argv[1]), Ausgabe: TSV je Fund und Summen.
Kontext: 'cond' = errexit wirkt nicht (if/while-Bedingung, links von &&/||, !),
'normal' = errexit wirkt. Innerhalb von $( ) wirkt errexit ohne inherit_errexit nicht;
solche Anweisungen werden nicht gezählt (eigene Zeile 'cmdsubst_body' nur als Summe).
"""
import json
import sys

SAFE = {':', 'true', 'return', 'exit', 'shift', 'break', 'continue', 'echo',
        'printf', 'set', 'shopt', 'trap', 'unset', 'exec', 'wait', 'false'}


def first_word(call):
    args = call.get('Args') or []
    if not args:
        return None
    parts = args[0].get('Parts') or []
    if len(parts) == 1 and parts[0].get('Type') == 'Lit':
        return parts[0]['Value']
    return '<dyn>'


def has_cmdsubst(node):
    if isinstance(node, dict):
        if node.get('Type') in ('CmdSubst', 'ProcSubst'):
            return True
        return any(has_cmdsubst(v) for v in node.values())
    if isinstance(node, list):
        return any(has_cmdsubst(v) for v in node)
    return False


def main():
    tree = json.load(open(sys.argv[1], encoding='utf-8'))
    funcs = set()

    def collect(node):
        if isinstance(node, dict):
            if node.get('Type') == 'FuncDecl':
                funcs.add(node['Name']['Value'])
            for v in node.values():
                collect(v)
        elif isinstance(node, list):
            for v in node:
                collect(v)
    collect(tree)

    rows = []

    def leaf(cmd, line, fn):
        t = cmd.get('Type')
        if t == 'CallExpr':
            w = first_word(cmd)
            if w is None:
                bucket = 'assign_cmdsubst' if has_cmdsubst(cmd) else 'assign_plain'
            elif w in SAFE:
                bucket = 'safe_builtin'
            elif w in funcs:
                bucket = 'function_call'
            else:
                bucket = 'command'
            rows.append((line, bucket, w or '', fn))
        elif t == 'DeclClause':
            rows.append((line, 'decl', cmd.get('Variant', {}).get('Value', ''), fn))
        elif t == 'TestClause':
            rows.append((line, 'test', '[[', fn))
        elif t in ('ArithmCmd', 'LetClause'):
            rows.append((line, 'arith', '((', fn))
        else:
            rows.append((line, 'other_' + str(t), '', fn))

    def stmts(lst, ctx, fn):
        for s in lst or []:
            stmt(s, ctx, fn)

    def stmt(s, ctx, fn):
        c = ctx
        if s.get('Negated'):
            c = 'cond'
        cmd = s.get('Cmd')
        if cmd is None:
            return
        line = s['Pos']['Line']
        t = cmd.get('Type')
        if t == 'BinaryCmd':
            op = cmd['Op']
            if op in ('&&', '||'):
                stmt(cmd['X'], 'cond', fn)
                stmt(cmd['Y'], c, fn)
            else:
                # Pipeline: mit pipefail zählt das Ganze; als eine Einheit werten
                if c == 'normal':
                    rows.append((line, 'pipeline', op, fn))
        elif t == 'IfClause':
            node = cmd
            while node:
                stmts(node.get('Cond'), 'cond', fn)
                stmts(node.get('Then'), c, fn)
                nxt = node.get('Else')
                if nxt and nxt.get('Cond'):
                    node = nxt
                else:
                    if nxt:
                        stmts(nxt.get('Then'), c, fn)
                    node = None
        elif t == 'WhileClause':
            stmts(cmd.get('Cond'), 'cond', fn)
            stmts(cmd.get('Do'), c, fn)
        elif t == 'ForClause':
            stmts(cmd.get('Do'), c, fn)
        elif t == 'CaseClause':
            for it in cmd.get('Items') or []:
                stmts(it.get('Stmts'), c, fn)
        elif t in ('Block', 'Subshell'):
            stmts(cmd.get('Stmts'), c, fn)
        elif t == 'FuncDecl':
            body = cmd['Body']
            stmt(body, 'normal', cmd['Name']['Value'])
        elif c == 'normal':
            leaf(cmd, line, fn)

    stmts(tree.get('Stmts'), 'normal', '<top>')
    out = sys.stdout
    for r in rows:
        out.write('\t'.join(str(x) for x in r) + '\n')
    tot = {}
    for r in rows:
        tot[r[1]] = tot.get(r[1], 0) + 1
    for k in sorted(tot):
        sys.stderr.write(f'{k}\t{tot[k]}\n')


main()
