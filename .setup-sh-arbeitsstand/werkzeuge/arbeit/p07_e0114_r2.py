"""Zweite Fassung E-0114: V-Tabelle, J-31..J-51, §4-Berichtigungen, §6, Anhang A."""
import re
import sys

base = sys.argv[1]
path = base + '/evidence/E-0114.md'
text = open(path, encoding='utf-8', newline='').read()


def rep(old, new):
    global text
    assert text.count(old) == 1, (text.count(old), old[:80])
    text = text.replace(old, new)


def rep_line(prefix, new):
    global text
    lines = text.split('\n')
    end = [i for i, l in enumerate(lines) if l.startswith('## Anhang A')][0]
    hits = [i for i, l in enumerate(lines[:end]) if l.startswith(prefix)]
    assert len(hits) == 1, (prefix, hits)
    lines[hits[0]] = new
    text = '\n'.join(lines)


# ---------- Inventar ----------
rows = open(base + '/inventory.tsv', encoding='utf-8').read().split('\n')
assert rows[-1] == '' and len(rows) == 463, len(rows)
disp = {}
for l in rows[1:-1]:
    c = l.split('\t')
    assert len(c) == 26
    if c[19] in ('', '-'):
        continue
    gs = c[19].split(';')
    ds = c[23].split(';')
    assert len(gs) == len(ds), c[0]
    for g, d in zip(gs, ds):
        disp.setdefault(g.split('@')[0], set()).add(d)
retain_only = sorted(g for g, d in disp.items() if d == {'retain'})
assert len(retain_only) == 14, retain_only

# ---------- §1 ----------
rep('Die Gruppen-Nummern EG-183 bis EG-186 und EG-188 bis EG-190 sind zurückgezogen (E-0110 §5/§6).\n',
    'Die Gruppen-Nummern EG-183 bis EG-186 und EG-188 bis EG-190 sind zurückgezogen (E-0110 §5/§6).\n\n'
    '„Mehr als ein Owner“ zählt je Gruppe. Je Zeile gibt es fünf Stellen, die in zwei Gruppen mit verschiedenem Owner stehen:\n'
    'I-0291@5400, I-0421@9426, I-0421@9438, I-0447@10582 und I-0447@10599 tragen EG-111 (Owner `SOT:schema`, Typprüfung von\n'
    '`IP_HTTP`) und EG-193 (Owner I-0217 `require_separate_lan_ips`, Bind-Regel). Zwei Fähigkeiten an derselben Zeile sind erlaubt.\n'
    'Der Widerspruch liegt im Inhalt: setup.sh prüft `IP_HTTP` als IPv4, das Schema als `ip`. Das entscheidet J-16.\n')

# ---------- §3 ----------
rep('Reihenfolge = Abhängigkeit: Spätere Chargen nutzen die Owner früherer.\n',
    'Reihenfolge = Abhängigkeit: Spätere Chargen nutzen die Owner früherer.\n'
    'Umsetzungsfolge: U-02, U-03, U-01, U-04, U-05, U-06, U-07, U-08, U-09, U-10, U-11, U-12, U-13, danach U-14.\n'
    'U-15 läuft neben U-01 bis U-13. Die Tabelle steht in dieser Folge.\n')

charge_j = {
    'U-01': 'ja: J-07 (BF-015), J-37 (EG-077), J-45 (EG-030); sonst nein. Texte mit Wächter bleiben wörtlich (K-015: 9056/9235)',
    'U-02': 'ja: J-01, J-02, J-03, J-32, J-41; sonst nein',
    'U-03': 'ja: J-05, J-06; sonst nein',
    'U-04': 'ja: J-08 (BF-009, V-96), J-09 (BF-014), J-35 (EG-054), J-42; sonst nein',
    'U-05': 'ja: J-10 (BF-006), J-11 (BF-007), J-20 (EG-041), J-31 (EG-092); sonst nein',
    'U-06': 'ja: J-12 (BF-016), J-13 (V-37); EG-049 mit Parameter; sonst nein',
    'U-07': 'ja: J-14 (BF-013), J-39; EG-143 mit Parameter; sonst nein',
    'U-08': 'ja: J-15 (EG-158), J-16 (ED-5/ED-6), J-33, J-34, J-36; sonst nein',
    'U-09': 'ja: J-17 (BF-005), J-18 (BF-011), J-19 (EG-155), J-20 (EG-023), J-21 (Kea-URL IPv6), J-22 (V-98), J-46, J-47; sonst nein',
    'U-10': 'ja: J-23 (EG-074), J-24 (K-013), J-43, J-51 (EG-097); sonst nein',
    'U-11': 'ja: J-25 (EG-191), J-26 (EG-048), J-35 (EG-056), J-40; sonst nein',
    'U-12': 'ja: J-05, J-06 (ED-10), J-20 (EG-126), J-27 (BF-008), J-28 (BF-010), J-29 (BF-012), J-30, J-38, J-48, J-49, J-50; sonst nein',
    'U-13': 'ja: J-44 (Fehlervertrag); sonst nein (BF-008 liegt in U-12)',
    'U-14': 'ja: J-44 (SC2310/SC2312); sonst nein',
}
lines = text.split('\n')
done = set()
for i, l in enumerate(lines):
    m = re.match(r'\| (U-\d\d) ', l)
    if not m or m.group(1) not in charge_j or m.group(1) in done:
        continue
    cells = l.split(' | ')
    if len(cells) != 7:
        continue
    cells[3] = charge_j[m.group(1)]
    lines[i] = ' | '.join(cells)
    done.add(m.group(1))
assert done == set(charge_j), done ^ set(charge_j)
text = '\n'.join(lines)

# ---------- §4 ----------
rep_line('| EG-071 |',
         '| EG-071 | `SOT:LANCACHE_REPO_URL` | 52–55, 4737, 9622 | **Bootstrap-Ausnahme** für 55 und 9622: 9622 '
         '(I-0426 `lancache_repo_file_text`) lädt die SOT selbst (`load_script_dir_sot` 10334, Top-Level 10341). Vor 9622 gibt es keine '
         'SOT. 55 gilt vor jeder SOT (Wächter `-Fx`, E-0113 §14) | 55 und 9622 bleiben. 4737 läuft erst in einem Befehl (Dispatcher ab '
         '10346, also nach 10341) und liest die Repo-URL aus der SOT. Berichtigt: Die erste Fassung ließ 9622 die SOT nutzen |')
rep_line('| EG-181 |',
         '| EG-181 | `SOT:platform_arch` | 4147–4171 | wie EG-007; Preflight ohne Runtime. Aufrufer 1852, 7814, 9383 und 10049 '
         'laufen erst in Befehlen, also nach dem SOT-Laden 10341 | Plattformliste aus der SOT; J-09 |')
rep_line('| EG-025 |',
         '| EG-025 | `RS:dns::managed_zones` | nur retain: I-0424@9551-9556, I-0449@10700 | Preflight vor dem Start: Bash-Liste bleibt '
         '(§11 Satz 2) | keine Änderung; gleiche Fälle wie Rust per Test (E-0113 §14). Berichtigt: Die erste Fassung nannte '
         '`RS:stack::check_change` |')
rep_line('| EG-154 |',
         '| EG-154 | `RS:stack::check_change` | nur retain: I-0048, I-0049, I-0054, I-0424@9566, I-0449@10701 | wie EG-025 | Bash-Prüfung '
         'bleibt. Abweichungen vom Rust-Regelinhalt (BF-005, V-57, V-58): J-17. Berichtigt: Die erste Fassung nannte drei Stellen '
         'ohne Disposition |')
rep_line('| EG-100 |',
         '| EG-100 | `RS:ui::zone-snapshots` | nur retain: I-0411, I-0412 | – | keine Änderung |')
lines = text.split('\n')
hit = [i for i, l in enumerate(lines) if l.startswith('| EG-097 |')][:1]
assert len(hit) == 1
cells = lines[hit[0]].split(' | ')
cells[-1] = ('Inventar: consolidate I-0200@3731-3737; retain I-0199 und I-0378@8260-8263. Machbar ist die Umstellung nicht '
             '(E-0113 §14). Die Bash-Form bleibt, bis P08 über den Owner entscheidet: J-51 |')
lines[hit[0]] = ' | '.join(cells)
text = '\n'.join(lines)

# ---------- §5 Ergänzung + §5a ----------
V = {}


def v(nums, stand, einordnung):
    for n in nums:
        assert n not in V, n
        V[n] = (stand, einordnung)


v([1], 'Verdacht, statisch', 'J-35 (EG-054)')
v([2], 'Verdacht, nur bei Handänderung', 'J-35 (EG-056)')
v([3], 'bestätigt', 'J-21')
v([4], 'Verdacht, statisch', 'J-31 (EG-092)')
v([5], 'Mechanismus empirisch', 'J-32 (EG-005)')
v([6], 'Befund', 'J-01 (BF-001-Bereich)')
v([7], 'aufgegangen in V-25', 'J-16')
v([8], 'Hinweis außerhalb der Dateigrenze', 'keine Planzeile')
v([9], 'Verdacht', 'J-41')
v([10], 'statisch und Paketfakten', 'J-42')
v([11], 'statisch', 'J-42')
v([12], 'Nummer nie vergeben', 'keine Planzeile')
v([13], 'statisch, nicht reproduziert', 'J-42')
v([14], 'Mechanismus empirisch', 'J-12')
v([15], 'aufgegangen in BF-009', 'J-08')
v([16], 'statisch', 'J-31 (b)')
v([17], 'Probe rc 127', 'J-39')
v([18], 'bestätigt', 'J-05')
v([19], 'statisch', 'J-41 (EG-109)')
v([20], 'statisch', 'J-41 (EG-127)')
v([21], 'reproduziert, latent', 'U-03 Wächter (U-15); keine Korrektur ohne Wirkung')
v([22], 'keine Abweichung in setup.sh', 'keine Planzeile')
v([23], 'heute ohne Wirkung', 'U-03 Wächter (U-15)')
v([24], 'reproduziert', 'J-41 (EG-094)')
v([25], 'reproduziert', 'J-16 (ED-5)')
v([26], 'bestätigt', 'J-16 (ED-6, EG-111)')
v([27], 'reproduziert', 'J-40')
v([28], 'bestätigt (V-77)', 'J-32, J-48 (EG-101)')
v([29], 'statisch', 'J-32')
v([30], 'reproduziert', 'J-34 (EG-006)')
v([31], 'bestätigt', 'J-30')
v([32], 'Rückbaukandidat', 'J-40 (hängt an K-017)')
v([33], 'statisch', 'J-34 (EG-138)')
v([34], 'statisch', 'J-40')
v([35], 'statisch', 'J-39')
v([36], 'Prämisse widerlegt, weiter als V-67', 'keine Planzeile')
v([37], 'bestätigt', 'J-13')
v([38], 'statisch', 'J-39')
v([39], 'bestätigt', 'J-39')
v([40], 'statisch', 'J-39')
v([41], 'statisch nach Doku, Owner Compose', 'außerhalb setup.sh (Compose `restart`); keine Planzeile')
v([42], 'statisch', 'J-43')
v([43], 'statisch', 'J-34 (EG-144/EG-145)')
v([44], 'statisch, bedingt', 'J-33')
v([45], 'statisch', 'J-33')
v([46], 'statisch', 'J-33 (EG-055)')
v([47], 'statisch', 'J-33')
v([48], 'statisch', 'J-34')
v([49], 'aufgelöst als Anforderung an V-30', 'J-34 (EG-006)')
v([50], 'statisch', 'J-34')
v([51], 'statisch', 'J-34')
v([52], 'aufgegangen in V-46', 'J-33')
v([53], 'belegt', 'J-36')
v([54], 'Wirkung belegt (Probe 2), Erreichbarkeit für Port 53 nicht', 'J-36 (EG-152/EG-153)')
v([55], 'belegt', 'J-36')
v([56], 'Verdacht', 'J-36')
v([57], 'statisch', 'J-17 (EG-154)')
v([58], 'Verdacht, niedrig', 'J-17')
v([59], 'statisch', 'J-35 (EG-056)')
v([60], 'statisch', 'J-19 (EG-155)')
v([61], 'Befund, niedrig', 'J-30')
v([62], 'aufgegangen in V-25', 'J-16')
v([63], 'statisch; Kommentar nennt es gewollt', 'J-40')
v([64], 'statisch, eingeschränkt durch V-65', 'J-37')
v([65], 'statisch (Rust gelesen)', 'J-37 (EG-077)')
v([66], 'bestätigt', 'J-24')
v([67], 'erledigt mit V-36', 'keine Planzeile')
v([68], 'statisch', 'J-37 (EG-077)')
v([69], 'zurückgezogen (E-0097 §3.9)', 'keine Planzeile')
v([70], 'statisch, Wirkung hoch', 'J-39')
v([71], 'statisch, niedrig', 'J-39')
v([72], 'Verdacht, statisch', 'J-32')
v([73], 'statisch, niedrig', 'J-40')
v([74], 'statisch', 'J-40 (K-017)')
v([75], 'statisch', 'J-25')
v([76], 'Verdacht, nicht geprüft', 'P11-Probe vor U-13; ohne Bestätigung keine Änderung')
v([77], 'erledigt, weiter als V-28', 'J-32')
v([78], 'aufgegangen in BF-011', 'J-18')
v([79], 'aufgegangen in BF-004', 'J-02')
v([80], 'aufgegangen in BF-012', 'J-29')
v([81], 'aufgegangen in BF-013', 'J-14')
v([82], 'statisch, gleiche Ursache wie BF-013', 'J-14 (EG-177)')
v([83], 'statisch, gering', 'J-14 (EG-032)')
v([84], 'Mechanismus reproduziert, Auslöser nicht belegt', 'J-44')
v([85], 'statisch, nur bei Umgebungsfehler', 'J-14')
v([86], 'statisch, Wirkung offen', 'J-39 (EG-179)')
v([87], 'statisch, Wirkung offen', 'J-39 (EG-179)')
v([88], 'statisch', 'J-35 (EG-056)')
v([89], 'geplante Validierung (E-0106 §4)', 'P11-Probe zu U-13 (Schwärzung in debug)')
v([90], 'ohne Erreichbarkeit', 'keine Planzeile; Owner EG-181')
v([91], 'aufgegangen in BF-016', 'J-12')
v([92], 'Folge einer Konsolidierung', 'U-07: vor EG-144@9979-9980 in P09 belegen')
v([93], 'statisch', 'U-05 (EG-192), gleichwertig')
v([94], 'aufgegangen in BF-015', 'J-07')
v([95], 'widerlegt', 'keine Planzeile')
v([96], 'Befund (EG-115)', 'J-08')
v([97], 'erledigt', 'keine Planzeile')
v([98], 'offen (E-0112 §8.3)', 'J-22')
assert sorted(V) == list(range(1, 99))

src = {}
for l in open('/opt/lancache_ng/tmp/p07-vdef.txt', encoding='utf-8'):
    m = re.match(r'## V-(\d+) (E-\d{4}:\d+):', l)
    if m:
        src[int(m.group(1))] = m.group(2)
src.update({51: 'E-0090:276', 90: 'E-0111:72', 92: 'E-0107:83', 93: 'E-0108:87', 98: 'E-0112:161'})

vt = ['## §5a V-Punkte einzeln (V-1 bis V-98)', '',
      'Die Tabelle V in E-0111 §4 enthält nur V-90, V-92 und V-93. E-0112:132 sagt, E-0111 §1–§4 prüfe V-42 bis V-97 einzeln.',
      'Das stimmt nicht; diese Tabelle schließt die Lücke. Quelle ist die erste Fundstelle der Nummer (Suche mit `python3 -I` über',
      'evidence/, Rohliste `tmp/p07-vdef.txt`). „Stand“ nennt, wie weit der Nachweis reicht.',
      '',
      'Regel für die Einordnung: Ein Punkt, dessen Korrektur das Verhalten ändert, bekommt einen J-Punkt (Auftrag §12.1).',
      'Ein Verdacht ohne Beleg wird in P11 erst nachgewiesen. Ohne Bestätigung bleibt das Verhalten.',
      '',
      '| V | Quelle | Stand | Einordnung |', '| --- | --- | --- | --- |']
for n in range(1, 99):
    vt.append(f'| V-{n} | {src.get(n, "–")} | {V[n][0]} | {V[n][1]} |')
vt.append('')
rep('## §6 ShellCheck-Plan', '\n'.join(vt) + '\n## §6 ShellCheck-Plan')

# ---------- §6 ----------
rep_line('| SC2310 |',
         '| SC2310 | 1099 | Probe `.arbeit/sc2310-p1.sh` (mit `set -euo pipefail`) und `-p2.sh` (ohne): SC2310 kommt bei `if f`, '
         '`f \\|\\| …`, `rc=0; f \\|\\| rc=$?`, `f && …` und `! f`, unabhängig von `set -e`. Kein Befund nur bei `set +e; f; rc=$?; set -e` '
         'und bei nacktem `f`, das unter `-e` abbricht. Die erste Fassung (Fehlervertrag je Owner) entfernt den Befund also nicht. '
         'Ein Wrapper `status_of rc f` (Probe p3) ist zur Laufzeit gleich, bringt aber SC2034 und einen neuen Mechanismus '
         '(Manöverkritik §6.3). Verteilung: `\\|\\|` 824, `if` 155, `!` 66, `&&` 54, in 219 Funktionen. Null ohne `disable` ist eine '
         'Gestaltungsentscheidung: J-44 | U-14 nach J-44 |')
rep_line('| SC2249 |',
         '| SC2249 | 23 | `case` ohne `*)`. Alle 23 einzeln gelesen: Kein Treffer heißt überall „weiter mit dem Code nach `esac`“ '
         '(rc 0). (a) Filter mit Rückfall danach: 1087, 1119, 2015, 2020, 2025, 2139, 2248, 4559, 5821, 6928, 8056, 8256, 10305. '
         '(b) Statusfolge, nächste Prüfung danach: 6853, 6868. (c) Moduswert eines festen Satzes, Rest fällt durch: 1975, 6132, 6138, '
         '3318, 4225 („empty if none“), 7701 (`move` fällt durch), 10292, 10359. Für alle: `*) ;;` ist gleichwertig. Steht nach '
         '`esac` nur ein `return`, wandert es in `*)` (1119, 2139) | mit der Charge des Owners |')

# ---------- §8 ----------
rep('| J-04 | §13a EG-005 Wartezeit | Zeitgrenze nur in setup.sh | gleichwertig, bleibt; nur festgehalten | U-02 |\n', '')
rep_line('| J-20 |',
         '| J-20 | EG-023, EG-041, EG-126 | Prüfung an zweiter Stelle mit eigener oder ohne Meldung (LAN-Domain; `install <kanal>` '
         'ohne Grund für ausgemusterte Namen; fehlende Stack-`.env`) | Owner-Meldung überall | U-09/U-05/U-12 |')
rep_line('| J-12 |',
         '| J-12 | BF-016, V-14, V-91 | fremdes Repo → „in place“, später Abbruch; fremd besessener Checkout | In-place-Bedingung über '
         'den Checkout-Owner | U-06 |')
rep_line('| J-14 |',
         '| J-14 | BF-013, V-82, V-83, V-85 (EG-177, EG-032) | Signal im restore-Fenster startet halben Stack; Meldung „complete“ nach '
         'Signal; Arbeitsdateien bleiben bei Abbruch; `exit` im Handler | Abschlussflag statt `$?`, ein Rahmen für Arbeitsdateien | U-07 |')
rep_line('| J-16 |',
         '| J-16 | ED-5/ED-6, V-25 (= V-7, V-62), V-26 | IP_HTTP: setup.sh nur IPv4, Schema `ip`; Update stirbt an Werten, die '
         'Schema/Rust annehmen; IPv4-Regel am HTTPS-Schalter | eine Regel; Richtung offen | U-08/U-09 |')
rep_line('| J-17 |',
         '| J-17 | BF-005, V-57, V-58 | eigene LAN-Zone mit Schlusspunkt wird als Weiterleitung angenommen; Regel schmaler als Rust; '
         '`.` als „alle“ | Normalisierung und Regelinhalt wie Rust, Bash-Prüfung bleibt | U-09 |')
rep_line('| J-30 |',
         '| J-30 | V-31 / EG-134, V-61 | `UI_BIND_IP` als Kopie von `IP_HTTP`; toter Schlüssel `DHCP_PROXY_CUSTOM_OPTIONS` | nicht '
         'mehr schreiben; Compose leitet ab bzw. Rust liest `DHCP_CUSTOM_OPTIONS` | U-12 |')
new_j = [
    ('J-31', 'EG-092, V-4, V-16', 'fester Tag wird in I-0266 nicht geprüft (bei `sha-` meldet der erste Abbruch einen fehlenden Tag); `LANCACHE_SETUP_GIT_REF` trägt Code-Ref und Bootstrap-Ref', 'I-0266 prüft den Tag selbst, drei Leer-Prüfungen entfallen; (b) beide Fähigkeiten trennen (EG-038/EG-092)', 'U-05'),
    ('J-32', 'V-5, V-28 (V-77), V-29, V-72 (EG-005, EG-101)', 'Prüfung vor der Sperre; Rückschreiben ohne Sperre; Kanalwechsel kopiert `.env` bei laufender ui; kein Ausschluss zwischen Update-Läufen (Verdacht)', 'Prüfen und Schreiben unter `with_env_lock`; ein Ausschluss für update, auto-update, restore', 'U-02/U-07'),
    ('J-33', 'V-44, V-45, V-46 (V-52), V-47', 'erneuter Install über laufende Installation: `.env` ohne Kopie, ui offen nach Abbruch, kein Neustart, Converge-Tick läuft weiter', 'Kopie, Pause und Neustart wie beim Update (Owner EG-055)', 'U-08'),
    ('J-34', 'V-30, V-33, V-43, V-48, V-49, V-50, V-51 (EG-006, EG-138, EG-144)', 'Secondary: `--rotate` verwirft Werte; startet gestoppte Container; keine Host-Dienste bei negativem Gate; Token in argv; Prüfungen nach der Registrierung; Checkout vor der Entscheidung', 'eine Install-Folge mit Rollenparameter; Prüfen vor Handeln', 'U-08'),
    ('J-35', 'V-1, V-2, V-59, V-88 (EG-054, EG-056)', 'root- und Rollenprüfung fehlen oder kommen spät', 'Vorbedingungen am Befehlsanfang über die Owner', 'U-04/U-11'),
    ('J-36', 'V-53, V-54, V-55, V-56 (EG-152, EG-153)', 'Vorprüfung nur für `DNS_PORT`; `%dev`-Bindung als frei; `IP_HTTP` nicht am Host geprüft; keine LAN-Duplikatprüfung (Verdacht)', 'Port- und Adressprüfung für alle gebundenen Ports', 'U-08'),
    ('J-37', 'EG-077, V-64, V-65, V-68', 'Bool-Schlüssel gelten nur bei `1`; der ui-Speicherweg schreibt den Rohwert', 'ein Bool-Leser mit der Schemaform', 'U-01'),
    ('J-38', 'EG-033 (J-25, V-75)', '`cp -p` (1820, 1833, 2906, 5386, 7635, 8286) und `cp -a` (2770) neben dem Owner `copy_with_attributes` (`rsync -aH --numeric-ids`)', 'alle Kopien über den Owner; Besitz und Hardlinks ändern sich', 'U-12'),
    ('J-39', 'V-17, V-35, V-38, V-39, V-40, V-70, V-71, V-86, V-87 (EG-179)', 'Units und Konvergenz: Leerzeichen im Pfad; Timer hebt Stopp auf; OpenRC-Zeitplan und Docker-Stopp; ohne Dienstmanager kein Converge; Timer nach Update aus; Secondary und Installer ohne Konvergenz-Ausschluss', 'ein Lebenszyklus-Owner (U-07), Ausschluss für alle Starter', 'U-07'),
    ('J-40', 'V-27, V-32, V-34, V-63, V-73, V-74 (K-017)', 'Restore: Primary-Migration auf Secondary; Vorzustand ignoriert; Stopp vor der Prüfung (Kommentar nennt es gewollt); ohne Entpacker; Override-Datei bleibt', 'Prüfen vor Stoppen; Rolle aus dem Archiv; Override nach K-017', 'U-11'),
    ('J-41', 'V-9, V-19, V-20, V-24 (EG-094, EG-109, EG-127)', 'Prozessumgebung übersteuert `.env`; ungeprüfte `.env`-Werte', 'ein Leser mit fester Rangfolge wie Compose', 'U-02'),
    ('J-42', 'V-10, V-11, V-13', 'Buildx-Paketname falsch; Buildx fehlt, wenn Docker schon da ist; kein Rückfall auf `/usr/lib/os-release`', 'Paketname aus der Distribution; Buildx immer prüfen; os-release nach Norm', 'U-04'),
    ('J-43', 'V-42', '`reset-sign-in` wird vom nächsten Update aufgehoben', 'Update respektiert den Zustand „ohne Anmeldung“', 'U-10'),
    ('J-44', 'SC2310 (1099), SC2312 (103), V-84', 'Funktionen in Bedingungen und `$( )`: `set -e` wirkt nicht, `die` sieht aus wie „nichts gefunden“', '(a) `set +e`-Blöcke an den Aufrufen; (b) ein Wrapper; (c) Aufrufe ohne Bedingung umbauen. Null Befunde ohne `disable` braucht eine dieser Formen', 'U-13/U-14'),
    ('J-45', 'EG-030', '5989 meldet ein gewolltes Auslassen mit `print_warn`', '`print_skip`', 'U-01'),
    ('J-46', 'EG-050', 'Kea listet älteste zuerst, Stack und DNS neueste zuerst', 'eine Reihenfolge; K-015-Texte bleiben', 'U-09'),
    ('J-47', 'EG-073', 'Install leert den PXE-Server mit Warnung, Migration bricht bei „Dateiname ohne Server“ ab', 'eine Regel für beide Richtungen im Owner I-0059', 'U-09'),
    ('J-48', 'EG-101, V-28', 'Migration sichert und spielt die ganze `.env` zurück', 'nur die geänderten Schlüssel (wie Rust `edit_and_adopt`)', 'U-12'),
    ('J-49', 'EG-129', 'vier Tests für „alter Ort hält Daten“', 'ein Test im Owner I-0148', 'U-12'),
    ('J-50', 'EG-176', 'Altdatei: Rohtext (I-0211) gegen geprüften Wert (I-0378)', 'ein Übernahmeweg mit Prüfung', 'U-12'),
    ('J-51', 'EG-097', 'Passwort-Hash in Bash (3731–3737); Rust-Owner fehlt im alten ui-Image', 'Owner-Entscheidung; ohne Freigabe bleibt die Bash-Form', 'U-10'),
]
rows_j = '\n'.join(f'| {a} | {b} | {c} | {d} | {e} |' for a, b, c, d, e in new_j)
lines = text.split('\n')
k = [i for i, l in enumerate(lines) if l.startswith('| J-30 | V-31 / EG-134, V-61 |')]
assert len(k) == 1
k = k[0]
lines.insert(k + 1, rows_j)
text = '\n'.join(lines)
rep('Ohne Freigabe gilt: Der Owner erhält das alte Verhalten der Stelle (§2 Punkt 2).\n',
    'Ohne Freigabe gilt: Der Owner erhält das alte Verhalten der Stelle (§2 Punkt 2).\n'
    'J-04 der ersten Fassung ist gestrichen: Die Wartezeit von EG-005 ändert kein Verhalten.\n'
    'Gruppen mit Parameter statt Verhaltensänderung: EG-049 (Rückgabecode von `stack_up`) und EG-143 (Timer „nur aktivieren“).\n'
    'Sie gehören zur Sammelfreigabe.\n')

# ---------- Anhang A ----------
uch = {}
for l in text.split('\n'):
    m = re.match(r'\| (U-\d\d) \| \d+ \| \d+ \| (.*) \|$', l)
    if m:
        for n in m.group(2).split(', '):
            uch['EG-' + n] = m.group(1)
assert len(uch) == 176, len(uch)
jmap = {}
for jl in text.split('\n'):
    m = re.match(r'\| (J-\d\d) \| ([^|]*) \|', jl)
    if m:
        for g in re.findall(r'EG-\d{3}', m.group(2)):
            jmap.setdefault(g, []).append(m.group(1))
bf_eg = {'J-01': ['EG-001'], 'J-02': ['EG-003', 'EG-109'], 'J-03': ['EG-005'], 'J-05': ['EG-131'], 'J-08': ['EG-038', 'EG-115'],
         'J-09': ['EG-181'], 'J-10': ['EG-037'], 'J-11': ['EG-043'], 'J-12': ['EG-011'], 'J-18': ['EG-111'],
         'J-21': ['EG-064', 'EG-099'], 'J-24': ['EG-110'], 'J-28': ['EG-035'], 'J-29': ['EG-004'], 'J-16': ['EG-193']}
for j, gs in bf_eg.items():
    for g in gs:
        if j not in jmap.setdefault(g, []):
            jmap[g].append(j)
param = {'EG-049', 'EG-143'}
lines = text.split('\n')
start = [i for i, l in enumerate(lines) if l.startswith('## Anhang A')][0]
n_rows = 0
for i in range(start, len(lines)):
    l = lines[i]
    if l.startswith('| EG | Charge |'):
        lines[i] = l.replace('| EG | Charge |', '| EG | Nachweis | U-Charge | Verhalten |', 1)
    elif l.startswith('| --- | --- |') and lines[i - 1].startswith('| EG | Nachweis |'):
        lines[i] = '| --- | --- | --- | --- |' + l[len('| --- | --- |'):]
    else:
        m = re.match(r'\| (EG-\d{3}) \| ([^|]*) \|', l)
        if not m:
            continue
        g = m.group(1)
        if g in retain_only:
            beh = '– (nur retain)'
        elif g in jmap:
            beh = ', '.join(sorted(set(jmap[g])))
        elif g in param:
            beh = 'Parameter'
        else:
            beh = 'nein'
        lines[i] = f'| {g} | {m.group(2).strip()} | {uch[g]} | {beh} |' + l[m.end():]
        n_rows += 1
assert n_rows == 162, n_rows
last = max(i for i, l in enumerate(lines) if re.match(r'\| EG-\d{3} \|', l) and i > start)
lines.insert(last + 1, '| Sammelzeile: ' + ', '.join(retain_only) + ' | – | '
             + ', '.join(f'{g[3:]}→{uch[g]}' for g in retain_only)
             + ' | – (nur retain) | je Gruppe in inventory.tsv | – | – | – | alle Stellen der Gruppe | – |')
text = '\n'.join(lines)
rep('stammt; die Umbau-Charge steht in §1. ',
    'stammt (Spalte „Nachweis“); „U-Charge“ ist die Umbau-Charge aus §1. „Verhalten“: „nein“ = gleichwertige Form (Sammelfreigabe),\n'
    '„Parameter“ = Owner bekommt einen Parameter, Verhalten gleich, J-xx = Freigabe nötig (§8), „– (nur retain)“ = keine Änderung.\n'
    f'Die {len(retain_only)} Gruppen nur mit retain: {", ".join(retain_only)}.\n'
    'J-Punkte ohne Gruppenbezug (J-06, J-13, J-27, J-33, J-39, J-40, J-42, J-43, J-44) wirken an einzelnen Stellen; §8 nennt die Charge.\n')

open(path, 'w', encoding='utf-8', newline='').write(text)
print('ok', len(text.split('\n')), 'retain', retain_only, file=sys.stderr)
