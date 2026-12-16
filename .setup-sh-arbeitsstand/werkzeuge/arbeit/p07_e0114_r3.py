import re, sys
p = sys.argv[1] + '/evidence/E-0114.md'
t = open(p, encoding='utf-8', newline='').read()
def rep(a, b):
    global t
    assert t.count(a) == 1, (t.count(a), a[:80])
    t = t.replace(a, b)
# J-Quellen um die V-Punkte ergänzen
for j, old, new in [
    ('J-01', 'BF-001/002/003', 'BF-001/002/003, V-6'),
    ('J-02', 'BF-004', 'BF-004, V-79'),
    ('J-07', 'BF-015', 'BF-015, V-94'),
    ('J-08', 'BF-009', 'BF-009, V-15'),
    ('J-18', 'BF-011', 'BF-011, V-78'),
    ('J-19', 'EG-155', 'EG-155, V-60'),
    ('J-21', '§13a Kea-URL', '§13a Kea-URL, V-3'),
    ('J-29', 'BF-012', 'BF-012, V-80'),
]:
    rep(f'| {j} | {old} |', f'| {j} | {new} |')
rep('| J-14 | BF-013, V-82,', '| J-14 | BF-013 (V-81), V-82,')
# §5a
rep('| V-75 | E-0100:116 | statisch | J-25 |', '| V-75 | E-0100:116 | statisch | J-25; Kopierform auch J-38 |')
rep('| V-96 | E-0109:41 | Befund (EG-115) | J-08 |', '| V-96 | E-0109:41 | Verdacht (EG-115) | J-52 |')
rep('| V-8 | E-0076:188 | Hinweis außerhalb der Dateigrenze | keine Planzeile |',
    '| V-8 | E-0076:188 | statisch, Owner Rust/SOT | J-53 |')
rep('| V-41 | E-0088:445 | statisch nach Doku, Owner Compose | außerhalb setup.sh (Compose `restart`); keine Planzeile |',
    '| V-41 | E-0088:445 | statisch nach Doku, Owner Compose | J-53 |')
# §3 U-04
rep('ja: J-08 (BF-009, V-96), J-09 (BF-014), J-35 (EG-054), J-42; sonst nein',
    'ja: J-08 (BF-009), J-09 (BF-014), J-35 (EG-054), J-42, J-52 (V-96); sonst nein')
# §8 neue Zeilen
j51 = [l for l in t.split('\n') if l.startswith('| J-51 |')]
assert len(j51) == 1
rep(j51[0] + '\n', j51[0] + '\n'
    '| J-52 | V-96 (EG-115) | Das Top-Level-Laden der SOT (10341) läuft auch für `help`; im curl\\|bash-Fall vermutlich mit Netzzugriff vor der Hilfe (Verdacht, P11-Probe) | Nach bestätigter Probe: SOT erst in Befehlen laden, die sie brauchen; `help` ohne Netz | U-04 |\n'
    '| J-53 | V-8, V-41 | Defekte außerhalb setup.sh: Rust rendert `DHCP_PROXY_BOOT_FILENAME` ungeprüft in `dhcp-boot=` (lng.rs 6456), der Schlüssel fehlt im SOT-Schema; Compose `restart: always` startet von der ui gestoppte Dienste beim Daemon-Neustart wieder (bis zum nächsten Watchdog-Lauf) | Owner-Änderung in Rust/SOT bzw. Compose. setup.sh ändert sich dafür nicht (I-0058 bleibt). Entscheidung: im setup.sh-PR oder als eigene Änderung | – |\n')
open(p, 'w', encoding='utf-8', newline='').write(t)
# Prüfungen
L = t.split('\n')
sec = None; v2j = {}; jsrc = {}; anh = {}
for l in L:
    if l.startswith('## '): sec = l.split()[1]
    if not l.startswith('|'): continue
    c = [x.strip() for x in re.split(r'(?<!\\)\|', l)[1:-1]]
    if sec == '§5a' and re.fullmatch(r'V-\d+', c[0]): v2j[c[0]] = set(re.findall(r'J-\d+', c[3]))
    if sec == '§8' and re.fullmatch(r'J-\d+', c[0]): jsrc[c[0]] = c[1]
    if sec == 'Anhang' and re.fullmatch(r'EG-\d{3}', c[0]): anh[c[0]] = c[3]
bad = [(v, j) for v, js in v2j.items() for j in js if j not in jsrc or not re.search(r'\b' + v + r'\b', jsrc[j])]
print('V→J fehlend:', bad)
inanh = set(re.findall(r'J-\d+', ' '.join(anh.values())))
print('J ohne Gruppenbezug (berechnet):', sorted(set(jsrc) - inanh, key=lambda x: int(x[2:])))
print('EG-115 Verhalten:', anh.get('EG-115'))
print('Anhang-Zeilen:', len(anh))
