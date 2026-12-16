"""P07-Gerüst: je EG Owner, Änderungsstellen, Aufrufer, Abweichungsbelege, Charge.

Nur lesend auf inventory.tsv und evidence/E-*.md; Ausgabe auf stdout (Markdown).
"""
import collections
import glob
import re
import sys

base = sys.argv[1]
rows = [l.rstrip('\n').split('\t') for l in open(base + '/inventory.tsv', encoding='utf-8')]
head, rows = rows[0], rows[1:]
assert len(head) == 26 and all(len(r) == 26 for r in rows)
by_id = {r[0]: r for r in rows}

eg = collections.defaultdict(lambda: {'owner': collections.Counter(), 'cons': [], 'ret': []})
for r in rows:
    gs, os_, ds = r[19].split(';'), r[20].split(';'), r[23].split(';')
    for i, g in enumerate(gs):
        m = re.match(r'\s*(EG-\d+)(?:@(\S+))?', g)
        if not m:
            continue
        e = eg[m.group(1)]
        own = os_[i].strip() if i < len(os_) else '?'
        disp = ds[i].strip() if i < len(ds) else '?'
        e['owner'][own] += 1
        e['cons' if disp == 'consolidate' else 'ret'].append((r[0], m.group(2)))

# Charge: Nachweis, dessen Kopfzeile die EG nennt (auch Bereich „EG-a bis EG-b“), sonst meiste Treffer.
heads, hits = {}, collections.defaultdict(collections.Counter)
for f in sorted(glob.glob(base + '/evidence/E-*.md')):
    eid = re.search(r'E-\d{4}', f).group(0)
    txt = open(f, encoding='utf-8').read()
    h = txt.split('\n', 1)[0]
    heads[eid] = h
    for g in re.findall(r'EG-\d{3}', txt):
        hits[g][eid] += 1
def charge(g):
    n = int(g[3:])
    for eid, h in heads.items():
        if re.search(r'\b' + g + r'\b', h):
            return eid, ''
        for a, b in re.findall(r'EG-(\d{3}) bis EG-(\d{3})', h):
            if int(a) <= n <= int(b):
                return eid, ''
    if hits[g]:
        return hits[g].most_common(1)[0][0], ' (meiste Treffer)'
    return '?', ''

def loc(i, at):
    r = by_id.get(i)
    if r is None:
        return i
    return f'{i} `{r[4]}` {at if at else r[2] + "–" + r[3]}'

out = []
out.append('| EG | Charge | Owner | Owner-Stelle | zu ändernde Stellen (consolidate) | Aufrufer der ganzen Funktionen | bleibt (retain) | Abweichungsbelege (Spalten suspicion/finding) |')
out.append('| --- | --- | --- | --- | --- | --- | --- | --- |')
stats = collections.Counter()
for g in sorted(eg, key=lambda x: int(x[3:])):
    e = eg[g]
    owners = list(e['owner'])
    own = owners[0] if len(owners) == 1 else ' / '.join(owners)
    stats['owner_eindeutig' if len(owners) == 1 else 'owner_mehrdeutig'] += 1
    if not e['cons']:
        stats['nur_retain'] += 1
        continue
    stats['mit_consolidate'] += 1
    ostelle = loc(own, None) if own.startswith('I-') and own in by_id else '–'
    cons = '; '.join(loc(i, at) for i, at in e['cons'])
    callers = '; '.join(sorted({f'{i}: {by_id[i][16] or "–"}' for i, at in e['cons'] if at is None and i in by_id}))
    ret = '; '.join(sorted({i + ('@' + at if at else '') for i, at in e['ret']}))
    dev = []
    for i, _ in e['cons'] + e['ret']:
        r = by_id.get(i)
        if r and (r[21] or r[22]):
            dev.append(f'{i}: {(r[21] + " " + r[22]).strip()[:90]}')
    devs = ' / '.join(sorted(set(dev))) or '–'
    c, mark = charge(g)
    stats['abweichung' if devs != '–' else 'ohne_abweichung'] += 1
    out.append(f'| {g} | {c}{mark} | {own} | {ostelle} | {cons} | {callers or "– (nur Stellen in Funktionen)"} | {ret or "–"} | {devs.replace("|", "/")} |')
print('\n'.join(out))
print()
print('Zählung: ' + ', '.join(f'{k}={v}' for k, v in sorted(stats.items())), file=sys.stderr)
