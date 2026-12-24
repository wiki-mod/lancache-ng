export const meta = {
  name: 'setup-sh-gesamtpruefung',
  description: 'Gesamtprüfung von setup.sh: sechs Abschnitte mit Gegenprüfung, Querverweise, VM-Prüfskripte',
  phases: [{ title: 'Prüfen', model: 'sonnet' }, { title: 'Gegenprüfen', model: 'sonnet' }, { title: 'Zuarbeit' }],
}
const CHECKLISTE = @@CHECKLISTE@@
const P = '/opt/lancache_ng/tmp/sc/pruef'
const RAHMEN = `Du arbeitest im Projekt wiki-mod/lancache-ng an der Prüfung von setup.sh. Antworte auf Deutsch, auch im Denken; Code, Befehle und Zitate bleiben im Original.

Grenzen dieses Auftrags:
- Nur lesen, außer es ist unten ausdrücklich ein Ausgabeordner genannt. Kein git-Befehl, der etwas ändert, kein Commit, kein Push, kein GitHub-Schreibzugriff, kein Docker.
- setup.sh wird NIE ausgeführt, auch nicht mit "help". Erlaubt sind Lesen, grep, awk, sed -n, diff, bash -n.
- Du startest keine weiteren Agents.
- Kein Schreiben in /, /tmp oder /root. Keine Unterdrückung von Fehlern.
- Jede Aussage braucht einen Beleg: Zeilennummer in neu.sh und, wo es um Verhalten geht, in alt.sh. Was du nicht geprüft hast, nennst du nicht geprüft. Lieber wenige belegte Funde als viele Vermutungen.

Dateien (eingefroren, nur lesen):
- ${P}/neu.sh: die neue Fassung, 13406 Zeilen
- ${P}/alt.sh: setup.sh aus current_dev, der Ausgangsstand
- ${P}/funktionen.tsv: je Funktion Zeile und Länge neu/alt und Zweck; '-' heißt nur in einer Fassung
- ${P}/AGENTS.md: Regelwerk. Lies zuerst vollständig die Regeln AG-LAW-001, AG-INT-001, AG-INT-002, AG-CODE-011 bis AG-CODE-014, AG-VAL-004, AG-VAL-030, AG-VAL-032 und AG-OP-006 bis AG-OP-011 (grep -n nach der Kennung).
- /opt/lancache_ng/scratch/setup.sh/evidence/E-0133.md und E-0136.md bis E-0153.md: Nachweise der freigegebenen Änderungen. Eine Verhaltensänderung, die dort begründet ist, ist gewollt und kein Fund.

Hintergrund: "set -e" ist absichtlich entfernt, an seiner Stelle steht "set -uo pipefail" mit ausdrücklicher Behandlung ("|| return $?", "|| exit $?", "|| die"). "return" ist richtig, wenn ein Aufrufer den Status auswertet, sonst "exit". Kein Kommentar darf ShellCheck abschalten.

Pflichtvorlage des Repos (wörtlich). Ausdrücklich ausgenommen, weil dies ein reiner Leseauftrag ohne eigenen Worktree, Zweig, Commit, PR und GitHub-Zugriff ist: Do 3, 4, 5, 7, 8, 10, 11, 12, 13, 14 (die Gesamtprüfung macht der Koordinator), 17 und Don't 7 (Funde melden statt beheben). Der Abnahmebericht aus Do 2 steht im Feld "abnahme" und nennt drei gelesene Regelkennungen.

---- BEGIN CHECKLISTE ----
${CHECKLISTE}
---- ENDE CHECKLISTE ----

`
const FUND = { type: 'object', properties: {
  art: { type: 'string', enum: ['fehler', 'rueckschritt', 'doppelt', 'entbehrlich', 'regel'] },
  zeile_neu: { type: 'integer' }, zeile_alt: { type: 'integer' }, funktion: { type: 'string' },
  befund: { type: 'string' }, ausloeser: { type: 'string', description: 'konkrete Eingabe oder Lage und falsches Ergebnis; bei doppelt/entbehrlich: die andere Stelle' },
  vorschlag: { type: 'string' }, zeilen_ersparnis: { type: 'integer' }, sicherheit: { type: 'string', enum: ['belegt', 'wahrscheinlich'] },
}, required: ['art', 'zeile_neu', 'funktion', 'befund', 'ausloeser', 'vorschlag', 'sicherheit'] }
const BERICHT = { type: 'object', properties: {
  abnahme: { type: 'string' }, gelesen: { type: 'string', description: 'tatsächlich gelesene Zeilenbereiche in neu.sh und alt.sh' },
  funde: { type: 'array', items: FUND }, nicht_geprueft: { type: 'array', items: { type: 'string' } },
}, required: ['abnahme', 'gelesen', 'funde', 'nicht_geprueft'] }
const URTEIL = { type: 'object', properties: {
  urteile: { type: 'array', items: { type: 'object', properties: {
    nr: { type: 'integer' }, haelt: { type: 'boolean' }, begruendung: { type: 'string' }, vorschlag_richtig: { type: 'boolean' } },
    required: ['nr', 'haelt', 'begruendung', 'vorschlag_richtig'] } },
  zusaetzlich: { type: 'array', items: FUND } }, required: ['urteile', 'zusaetzlich'] }
const G = [1, 2245, 4502, 6532, 8931, 11200, 13407]
const TEILE = [0, 1, 2, 3, 4, 5].map(i => ({ nr: i + 1, von: G[i], bis: G[i + 1] - 1 }))

const pruefung = pipeline(TEILE,
  t => agent(`${RAHMEN}Aufgabe: Prüfe neu.sh Zeile ${t.von} bis ${t.bis} vollständig, Zeile für Zeile, in Blöcken von höchstens 400 Zeilen. Suche zu jeder Funktion die alte Fassung in alt.sh und vergleiche das Verhalten.
Melde:
1. fehler/rueckschritt: falsches Verhalten bei einer konkreten Eingabe oder Lage; verlorener Fehlerstatus; "exit" in einer Funktion, deren Aufrufer weiterarbeiten soll; "return", das kein Aufrufer auswertet; eine Meldung, die nicht mehr stimmt; Teiländerungen, die nach einem Abbruch liegen bleiben; Aufruf einer Funktion vor ihrer Definition; Bruch von curl | bash.
2. doppelt: dieselbe fachliche Fähigkeit hat zwei Owner (AG-CODE-011). Vergleiche nach Verhalten, nicht nach Namen. Nutze funktionen.tsv und grep über die ganze Datei. Nenne beide Stellen und den richtigen Owner.
3. entbehrlich: Code, der ohne Verlust an Verhalten oder Fehlermeldung wegfallen oder kürzer werden kann (Zwischenvariablen, Hüllfunktionen mit nur einem Aufrufer, tote Zweige). Mit geschätzter Zeilenersparnis. Die Datei ist um 17 Prozent gewachsen; das soll sinken.
4. regel: klarer Verstoß gegen eine der gelesenen Regeln.
Nicht melden: Geschmack, Umbenennungen, Kommentarstil, alles, was in den Nachweisen als gewollt steht.`, { label: `prüfen:${t.von}-${t.bis}`, phase: 'Prüfen', model: 'sonnet', schema: BERICHT }),
  (b, t) => b && b.funde.length ? agent(`${RAHMEN}Aufgabe: Versuche, jeden der folgenden Funde zu neu.sh Zeile ${t.von} bis ${t.bis} zu widerlegen. Lies dafür den Code selbst, alle Aufrufer und die alte Fassung. Prüfe auch die Nachweise: Ist das Verhalten dort als gewollt begründet, hält der Fund nicht. Prüfe getrennt, ob der Vorschlag richtig wäre und nichts anderes bricht. Bei Unsicherheit: haelt=false mit Begründung. Gib zu jedem Fund ein Urteil mit seiner Nummer ab. Fallen dir dabei eigene belegte Fehler auf, trage sie unter "zusaetzlich" ein.
Funde: ${JSON.stringify(b.funde.map((f, i) => ({ nr: i, ...f })))}`, { label: `gegen:${t.von}-${t.bis}`, phase: 'Gegenprüfen', model: 'sonnet', schema: URTEIL })
    .then(u => ({ teil: t, bericht: b, urteil: u })) : { teil: t, bericht: b, urteil: null })

const QUER = { type: 'object', properties: { abnahme: { type: 'string' }, geprueft: { type: 'array', items: { type: 'string' } },
  abweichungen: { type: 'array', items: { type: 'object', properties: { datei: { type: 'string' }, zeile: { type: 'integer' }, zitat: { type: 'string' }, setup_sh: { type: 'string', description: 'was neu.sh tatsächlich tut, mit Zeile' }, neu_oder_alt: { type: 'string', enum: ['durch die neue Fassung', 'schon vorher', 'unklar'] }, vorschlag: { type: 'string' } }, required: ['datei', 'zeile', 'zitat', 'setup_sh', 'neu_oder_alt', 'vorschlag'] } } },
  required: ['abnahme', 'geprueft', 'abweichungen'] }
const W = '/opt/lancache_ng/worktree/setup_sh_konsolidierung'
const zuarbeit = parallel([
  () => agent(`${RAHMEN}Aufgabe: Gleiche die Dokumentation mit neu.sh ab. Durchsuche in ${W} die Dateien README.md, docs/**, deploy/**, config/**, services/** und .github/** (ohne CHANGELOG, ohne den Ordner .setup-sh-arbeitsstand) nach allem, was setup.sh nennt: Befehle, Optionen, Pfade, .env-Schlüssel, Unit-Namen, Meldungstexte, Funktionsnamen von setup.sh, Exitcodes. Prüfe je Fundstelle, ob neu.sh das so noch tut. Nenne nur Abweichungen, jede mit wörtlichem Zitat, und liste unter "geprueft" alle durchsuchten Dateien mit Fundstellen.`, { label: 'querverweise', phase: 'Zuarbeit', model: 'haiku', schema: QUER }),
  () => agent(`${RAHMEN}Aufgabe: Schreibe ausführbare Prüfskripte für zwei Wegwerf-VMs. Grundlage ist /opt/lancache_ng/scratch/setup.sh/evidence/raw/p11/vm-faelle.md (vollständig lesen) und das echte Verhalten in neu.sh (Hilfetexte, Fragen des Assistenten, Meldungen, Pfade). Ausgabeordner, einziger Schreibort: /opt/lancache_ng/scratch/setup.sh/evidence/raw/p11/vm/ .
Dateien: lib.sh (Beobachtung vor und nach dem Fall gemäß Abschnitt 2, Vergleich, Protokoll je Fall mit Ergebnis OK/FEHLER/NICHT GELAUFEN; Geheimnisse nie ausgeben), je Fallgruppe ein Skript, das für Debian/systemd und Alpine/OpenRC läuft, und ablauf.md mit Reihenfolge, Snapshots und was der Mensch vorher eintragen muss (IPs, Zielcommit als Variablen in einer Datei werte.env.beispiel). Sicherung: Jedes Skript bricht ab, wenn die Datei /root/WEGWERF-VM fehlt. bash, set -uo pipefail, ausdrückliche Fehlerbehandlung, kein "|| true", kein shellcheck disable. Der Assistent wird über ein Pseudo-Terminal mit den echten Fragetexten bedient; prüfe jeden Fragetext in neu.sh. Prüfe jedes Skript mit bash -n. Nichts davon ausführen. Melde, welche Fälle V001 bis V038 abgedeckt sind, welche nicht und warum.`, { label: 'vm-prüfskripte', phase: 'Zuarbeit', model: 'sonnet', schema: { type: 'object', properties: { abnahme: { type: 'string' }, dateien: { type: 'array', items: { type: 'string' } }, abgedeckt: { type: 'array', items: { type: 'string' } }, nicht_abgedeckt: { type: 'array', items: { type: 'string' } }, offen: { type: 'array', items: { type: 'string' } } }, required: ['abnahme', 'dateien', 'abgedeckt', 'nicht_abgedeckt', 'offen'] } }),
])
const [a, z] = await Promise.all([pruefung, zuarbeit])
return { abschnitte: a, querverweise: z[0], vm: z[1] }
