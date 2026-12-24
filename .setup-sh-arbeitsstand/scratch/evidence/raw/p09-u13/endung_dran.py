"""Hängt jeder 'mitte'-Anweisung aus unbehandelt.py '|| return $?' oder '|| exit $?' an (Wahl trifft unbehandelt.py).
argv: tsv quelle ziel [zeile=text ...]; text ersetzt die Endung, '-' lässt die Zeile aus. Verweigert a && b."""
import sys
raw = open(sys.argv[2], 'rb').read(); own = dict(a.split('=', 1) for a in sys.argv[4:]); todo = {}
for l in open(sys.argv[1]):
    z, f, p, k, o, t = l.rstrip('\n').split('\t')
    if p != 'mitte' or own.get(z) == '-': continue
    pos, und, wort = o.split(':'); pos = int(pos); und = int(und)
    if und: print('VON HAND', z, f, t); continue
    todo[pos] = own.get(z, wort + ' $?')
for pos in sorted(todo, reverse=True): raw = raw[:pos] + b' || ' + todo[pos].encode() + raw[pos:]
open(sys.argv[3], 'wb').write(raw); print(len(todo), 'ergänzt')
