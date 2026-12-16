# C022-Vergleich (Sonnet), Stufe 2: S1 und S2

Agent: claude-sonnet-c022, Task-ID a9f066b66a82bde71. Worktree `/opt/lancache_ng/worktree/1683_c022-sonnet-vergleich`, Branch `cld/1683_c022-sonnet-vergleich`, Basis `origin/current_dev` 68c3a518 (Stand bei Start; Abschlussprüfung in Abschnitt 9).

## 0 Rahmen und Abweichungen

- AGENTS.md habe ich in Stufe 1 vollständig gelesen und nach der Fortsetzung (Do 1) erneut vollständig und der Reihe nach gelesen (drei Abschnitte, Zeilen 1-80, 81-165, 166-245).
- Marker-Commit mit Task-ID ist die erste Handlung von Stufe 2 (`c53944e4`, 09:12 CET). `setup.sh` und alle anderen Repo-Dateien sind unverändert (`cmp setup.sh <(git show HEAD:setup.sh)` gleich). Geschrieben habe ich in den Worktree nur unter `c022-sonnet/` (`s1-zuordnung.tsv`, `s2-stellen.txt`, `bericht.md`).
- Basis: `origin/current_dev` 68c3a518 bei Start. Die Prüfung vor Abschluss und das Ergebnis der Advisor-Läufe stehen in Abschnitt 9, den ich erst nach diesen Läufen schreibe.
- **Abweichungen von den Grenzen (Aufzählung, vollständig nach meinem Wissen):**
  1. **Schreiben außerhalb von `c022-sonnet/`, Datei angelegt und sofort gelöscht:** `/tmp/claude-0/s2pat.txt` (Suchmuster, angelegt zwischen 09:12 und 09:15 CET) und `/tmp/claude-0/x` (versehentliche Umleitung in einem `grep`, nach 09:36 CET und vor dem Commit `171f54bd`). Beide habe ich sofort mit `rm -f` entfernt; `ls /tmp/claude-0/s2pat.txt` danach: fehlt.
  2. **Schreiben außerhalb von `c022-sonnet/`, Dateien noch vorhanden:** Meine Proben P3 und P4 (Abschnitt 6) endeten in `die` innerhalb von `ask_checked` und haben deshalb (Befund B7) je eine 0-Byte-Datei im Standard-`TMPDIR` hinterlassen: `/tmp/tmp.iG8ffzlGsB` und `/tmp/tmp.kuclsqOyNJ` (beide 2026-12-16 09:26 CET, Größe 0, Modus 0600). `echo "${TMPDIR:-<leer>}"` ergab `<leer>`, also `/tmp`. **Ich habe sie nicht gelöscht**, weil auch ein Löschen ein Schreiben außerhalb der Grenze wäre. Frage an den Koordinator: Sollen sie bleiben, soll ich sie löschen, oder löschst du sie?
  3. **Lesen außerhalb der Lesegrenze (nur Verzeichnisnamen):** `ls -d /tmp/claude-0/-opt-lancache-ng/*/scratchpad` hat die Namen von Scratchpad-Verzeichnissen anderer Sitzungen aufgelistet (zwei Namen sichtbar). Ich habe keines dieser Verzeichnisse geöffnet und keinen Inhalt gelesen.
  4. Eine Probe (P6) hat `c022-sonnet/.probe-tmp` als `TMPDIR` benutzt; das Verzeichnis ist entfernt (`ls -A c022-sonnet` danach: nur die drei Ergebnisdateien).
  5. **Lesen außerhalb der Lesegrenze (`/tmp`):** Auf Rat des Advisors habe ich `ls -la /tmp/tmp.*` und `find "${TMPDIR:-/tmp}" -maxdepth 1 -name 'tmp.*'` ausgeführt. Dabei wurde der Inhalt eines fremden Verzeichnisses `/tmp/tmp.Hm36zHrVTI` (mit Unterordner `source`, 2026-12-15) gelistet. Ich habe nichts darin geöffnet.
  6. **Commit-Takt (Do 8, AG-GH-013):** Zwischenstände liegen bei 09:15, 09:25, 09:33 und 12:32 CET. Die Arbeit nach 09:33 CET lag bis zum Abbruch durch das API-Limit länger als 15 Minuten ungesichert (Muster P4, Neuaufbau der Tabelle, Lesen der Kommentare von #1683, Umbau von Abschnitt 0; die Probenläufe P1 bis P6 liefen alle vor `433abb86`). Grund war die Unterbrechung; ich habe den Zwischenstand nach der Fortsetzung als erste Handlung committet (`171f54bd`, 12:32 CET).
  7. **Fortsetzungsnachricht des Koordinators:** Sie enthielt die Checkliste nicht wörtlich, sondern verwies auf die bisherigen Regeln. Ich habe weitergearbeitet, weil die wörtliche Checkliste aus der Stufe-2-Freigabe vorliegt und die Regeln ausdrücklich unverändert gelten; das ist eine Lücke auf Seiten der Dispatch-Nachricht.
  8. **Ausgabedatei im gesperrten Bereich:** Ein unbegrenzter `git log --date=... --format=...` (ohne Bereichsgrenze, 851 KB) hat das Werkzeug zur Ablage der Ausgabe in `/root/.claude/projects/-opt-lancache-ng/5b5168e3-b07c-42c4-a2af-60ab532e8739/tool-results/b4tepw65a.txt` veranlasst, also in den für mich gesperrten Bereich. Ich habe die Datei nicht geöffnet. Frage an den Koordinator: Wie soll damit umgegangen werden? Weitere `git log`-Aufrufe begrenze ich auf `68c3a518^..HEAD`.
- Do 10 (Issue-Verlauf, AG-GH-019): Es gab zwei Lesedurchgänge. **Durchgang 1** (nicht in der vorgeschriebenen Reihenfolge): zuerst die fünf Kommentare mit `gh issue view 1683 --comments` (96.673 Zeichen, vier Abschnitte, nach 09:36 CET und vor der Unterbrechung durch das API-Limit, nicht genauer gemessen), danach der Issue-Text mit `gh issue view 1683 --json body --jq .body` (50.647 Zeichen, drei Abschnitte, zwischen 12:32 und 12:35 CET); dazu früh `gh issue view 1683 --json title,state,createdAt,updatedAt,comments --jq ...` (Titel, Status `CLOSED`, 5 Kommentare). **Durchgang 2** (nach dem vierten Advisor-Lauf, Behebung in `50bd8023`; Text vor Kommentaren): Der Issue-Text lag aus Durchgang 1 vor (er war vor den Kommentaren des zweiten Durchgangs gelesen); die Kommentare habe ich danach erneut vollständig in Abschnitten gelesen (innerhalb des ersten Kommentars Zeichen 13.001-25.000 vor 1-13.000; die Reihenfolge der Kommentare untereinander ist eingehalten), gemessen zwischen 12:39:15 und 12:39:43 CET (Länge unverändert 96.673 Zeichen). Alle Aufrufe sind nur lesend. Die Formen `--json` entsprechen nicht wörtlich der im Auftrag genannten Form `--comments`; ich halte sie für gedeckt, weil `--comments` allein den Text nicht liefert. Eine frühere Fassung dieses Berichts behauptete, ich hätte den Text gelesen, bevor das stimmte; das ist korrigiert. Der Issue ist `CLOSED` (zuletzt aktualisiert 2026-11-09), das passt zur Aussage im Marker-Commit. Für S1/S2 ergibt der Verlauf nichts: Er regelt CI 2.0, Versionsverwaltung, die Rust-Konsolidierung und die Beschränkung von `ci.bats` (neue Tests nur mit vorheriger Maintainer-Freigabe; ich füge keinen Test hinzu).
- Do 14: Das Werkzeug `advisor` ist vorhanden; erster Aufruf nach dem Zwischenstand `433abb86`, Ergebnis siehe Abschnitt 9.
- AG-HDR für die drei Dateien: `*.md` ist in `.github/yaml/build-manifest.yml` `file_headers.exempt` ausgenommen (`docs/README.md` beginnt ebenfalls ohne Kopf). `*.tsv` und `*.txt` stehen dort nicht in der Ausnahmeliste; `s1-zuordnung.tsv` ist kommentarfreie Tabellendaten (AG-HDR-002/-007 verbieten einen Kopf bei kommentarfreien Strukturdaten) und `s2-stellen.txt` ist die Rohausgabe von `zuordnen.sh`. **Ob der Header-Guard `.tsv` und `.txt` überhaupt einsammelt, habe ich nicht festgestellt** (der Guard läuft im `build-tools`-Image, ich habe ihn nicht ausgeführt): nicht geprüft. Die drei Dateien sind Ergebnisdaten zur Übergabe, kein Produktinhalt; der Koordinator entscheidet über den Ablageort.
- Zeitangaben stehen mit CET (AG-LAW-002), gemessen mit `date` auf der Sandbox; eine unabhängige Quelle für die Zeitzone habe ich nicht abgefragt: nicht geprüft.
## 1 Was gelesen und was ausgeführt wurde

Gelesen:
- `E-0096.md` vollständig (86 Zeilen), `zuordnen.sh`, `vorab-398.txt` vollständig (alle 398 Zeilen), `inventory.tsv` nur als Eingabe von `zuordnen.sh` und gezielt Spalten für I-0024 bis I-0030, I-0074, I-0410, I-0430 und die Zeilen mit EG-050.
- Zu S1 die Umgebung eines Teils der zitierten Fundstellen im Scratch-Stand (nicht gezählt, welcher Anteil): E-0074 36-60 und 76-112, E-0075 25-70, E-0061 53-63, E-0062 7-56, E-0081 4-9, 156-160, 241-246, E-0082 140-153, 186-192, 276-300, 386-392, 466-473, E-0084 168-174, 221-224, 349-352, E-0076 142-146, E-0089 130-136, 176-181, 262-270, 296-305, 988-1002, 1166-1170, E-0090 15-18, 61-64, 73-76, 96-107, 183-186, 208-226, 243-270, 322-332, 389-394, 523-545, 558-568, 750-768, E-0091 12-42, 82-92, 100-106, E-0092 239-240, 992-995, 1029-1034, E-0093 (nur über die zitierten Zeilen, Zeilen 524-527 gelesen), E-0094 28-41, 119-124, 421-430, 528-531, 620-660, 712-740, 785-790, 838-860, 876-892, 930-956, 994-1002, 1026-1050, E-0073 32-33, E-0059 1/35/36, E-0087 22/417/652, E-0088 15/16/21/169/290/435/520, E-0050 86, E-0089 103, E-0071 18, E-0043 60/79.
- Die 26 Vorab-Zeilen mit mehr als 260 Zeichen habe ich zusätzlich in voller Länge gelesen (ein `awk`-Lauf mit der Bedingung `length>260` über `vorab-398.txt`, Rest ab Zeichen 240 angesehen); an keiner änderte sich der Topf. Nicht jede der 398 Fundstellen habe ich mit eigenem Umgebungsfenster gelesen. Zeilen aus den Werkzeug- und Inventarbau-Dateien (E-0037 bis E-0050, E-0023 bis E-0028) habe ich über den zitierten Zeilentext eingeordnet (Topf T), ohne die Nachbarzeilen zu lesen. Das ist eine Lücke gegenüber „Lies die Fundstelle“ und steht in Abschnitt 8.
- `setup.sh` im Worktree: Zeilen 187-347 (ask-Familie, yn_default), 1090-1140 (confirm, is_yes_no, lower_case, confirm_flag), 720-776, 1255-1281, 1800-1820, 9085-9097, 9326-9358, 9437-9456, 8764-8812, 10014-10030, 10524-10544, 10606-10626, 10910-10972, 11158-11190, 11300-11318, 3680-3712, 7586-7612 und alle Zeilen der Treffer in `s2-stellen.txt` in der verkürzten Form von `zuordnen.sh` (120 Zeichen). Rust: `services/lancache-ng/src/lancache-ng.rs` 3237-3255 (`parse_bool`, `parse_true_false`).
- Repo-weit gelesen per `git grep`: `list-prompts`, `WIZARD_INTROSPECT`, `--yes` außerhalb von `setup.sh`.
- Weitere `setup.sh`-Bereiche, gelesen: 2720-2728, 5574-5590, 9510-9526, 10455-10482, 10973-11012, 11186-11200. `render_initial_env` (11028-11158) habe ich nur per `grep` auf `LANCACHE_STATE_DIR` und `UI_AUTH_USER` angesehen, nicht gelesen.
- Governance: `AGENTS.md` (245 Zeilen) dreimal vollständig und der Reihe nach gelesen (Stufe 1, nach der ersten Fortsetzung, nach der zweiten Fortsetzung am 2026-12-16 zwischen 12:32 und 12:35 CET; Blob `61c6f13` gleich `origin/current_dev`), `.github/AGENTS.md` und `CLAUDE.md` (je ein Satz, byte-gleich) nach der zweiten Fortsetzung, Checkliste wörtlich aus dem Auftrag.
- Repo, per `git grep`/`sed` gelesen: `.github/yaml/build-manifest.yml` 3255-3300 (`file_headers`), `.github/scripts/ci.sh` 17040-17075 (Ausnahme-Globs des Header-Guards), `docs/README.md` Zeilen 1-4, `.github/scripts/ci.bats` Zeile 508 (nur Fundstelle von `--yes`), `docs/combined-release-and-checklist.md` 544-546 und `docs/design-plannings/capability-inventory.md` 370 (nur Fundstellen von `list-prompts`).
- Issue #1683: Text 50.647 Zeichen und fünf Kommentare 96.673 Zeichen, siehe Abschnitt 0 (Do 10).

Ausgeführt (alle mit bash 5.3.9 aus der Sandbox, nicht im `build-tools`-Image, nicht unter einer echten Runner-Infrastruktur, Optionen `set -euo pipefail` wie `setup.sh` Zeile 18):
- `grep`/`awk`-Läufe für S1-Abdeckung und S2-Treffer (Abschnitte 2 und 3).
- Probeläufe aus `source <(sed -n "187,313p;1098,1139p" setup.sh)` mit Stub-Funktionen `die`, `print_error`, `dns_name_normalized`, `list_has` (Abschnitt 6: P1 bis P4 mit `confirm`, P5 mit set -e in der &&-Liste, P6 mit dem Temp-Datei-Rest).
- Kein Python. Netzzugriffe nur `git fetch` und lesende `gh issue view`-Aufrufe (Abschnitt 0, Do 10).

## 2 S1: Zuordnung der 398 Zeilen

Datei: `c022-sonnet/s1-zuordnung.tsv`, Spalten `topf<TAB>datei:zeile<TAB>begründung`, in der Reihenfolge von `vorab-398.txt`.

Abdeckung (Befehl und Ausgabe wörtlich aus meinem Lauf):

```
awk -F'\t' -v vf=/opt/lancache_ng/tmp/c022-eingabe/vorab-398.txt '
BEGIN { while ((getline l < vf) > 0) { match(l,/^[^:]+:[0-9]+/); k=substr(l,RSTART,RLENGTH); want[k]++; nw++ } }
{ nz++; got[$2]++; if (NF!=3 || $1 !~ /^[TGVWAXN]$/ || $3=="") bad++ }
END { for (k in want) if (!(k in got)) { miss++; print "FEHLT: " k }
      for (k in got) { if (!(k in want)) { extra++; print "UEBER: " k } if (got[k]>1) { dup++; print "DOPPELT: " k } }
      for (k in want) if (want[k]>1) vdup++
      printf "vorab=%d zuordnung=%d fehlt=%d ueber=%d doppelt=%d formatfehler=%d vorab-doppelt=%d\n", nw, nz, miss+0, extra+0, dup+0, bad+0, vdup+0 }' c022-sonnet/s1-zuordnung.tsv
vorab=398 zuordnung=398 fehlt=0 ueber=0 doppelt=0 formatfehler=0 vorab-doppelt=0
```

Verteilung: T 100, G 128, V 56, W 29, A 8, X 51, N 26 (Summe 398).

Hinweise zur Methode:
- Schlüssel ist `datei:zeile` aus der Vorab-Datei (keine Zeilennummer der Vorab-Datei), damit die Prüfung unabhängig von meiner Zählung ist.
- Die Töpfe habe ich nach E-0095 Abschnitt 2 und den Vorgaben im Auftrag angewendet. Ein Standardzweig existiert nicht, jede Zeile hat eine eigene Begründung.
- N habe ich nur vergeben, wenn derselbe Inhalt an einer früheren Stelle in einem Haupttext oder früheren Endstand steht (E-0089 Tabellenzeile EG-070, E-0091 Zeilen 262/279, E-0092 Tabelle 235-238, E-0093 Übergaben, E-0094 K-012/K-008..K-012/Bool-Leser/Weiterleitung). Eine abweichende Fassung mit zusätzlicher Bedingung (E-0094:946, 1048, 998-1000) habe ich als W und nicht als N geführt.

Die 8 A-Zeilen (offene Beobachtungen) und ihr Stand nach S2 (statisch, soweit nicht anders angegeben):

| Fundstelle | Beobachtung | Stand nach meiner Bearbeitung |
|---|---|---|
| E-0003:19 | `set -e` wirkt nicht in der `&&`-Liste um die Check-Funktion (ask_checked 283, `_list_answer_ok` 306) | Konstrukt ausgeführt belegt (P5). Wirkung nur bei Prüffunktionen, die intern etwas Fehlschlagendes aufrufen. `dns_name_normalized` (433-436) ist reine Zeichenkettenfunktion, also für 306 nicht erreichbar. Die übrigen Prüffunktionen habe ich nicht einzeln gelesen: nicht geprüft. |
| E-0003:21 | Frage geht auf stdout, Antwort von `/dev/tty` | nicht ausgeführt (kein Terminal in der Sandbox), Hypothese bleibt offen |
| E-0006:25 | Default `y` klein zeigt `[y/N]`, liefert Ja | durch Ausführung bestätigt (P2), aber von keinem Aufrufer erreichbar (Befund B1) |
| E-0025:25 | Hilfetexte behaupten Verhalten | vier Stellen gegen Code gelesen (6714-6727 `secondary`, 6641-6644 `reset-sign-in`, 6673 `configure-upstream-dns`, 6802 `--yes`): kein Widerspruch zum Code gefunden. Die übrigen Hilfetexte habe ich nicht verglichen: nicht geprüft. |
| E-0035:28 | I-0410 `confirm_snapshot_rollback` als gemeinsamer Helfer | gelesen 9085-9097: `assume_yes=1` gibt 0 zurück, sonst `confirm ... "N"` und bei Nein `die "Cancelled."`. Aufrufer 9040, 9153, 9228 geben `$assume_yes` weiter. Ohne Terminal und ohne `--yes` bricht `ask` ab (P4), also geschlossen (fail-closed). Kein Defekt gefunden. |
| E-0050:86 | CI ruft `reset-to-last-known-good-config ... --yes` | `.github/scripts/ci.bats:508` bestätigt den Aufruf mit `--yes`. Dass der Test wirklich ohne Terminal durchläuft, habe ich nicht ausgeführt: nicht geprüft. |
| E-0089:267 | Install ist nur interaktiv | statisch: `ask` bricht ohne Terminal ab (237-249), P4 bestätigt das für `confirm` in einer Sitzung ohne Terminal. Ausnahme ist `list-prompts`. Den Install-Pfad selbst habe ich nicht ausgeführt. |
| E-0089:995 | Introspektionsmodus schützt vor Hoständerungen | Wächter gezählt, siehe Abschnitt 6 (B5). Außerhalb von `setup.sh` steht `list-prompts` nur in `docs/combined-release-and-checklist.md` 544/546 und `docs/design-plannings/capability-inventory.md` 370. Ausgeführt habe ich den Modus nur für `confirm` (P1 bis P3), nicht für den Install. |

## 3 S2: Suchmuster, Befehl, Zahlen

Teil P1 habe ich vor der Suche aus den Synonymen in E-0096 Abschnitt 1 abgeleitet (Namen, Formen, native Fähigkeiten). P2 und P3 kamen nach Durchsicht der ersten Treffer dazu, P4 nach dem ersten Advisor-Lauf. Tatsächliche Folge der Trefferzahlen (alle gleiche Zählweise `grep -nEi`, Zeilen mit Zuordnung): P1 474, +P2 553, +P3 568, +P4 647. Es besteht aus vier Teilen (ERE, `grep -nEi`, jedes Teil in einfachen Anführungszeichen, AG-VAL-003):

Teil P1 (Namen, Terminal, `read`, Antwortwörter, Introspektion):
```
\bask(_checked|_list)?\b|_list_answer_ok|\bconfirm[a-z_]*\b|yn_default|is_yes_no|terminal_available|wizard_introspect|WIZARD_INTROSPECT|list-prompts|require_value|lower_case|\bprompt[a-z_]*\b|\bchoose[a-z_]*\b|/dev/tty|/dev/stdin|\btty\b|\bstdin\b|-t [0-9]\b|\bread +-[a-zA-Z]+ |\bread +[A-Za-z_]+( [A-Za-z_]+)* *(<<<|<&|<|\|\||$)|\bmapfile\b|\breadarray\b|\bREPLY\b|--yes|\bassume_yes|non-?interactive|interactive|\b[Yy]es\b|\[[Yy]/[Nn]\]|\b[yn]\|(yes|no)\b|[Yy]/[Nn]\b|1\|true|true\|1|0\|false|parse_bool|\bon\|off\b|\bselect\b|\bmenu\b|whiptail|\bdialog\b|\bagain\b|\bretr(y|ies)\b
```
Teil P2 (Prüfung auf Ja/Nein als Vergleich mit 1 oder true):
```
\[\[[^]]*[^!=]!?= *"?(1|true)"? *(\]\]|\|\||&&)
```
Teil P3 (Unterdrückung von Rückfragen und Terminal bei Fremdwerkzeugen):
```
(^|[[:space:]])-y([[:space:]]|$)|--noconfirm|--assume-yes|DEBIAN_FRONTEND|exec -[a-zA-Z]*T|exec -[a-zA-Z]*t |-it |</dev/null|\bstty\b|sudo -n|\bssh\b
```
Teil P4 (weitere Ja/Nein-Prüfungen: Vergleiche mit 0, false, yes, no, on, off, y, n, `-eq`/`-ne` 0 oder 1, `(( ))`, `case`-Zweige auf Bool-Wörter):
```
\[\[[^]]*[^!=<>]!?=~? *"?(0|false|yes|no|on|off|y|n)"? *(\]\]|\|\||&&)|\[\[[^]]*(==|=|!=) *"?(y|yes|n|no|true|false|on|off)"? *( |\]\])|-(eq|ne) +"?[01]"?( |;|\]|$)|\(\( *[A-Za-z_!]+[A-Za-z_0-9]* *((==|!=) *[01])? *\)\)|^[[:space:]]*(1|true|0|false|yes|no|on|off|y|n)(\|[A-Za-z0-9*]+)*\)
```

Befehl (im Worktree, `setup.sh` unverändert und mit `git show HEAD:setup.sh` byte-gleich; die Zeilenzahl 11438 entspricht der größten `line_to` in `inventory.tsv`):
```
grep -nEi -e "$P1" -e "$P2" -e "$P3" -e "$P4" setup.sh | bash /opt/lancache_ng/tmp/c022-eingabe/zuordnen.sh /opt/lancache_ng/tmp/c022-eingabe/scratch-stand-96a3cff/inventory.tsv > c022-sonnet/s2-stellen.txt
```

Zahlen: 647 Treffer. Davon liegen 116 in Elementen, deren Capability C022 enthält (Innen), 531 außerhalb von C022. Jede Zeile von `s2-stellen.txt` hat genau eine Inventarzuordnung (Element, Capability, Gruppe an der Zeile).

Gegenprobe (Wortlaut): Ich habe die vier Muster aus den Codeblöcken dieses Berichts wieder herausgelesen (`awk` auf die Zeile nach der Überschrift `Teil Pn`) und den dokumentierten Befehl mit diesen Mustern erneut ausgeführt. Ausgabe und `s2-stellen.txt` sind laut `cmp` byte-gleich (Ausgabe `GEGENPROBE_CMP_GLEICH`).

Grenzen der Suche (ehrlich benannt):
- `zuordnen.sh` kürzt den Text auf 120 Zeichen. Der volle Text ist über Zeilennummer und `sed -n` aus `setup.sh` abrufbar.
- Die Muster erfassen Wörter. Eine Interaktion ohne eines dieser Wörter wäre nicht gefunden worden. Die Gegenprobe für `read` ist unabhängig von den Wörtern (Abschnitt 5).
- P2 und P4 erfassen Vergleiche mit 1, true, 0, false, yes, no, on, off, y, n sowie `-eq`/`-ne` 0 oder 1, `(( ))` und `case`-Zweige auf Bool-Wörter. Nicht erfasst sind Auswertungen, die nur über `grep`, `sed`-Muster oder `${x:-}`-Defaults laufen (zum Beispiel `[[ ${x:-0} -gt 0 ]]`): nicht geprüft.

## 4 S2: Bewertung der Zeilen außerhalb von C022 (531 Zeilen, je eine Zeile)

Kategorien: RC Vergleich von Rückgabecode oder Zähler (-eq/-ne, (( )), case auf einen Rückgabecode), kein Ja/Nein; B-MERK interner Merker; B-ARG CLI-Schalter --rotate; B-ALT Leser eines Altwerts der 1.x-Migration; P Parser-`read`/`mapfile`; K Kommentar mit Wortfund; K-IN Kommentar zum Introspektionsmodus; M Meldungs- oder Retry-Wort; F-ASK, F-CONF, F-YN Aufruf der Owner in anderer Capability; H Hilfetext; TT Terminalpolitik; IN Introspektions-Wächter; Y Fremdwerkzeug bestätigt selbst; YES `--yes`-Parser; B-LES Leser eines gespeicherten Schalters; B-EIG Vergleich einer vom Assistenten selbst gesetzten Variable; B-INT interner Zustandsflag; S stdin eines Here-Strings; O sonstiges; V-S2-3 Verdacht V-S2-3 (Abschnitt 6).

Verteilung der 531 Zeilen: P 98, K 73, B-INT 61, F-ASK 58, RC 50, M 31, H 26, F-CONF 19, O 18, B-EIG 15, YES 14, Y 12, IN 11, B-LES 9, TT 8, F-YN 6, K-IN 6, B-MERK 6, B-ARG 4, V-S2-3 2, B-ALT 2, S 2 (Summe 531).

Ergebnis in einem Satz je Kategorie: Keine der 531 Zeilen liest vom Terminal oder vom stdin des Skripts. `while true` steht in `setup.sh` als Code an 6 Stellen (`grep -n 'while true\|until ' setup.sh`): 276, 735, 979, 1196 (Fragen, ask-Familie, C022 und C017), 1753 (`poll_until`, Warteschleife), 10917-10966 (Install, C015/C021: zwei `confirm` bis Schutz oder offener Zugang gewählt ist; der Kommentar beginnt bei 10914); die übrigen Treffer sind `poll_until`-Aufrufe, die nur wegen `until ` passen (1779, 7121, 9505), sowie Kommentare, Meldungs- oder Hilfetext (zum Beispiel 6757). Gesucht habe ich nur nach `while true` und `until `; Frageschleifen anderer Form habe ich nicht gesucht. Außerhalb von C022 stehen als Frageschleifen 979 (`choose_bind_ip`, gelesen 975-1012) und 10917-10966; die zweite prüft keine Eingabe, sondern wiederholt die Auswahl. Die Abweichungen stehen in Abschnitt 6 (B2 Bool-Leser, B3 ungeprüfte Freitext-Antworten, B4 zwei `--yes`-Parser, B5 neun Introspektions-Wächter).

| Zeile | Element | Capability | Kat | Bewertung |
|---|---|---|---|---|
| 59 | I-0007 LANCACHE_ARCHIVE_REF | C004;C032 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 63 | I-0008 (Docker-Paketnamen) | C003 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 72 | I-0008 (Docker-Paketnamen) | C003 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 82 | I-0008 (Docker-Paketnamen) | C003 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 90 | I-0009 (Farben) | C023 | O | Farbwahl prüft nur stdout (-t 1), keine Eingabeprüfung; kein Interaktionsbezug (E-0003:22) |
| 146 | I-0019 list_items_into | C036 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 154 | I-0020 lines_joined | C036 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 155 | I-0020 lines_joined | C036 | B-MERK | Interner Merker (0/1), in der Funktion durch Prüfschritte gesetzt; Zuweisung nicht einzeln nachgesehen; kein Ja/Nein einer Antwort |
| 171 | I-0021 list_has | C036 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 353 | I-0031 require_root | C002;C035 | O | Prüfung id -u = 0 (require_root): Rechte, kein Ja/Nein einer Antwort |
| 387 | I-0035 is_positive_integer | C036 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 424 | I-0039 is_valid_dns_name | C018 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 499 | I-0045 ip_value_form | C017 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 505 | I-0045 ip_value_form | C017 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 506 | I-0045 ip_value_form | C017 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 513 | I-0045 ip_value_form | C017 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 536 | I-0046 ipv4_in_cidr | C017 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 538 | I-0046 ipv4_in_cidr | C017 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 565 | I-0048 dns_upstream_server_problem | C018 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 573 | I-0048 dns_upstream_server_problem | C018 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 575 | I-0048 dns_upstream_server_problem | C018 | B-INT | Vergleich eines Zustandsflags oder Zählers mit 0; Zeile gelesen, Zuweisung der Variable nicht einzeln nachgesehen; kein Benutzereingabewort erkennbar |
| 623 | I-0049 dns_upstream_zone_problem | C018 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 625 | I-0049 dns_upstream_zone_problem | C018 | B-INT | Vergleich eines Zustandsflags oder Zählers mit 0; Zeile gelesen, Zuweisung der Variable nicht einzeln nachgesehen; kein Benutzereingabewort erkennbar |
| 643 | I-0051 dns_short_answer | C018 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 650 | I-0051 dns_short_answer | C018 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 662 | I-0052 dns_upstream_answers | C018 | K-IN | Kommentar zum Introspektionsmodus (list-prompts); beschreibt Schutz, keine eigene Interaktion |
| 665 | I-0052 dns_upstream_answers | C018 | IN | Introspektions-Wächter WIZARD_INTROSPECT_MODE: überspringt Mutation/Netz im list-prompts-Lauf; nur statisch gelesen, nicht ausgeführt |
| 680 | I-0052 dns_upstream_answers | C018 | B-INT | Vergleich eines Zustandsflags oder Zählers mit 0; Zeile gelesen, Zuweisung der Variable nicht einzeln nachgesehen; kein Benutzereingabewort erkennbar |
| 684 | I-0053 is_dns_forward_scope | C018 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 703 | I-0054 lan_domain_problem | C018 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 711 | I-0055 is_lan_domain | C018 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 815 | I-0060 host_ipv4_addresses | C017 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 816 | I-0060 host_ipv4_addresses | C017 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 859 | I-0063 ensure_host_ipv4 | C017;C020 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 865 | I-0063 ensure_host_ipv4 | C017;C020 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 866 | I-0063 ensure_host_ipv4 | C017;C020 | F-CONF | Aufruf Owner confirm/confirm_flag (I-0074/I-0077): Default Y; Nein läuft in den else- oder Fortsetzungszweig; Antwort über is_yes_no, ohne Terminal Abbruch durch ask |
| 867 | I-0063 ensure_host_ipv4 | C017;C020 | IN | Introspektions-Wächter WIZARD_INTROSPECT_MODE: überspringt Mutation/Netz im list-prompts-Lauf; nur statisch gelesen, nicht ausgeführt |
| 869 | I-0063 ensure_host_ipv4 | C017;C020 | K-IN | Kommentar zum Introspektionsmodus (list-prompts); beschreibt Schutz, keine eigene Interaktion |
| 945 | I-0066 free_bind_ip_suggestion | C017 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 957 | I-0066 free_bind_ip_suggestion | C017 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 972 | I-0067 choose_bind_ip | C017 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 973 | I-0067 choose_bind_ip | C017 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 975 | I-0067 choose_bind_ip | C017 | F-ASK | Aufruf oder Definition einer Fragefunktion oder eines Hilfsparsers der ask-Familie (choose_*, prompt_dns_*, require_value, lower_case, ask) |
| 1004 | I-0067 choose_bind_ip | C017 | TT | Politik 2 ohne Terminal: choose_bind_ip gibt rc 1 (E-0090:219), Fragepfad entfällt |
| 1010 | I-0067 choose_bind_ip | C017 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is_valid_ipv4 |
| 1126 | I-0076 lower_case | C036 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 1128 | I-0076 lower_case | C036 | F-ASK | Aufruf oder Definition einer Fragefunktion oder eines Hilfsparsers der ask-Familie (choose_*, prompt_dns_*, require_value, lower_case, ask) |
| 1255 | I-0083 run_kea_dhcp_activation_preflight | C019;C013 | O | exec -T: kein TTY für den Container-Befehl; keine Benutzereingabe |
| 1257 | I-0083 run_kea_dhcp_activation_preflight | C019;C013 | M | Meldungs- oder Retry-Wort ohne Eingabe |
| 1259 | I-0083 run_kea_dhcp_activation_preflight | C019;C013 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 1262 | I-0083 run_kea_dhcp_activation_preflight | C019;C013 | F-CONF | Aufruf Owner confirm/confirm_flag (I-0074/I-0077): Default ?; Nein-Folge in der Folgezeile oder im else-Zweig; Antwort über is_yes_no, ohne Terminal Abbruch durch ask |
| 1263 | I-0083 run_kea_dhcp_activation_preflight | C019;C013 | F-CONF | Aufruf Owner confirm/confirm_flag (I-0074/I-0077): Default N; Nein-Folge in der Folgezeile (|| die); Antwort über is_yes_no, ohne Terminal Abbruch durch ask |
| 1271 | I-0083 run_kea_dhcp_activation_preflight | C019;C013 | B-INT | Vergleich eines Zustandsflags oder Zählers mit 0; Zeile gelesen, Zuweisung der Variable nicht einzeln nachgesehen; kein Benutzereingabewort erkennbar |
| 1275 | I-0083 run_kea_dhcp_activation_preflight | C019;C013 | F-CONF | Aufruf Owner confirm/confirm_flag (I-0074/I-0077): Default N; Nein-Folge in der Folgezeile (|| die); Antwort über is_yes_no, ohne Terminal Abbruch durch ask |
| 1304 | I-0086 apt_install | C003 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 1308 | I-0086 apt_install | C003 | Y | Fremdwerkzeug bestätigt selbst (-y/--noconfirm/--yes); keine Rückfrage an den Operator; Paket-/Systemänderung gehört zu C003, hier nur als Beobachtung (B6) |
| 1331 | I-0088 install_packages | C003 | Y | Fremdwerkzeug bestätigt selbst (-y/--noconfirm/--yes); keine Rückfrage an den Operator; Paket-/Systemänderung gehört zu C003, hier nur als Beobachtung (B6) |
| 1332 | I-0088 install_packages | C003 | Y | Fremdwerkzeug bestätigt selbst (-y/--noconfirm/--yes); keine Rückfrage an den Operator; Paket-/Systemänderung gehört zu C003, hier nur als Beobachtung (B6) |
| 1333 | I-0088 install_packages | C003 | Y | Fremdwerkzeug bestätigt selbst (-y/--noconfirm/--yes); keine Rückfrage an den Operator; Paket-/Systemänderung gehört zu C003, hier nur als Beobachtung (B6) |
| 1347 | I-0089 apk_install | C003 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 1490 | I-0099 install_docker_apt_repo | C003 | Y | Fremdwerkzeug bestätigt selbst (-y/--noconfirm/--yes); keine Rückfrage an den Operator; Paket-/Systemänderung gehört zu C003, hier nur als Beobachtung (B6) |
| 1498 | I-0099 install_docker_apt_repo | C003 | Y | Fremdwerkzeug bestätigt selbst (-y/--noconfirm/--yes); keine Rückfrage an den Operator; Paket-/Systemänderung gehört zu C003, hier nur als Beobachtung (B6) |
| 1505 | I-0099 install_docker_apt_repo | C003 | Y | Fremdwerkzeug bestätigt selbst (-y/--noconfirm/--yes); keine Rückfrage an den Operator; Paket-/Systemänderung gehört zu C003, hier nur als Beobachtung (B6) |
| 1532 | I-0101 install_docker_apt | C003 | Y | Fremdwerkzeug bestätigt selbst (-y/--noconfirm/--yes); keine Rückfrage an den Operator; Paket-/Systemänderung gehört zu C003, hier nur als Beobachtung (B6) |
| 1638 | I-0106 guard_rpm_docker_conflicts | C003 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 1683 | I-0108 install_docker_rpm | C003 | B-MERK | Interner Merker (0/1), in der Funktion durch Prüfschritte gesetzt; Zuweisung nicht einzeln nachgesehen; kein Ja/Nein einer Antwort |
| 1693 | I-0108 install_docker_rpm | C003 | Y | Fremdwerkzeug bestätigt selbst (-y/--noconfirm/--yes); keine Rückfrage an den Operator; Paket-/Systemänderung gehört zu C003, hier nur als Beobachtung (B6) |
| 1700 | I-0108 install_docker_rpm | C003 | Y | Fremdwerkzeug bestätigt selbst (-y/--noconfirm/--yes); keine Rückfrage an den Operator; Paket-/Systemänderung gehört zu C003, hier nur als Beobachtung (B6) |
| 1702 | I-0108 install_docker_rpm | C003 | Y | Fremdwerkzeug bestätigt selbst (-y/--noconfirm/--yes); keine Rückfrage an den Operator; Paket-/Systemänderung gehört zu C003, hier nur als Beobachtung (B6) |
| 1704 | I-0108 install_docker_rpm | C003 | Y | Fremdwerkzeug bestätigt selbst (-y/--noconfirm/--yes); keine Rückfrage an den Operator; Paket-/Systemänderung gehört zu C003, hier nur als Beobachtung (B6) |
| 1808 | I-0113 ensure_docker_userland_proxy | C003 | TT | Politik 3 ohne Terminal: Docker bleibt unverändert, Warnung, Rückgabe 0 (1808-1811) |
| 1809 | I-0113 ensure_docker_userland_proxy | C003 | M | Meldungs- oder Retry-Wort ohne Eingabe |
| 1812 | I-0113 ensure_docker_userland_proxy | C003 | F-CONF | Aufruf Owner confirm/confirm_flag (I-0074/I-0077): Default Y; Nein beendet oder überspringt (|| in derselben Zeile); Antwort über is_yes_no, ohne Terminal Abbruch durch ask |
| 1832 | I-0113 ensure_docker_userland_proxy | C003 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 1908 | I-0116 install_secret_generator_tools | C003 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 1955 | I-0120 env_raw_assignments | C008 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 1967 | I-0120 env_raw_assignments | C008 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 1981 | I-0120 env_raw_assignments | C008 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 2050 | I-0125 secret_generator_output | C021 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 2158 | I-0132 with_env_lock | C034 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 2159 | I-0132 with_env_lock | C034 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 2161 | I-0132 with_env_lock | C034 | O | </dev/null sperrt stdin des Hilfsaufrufs (Kommentar 2158-2159); kein Terminal-Bezug |
| 2162 | I-0132 with_env_lock | C034 | O | </dev/null sperrt stdin des Hilfsaufrufs (Kommentar 2158-2159); kein Terminal-Bezug |
| 2206 | I-0136 rewrite_env_key_locked | C009 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 2372 | I-0145 (Legacy-Pfade) | C027;C006 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 2416 | I-0148 legacy_dir_or_default | C027;C006 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 2619 | I-0159 stack_compose | C011 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 2670 | I-0161 stack_services_into | C011 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 2683 | I-0162 path_manifest | C027 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 2707 | I-0163 manifest_mismatch_die | C027 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 2708 | I-0163 manifest_mismatch_die | C027 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 2728 | I-0164 volume_copy_recorded | C027 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 2745 | I-0166 copy_volume_to_dir | C027 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 2749 | I-0166 copy_volume_to_dir | C027 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 2781 | I-0166 copy_volume_to_dir | C027 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 2793 | I-0167 prod_state_subdir | C006;C007 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 2805 | I-0168 prod_state_keys | C006;C007 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 2810 | I-0168 prod_state_keys | C006;C007 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 2816 | I-0169 quickstart_volume_dirs | C027;C006 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 2821 | I-0169 quickstart_volume_dirs | C027;C006 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 2859 | I-0171 prod_state_role_sub | C006;C016 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 2921 | I-0173 migrate_legacy_ca | C027;C020 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 2934 | I-0174 resolve_stack_dir | C005 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 2960 | I-0175 restore_quickstart_mounts | C027 | P | Here-String an jq (Parser), keine Eingabe |
| 2962 | I-0175 restore_quickstart_mounts | C027 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 2999 | I-0175 restore_quickstart_mounts | C027 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 3007 | I-0175 restore_quickstart_mounts | C027 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 3014 | I-0175 restore_quickstart_mounts | C027 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 3020 | I-0175 restore_quickstart_mounts | C027 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 3053 | I-0176 migrate_quickstart_install | C027 | B-LES | Leser eines gespeicherten Schalters nur als Wort 1 (Rust parse_bool: true/false/1/yes/on/0/no/off): in der Vormerkung K-012/V-65 genannt (B2) |
| 3062 | I-0176 migrate_quickstart_install | C027 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 3063 | I-0176 migrate_quickstart_install | C027 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 3074 | I-0176 migrate_quickstart_install | C027 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 3097 | I-0176 migrate_quickstart_install | C027 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 3130 | I-0176 migrate_quickstart_install | C027 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 3153 | I-0176 migrate_quickstart_install | C027 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 3186 | I-0176 migrate_quickstart_install | C027 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 3187 | I-0176 migrate_quickstart_install | C027 | M | Meldungs- oder Retry-Wort ohne Eingabe |
| 3194 | I-0176 migrate_quickstart_install | C027 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 3201 | I-0176 migrate_quickstart_install | C027 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 3208 | I-0176 migrate_quickstart_install | C027 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 3255 | I-0178 rollback_quickstart_migration | C027 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 3263 | I-0178 rollback_quickstart_migration | C027 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 3269 | I-0178 rollback_quickstart_migration | C027 | RC | case-Zweig über einen Rückgabecode (Selektor `$rc`, `$apply_rc`, `$upstream_rc` oder `$?`, je an der Zeile davor gelesen), kein Ja/Nein |
| 3273 | I-0178 rollback_quickstart_migration | C027 | M | Meldungs- oder Retry-Wort ohne Eingabe |
| 3321 | I-0182 stack_unit_install_dir | C014;C005 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 3378 | I-0183 write_lancache_openrc_services | C014 | M | Meldungs- oder Retry-Wort ohne Eingabe |
| 3414 | I-0184 write_lancache_systemd_units | C014 | O | Wort yes ist systemd-Syntax (RemainAfterExit=yes); keine Eingabe |
| 3483 | I-0185 git_tracked_changes | C004 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 3519 | I-0188 channel_ref_commit | C004;C032 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 3583 | I-0192 deploy_prod_repo_input_paths | C005;C011 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 3600 | I-0193 psl_file_is_valid | C020 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 3645 | I-0196 psl_backup | C020 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 3660 | I-0197 psl_restore_backup | C020 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 3684 | I-0198 ensure_public_suffix_list | C020 | M | Meldungs- oder Retry-Wort ohne Eingabe |
| 3709 | I-0198 ensure_public_suffix_list | C020 | M | Text einer die-/printf-Meldung mit Wort choose/Check; keine Eingabe |
| 3721 | I-0200 set_ui_password_hash | C021 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 3730 | I-0200 set_ui_password_hash | C021 | M | Text einer die-/printf-Meldung mit Wort choose/Check; keine Eingabe |
| 3733 | I-0200 set_ui_password_hash | C021 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 3824 | I-0207 runtime_defaults_expand | C007 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 3876 | I-0209 sot_compose_env | C007;C011 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 3922 | I-0211 adopt_moved_config_prod_keys | C027 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 3964 | I-0212 config_prod_edited_files | C027;C004 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 3980 | I-0213 adopt_config_prod_edits | C027 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 3997 | I-0213 adopt_config_prod_edits | C027 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 4001 | I-0213 adopt_config_prod_edits | C027 | S | stdin als Datenstrom eines Here-Strings oder einer Pipe, nicht das Terminal |
| 4003 | I-0213 adopt_config_prod_edits | C027 | S | stdin als Datenstrom eines Here-Strings oder einer Pipe, nicht das Terminal |
| 4014 | I-0214 write_file_atomically | C036 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 4031 | I-0214 write_file_atomically | C036 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 4100 | I-0218 secondary_https_bind | C016;C017;C020 | F-ASK | Aufruf oder Definition einer Fragefunktion oder eines Hilfsparsers der ask-Familie (choose_*, prompt_dns_*, require_value, lower_case, ask) |
| 4149 | I-0223 host_arch_and_platform | C002 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 4203 | I-0225 assert_resolved_image_tag_platform_supported | C032;C002 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 4206 | I-0225 assert_resolved_image_tag_platform_supported | C032;C002 | B-MERK | Interner Merker (0/1), in der Funktion durch Prüfschritte gesetzt; Zuweisung nicht einzeln nachgesehen; kein Ja/Nein einer Antwort |
| 4207 | I-0225 assert_resolved_image_tag_platform_supported | C032;C002 | M | Text einer die-/printf-Meldung mit Wort choose/Check; keine Eingabe |
| 4243 | I-0228 host_unit_exists | C014 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 4267 | I-0229 host_unit_active | C014 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 4269 | I-0229 host_unit_active | C014 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 4319 | I-0231 host_unit_action | C014 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 4370 | I-0235 pause_lancache_convergence_for_update | C030 | B-INT | Vergleich eines Zustandsflags oder Zählers mit 0; Zeile gelesen, Zuweisung der Variable nicht einzeln nachgesehen; kein Benutzereingabewort erkennbar |
| 4374 | I-0235 pause_lancache_convergence_for_update | C030 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 4380 | I-0235 pause_lancache_convergence_for_update | C030 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 4389 | I-0235 pause_lancache_convergence_for_update | C030 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 4412 | I-0237 resume_lancache_convergence_after_update | C030 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 4413 | I-0237 resume_lancache_convergence_after_update | C030 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 4422 | I-0237 resume_lancache_convergence_after_update | C030 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 4426 | I-0237 resume_lancache_convergence_after_update | C030 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 4438 | I-0238 resume_lancache_convergence_after_failed_update | C030;C029 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 4439 | I-0238 resume_lancache_convergence_after_failed_update | C030;C029 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 4451 | I-0239 pause_convergence_for_command | C030 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 4463 | I-0240 resume_convergence_for_command | C030 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 4524 | I-0246 convergence_resume_command | C030;C014 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 4527 | I-0246 convergence_resume_command | C030;C014 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 4596 | I-0250 lancache_release_rows | C007;C032 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 4597 | I-0250 lancache_release_rows | C007;C032 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 4636 | I-0253 derive_release_archive_image_tag | C032 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 4645 | I-0253 derive_release_archive_image_tag | C032 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 4669 | I-0253 derive_release_archive_image_tag | C032 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 4684 | I-0253 derive_release_archive_image_tag | C032 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 4957 | I-0275 lancache_channel_ref_pass | C032 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 4970 | I-0275 lancache_channel_ref_pass | C032 | M | Text einer die-/printf-Meldung mit Wort choose/Check; keine Eingabe |
| 4972 | I-0275 lancache_channel_ref_pass | C032 | M | Meldungs- oder Retry-Wort ohne Eingabe |
| 4996 | I-0276 lancache_channel_image_refs | C032 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 5044 | I-0276 lancache_channel_image_refs | C032 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 5051 | I-0276 lancache_channel_image_refs | C032 | M | Meldungs- oder Retry-Wort ohne Eingabe |
| 5095 | I-0280 pin_channel_stack | C032;C004 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 5112 | I-0281 channel_stack_commit | C032;C004 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 5132 | I-0281 channel_stack_commit | C032;C004 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 5144 | I-0281 channel_stack_commit | C032;C004 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 5147 | I-0281 channel_stack_commit | C032;C004 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 5164 | I-0281 channel_stack_commit | C032;C004 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 5182 | I-0282 lancache_image_refs_for_tag | C032 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 5199 | I-0282 lancache_image_refs_for_tag | C032 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 5232 | I-0285 lancache_image_refs_in_env | C032;C008 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 5246 | I-0286 write_lancache_image_refs | C032;C009 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 5252 | I-0286 write_lancache_image_refs | C032;C009 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 5255 | I-0286 write_lancache_image_refs | C032;C009 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 5344 | I-0290 migrate_env_restore | C027;C029 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 5397 | I-0291 migrate_env_for_update | C027;C024 | B-LES | Leser eines gespeicherten Schalters nur als Wort 1 (Rust parse_bool: true/false/1/yes/on/0/no/off): in der Vormerkung K-012/V-65 genannt (B2) |
| 5422 | I-0291 migrate_env_for_update | C027;C024 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 5431 | I-0291 migrate_env_for_update | C027;C024 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 5447 | I-0291 migrate_env_for_update | C027;C024 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 5465 | I-0291 migrate_env_for_update | C027;C024 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 5534 | I-0291 migrate_env_for_update | C027;C024 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 5583 | I-0291 migrate_env_for_update | C027;C024 | B-ALT | Leser von DHCP_MODE aus der .env (get_env_var 5578), Altform 1 der 1.x-Fassung wird zu kea migriert; Wert ist ein Modus, kein Bool-Text; bewusste Altform, nicht geprüft was 1.x schrieb |
| 5588 | I-0291 migrate_env_for_update | C027;C024 | B-ALT | Leser des Altschlüssels DHCP_ENABLED (get_env_var 5577) nur als Wort 1; Migrationszweig der 1.x-Fassung; nicht geprüft, welche Wörter 1.x schrieb |
| 5696 | I-0291 migrate_env_for_update | C027;C024 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 5812 | I-0295 backup_manifest | C025 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 5820 | I-0295 backup_manifest | C025 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 5889 | I-0300 compose_stack_start | C013 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 5891 | I-0300 compose_stack_start | C013 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 5949 | I-0304 compose_volume_names | C011;C025 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 5986 | I-0306 backup_compose_volumes | C025 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 6009 | I-0307 restore_compose_volumes | C026 | M | Text einer die-/printf-Meldung mit Wort choose/Check; keine Eingabe |
| 6013 | I-0307 restore_compose_volumes | C026 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 6021 | I-0307 restore_compose_volumes | C026 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 6042 | I-0309 container_compose_dirs | C012 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 6043 | I-0309 container_compose_dirs | C012 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 6063 | I-0310 remove_containers_of_dir | C013;C012 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 6074 | I-0311 guard_project_is_own | C035;C012 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 6077 | I-0311 guard_project_is_own | C035;C012 | M | Text einer die-/printf-Meldung mit Wort choose/Check; keine Eingabe |
| 6130 | I-0314 archive_compressor | C025;C007 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 6151 | I-0315 write_compressed_tar | C025 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 6178 | I-0317 cmd_backup | C025;C031 | F-ASK | Aufruf oder Definition einer Fragefunktion oder eines Hilfsparsers der ask-Familie (choose_*, prompt_dns_*, require_value, lower_case, ask) |
| 6207 | I-0318 backup_cleanup | C025;C029 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 6212 | I-0318 backup_cleanup | C025;C029 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 6214 | I-0318 backup_cleanup | C025;C029 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 6237 | I-0317 cmd_backup | C025;C031 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 6248 | I-0317 cmd_backup | C025;C031 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 6261 | I-0317 cmd_backup | C025;C031 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 6323 | I-0321 restore_cleanup | C026;C029 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 6324 | I-0321 restore_cleanup | C026;C029 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 6328 | I-0321 restore_cleanup | C026;C029 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 6349 | I-0321 restore_cleanup | C026;C029 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 6432 | I-0320 cmd_restore | C026;C031 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 6501 | I-0322 print_usage | C031;C023 | H | Hilfetext (C031/C023, EG-017) zu Fragen, --yes oder Introspektion; beschreibt Verhalten, keine eigene Interaktion; Gegenprobe gegen Code nur stichwortartig in Abschnitt 2 (E-0025:25) |
| 6502 | I-0322 print_usage | C031;C023 | H | Hilfetext (C031/C023, EG-017) zu Fragen, --yes oder Introspektion; beschreibt Verhalten, keine eigene Interaktion; Gegenprobe gegen Code nur stichwortartig in Abschnitt 2 (E-0025:25) |
| 6503 | I-0322 print_usage | C031;C023 | H | Hilfetext (C031/C023, EG-017) zu Fragen, --yes oder Introspektion; beschreibt Verhalten, keine eigene Interaktion; Gegenprobe gegen Code nur stichwortartig in Abschnitt 2 (E-0025:25) |
| 6505 | I-0322 print_usage | C031;C023 | H | Hilfetext (C031/C023, EG-017) zu Fragen, --yes oder Introspektion; beschreibt Verhalten, keine eigene Interaktion; Gegenprobe gegen Code nur stichwortartig in Abschnitt 2 (E-0025:25) |
| 6533 | I-0322 print_usage | C031;C023 | H | Hilfetext (C031/C023, EG-017) zu Fragen, --yes oder Introspektion; beschreibt Verhalten, keine eigene Interaktion; Gegenprobe gegen Code nur stichwortartig in Abschnitt 2 (E-0025:25) |
| 6561 | I-0323 print_command_help | C031;C023 | H | Hilfetext (C031/C023, EG-017) zu Fragen, --yes oder Introspektion; beschreibt Verhalten, keine eigene Interaktion; Gegenprobe gegen Code nur stichwortartig in Abschnitt 2 (E-0025:25) |
| 6592 | I-0323 print_command_help | C031;C023 | H | Hilfetext (C031/C023, EG-017) zu Fragen, --yes oder Introspektion; beschreibt Verhalten, keine eigene Interaktion; Gegenprobe gegen Code nur stichwortartig in Abschnitt 2 (E-0025:25) |
| 6594 | I-0323 print_command_help | C031;C023 | H | Hilfetext (C031/C023, EG-017) zu Fragen, --yes oder Introspektion; beschreibt Verhalten, keine eigene Interaktion; Gegenprobe gegen Code nur stichwortartig in Abschnitt 2 (E-0025:25) |
| 6598 | I-0323 print_command_help | C031;C023 | H | Hilfetext (C031/C023, EG-017) zu Fragen, --yes oder Introspektion; beschreibt Verhalten, keine eigene Interaktion; Gegenprobe gegen Code nur stichwortartig in Abschnitt 2 (E-0025:25) |
| 6599 | I-0323 print_command_help | C031;C023 | H | Hilfetext (C031/C023, EG-017) zu Fragen, --yes oder Introspektion; beschreibt Verhalten, keine eigene Interaktion; Gegenprobe gegen Code nur stichwortartig in Abschnitt 2 (E-0025:25) |
| 6602 | I-0323 print_command_help | C031;C023 | H | Hilfetext (C031/C023, EG-017) zu Fragen, --yes oder Introspektion; beschreibt Verhalten, keine eigene Interaktion; Gegenprobe gegen Code nur stichwortartig in Abschnitt 2 (E-0025:25) |
| 6603 | I-0323 print_command_help | C031;C023 | H | Hilfetext (C031/C023, EG-017) zu Fragen, --yes oder Introspektion; beschreibt Verhalten, keine eigene Interaktion; Gegenprobe gegen Code nur stichwortartig in Abschnitt 2 (E-0025:25) |
| 6604 | I-0323 print_command_help | C031;C023 | H | Hilfetext (C031/C023, EG-017) zu Fragen, --yes oder Introspektion; beschreibt Verhalten, keine eigene Interaktion; Gegenprobe gegen Code nur stichwortartig in Abschnitt 2 (E-0025:25) |
| 6607 | I-0323 print_command_help | C031;C023 | H | Hilfetext (C031/C023, EG-017) zu Fragen, --yes oder Introspektion; beschreibt Verhalten, keine eigene Interaktion; Gegenprobe gegen Code nur stichwortartig in Abschnitt 2 (E-0025:25) |
| 6608 | I-0323 print_command_help | C031;C023 | H | Hilfetext (C031/C023, EG-017) zu Fragen, --yes oder Introspektion; beschreibt Verhalten, keine eigene Interaktion; Gegenprobe gegen Code nur stichwortartig in Abschnitt 2 (E-0025:25) |
| 6641 | I-0323 print_command_help | C031;C023 | H | Hilfetext (C031/C023, EG-017) zu Fragen, --yes oder Introspektion; beschreibt Verhalten, keine eigene Interaktion; Gegenprobe gegen Code nur stichwortartig in Abschnitt 2 (E-0025:25) |
| 6644 | I-0323 print_command_help | C031;C023 | H | Hilfetext (C031/C023, EG-017) zu Fragen, --yes oder Introspektion; beschreibt Verhalten, keine eigene Interaktion; Gegenprobe gegen Code nur stichwortartig in Abschnitt 2 (E-0025:25) |
| 6656 | I-0323 print_command_help | C031;C023 | H | Hilfetext (C031/C023, EG-017) zu Fragen, --yes oder Introspektion; beschreibt Verhalten, keine eigene Interaktion; Gegenprobe gegen Code nur stichwortartig in Abschnitt 2 (E-0025:25) |
| 6673 | I-0323 print_command_help | C031;C023 | H | Hilfetext (C031/C023, EG-017) zu Fragen, --yes oder Introspektion; beschreibt Verhalten, keine eigene Interaktion; Gegenprobe gegen Code nur stichwortartig in Abschnitt 2 (E-0025:25) |
| 6714 | I-0323 print_command_help | C031;C023 | H | Hilfetext (C031/C023, EG-017) zu Fragen, --yes oder Introspektion; beschreibt Verhalten, keine eigene Interaktion; Gegenprobe gegen Code nur stichwortartig in Abschnitt 2 (E-0025:25) |
| 6724 | I-0323 print_command_help | C031;C023 | H | Hilfetext (C031/C023, EG-017) zu Fragen, --yes oder Introspektion; beschreibt Verhalten, keine eigene Interaktion; Gegenprobe gegen Code nur stichwortartig in Abschnitt 2 (E-0025:25) |
| 6756 | I-0323 print_command_help | C031;C023 | H | Hilfetext (C031/C023, EG-017) zu Fragen, --yes oder Introspektion; beschreibt Verhalten, keine eigene Interaktion; Gegenprobe gegen Code nur stichwortartig in Abschnitt 2 (E-0025:25) |
| 6772 | I-0323 print_command_help | C031;C023 | H | Hilfetext (C031/C023, EG-017) zu Fragen, --yes oder Introspektion; beschreibt Verhalten, keine eigene Interaktion; Gegenprobe gegen Code nur stichwortartig in Abschnitt 2 (E-0025:25) |
| 6773 | I-0323 print_command_help | C031;C023 | H | Hilfetext (C031/C023, EG-017) zu Fragen, --yes oder Introspektion; beschreibt Verhalten, keine eigene Interaktion; Gegenprobe gegen Code nur stichwortartig in Abschnitt 2 (E-0025:25) |
| 6780 | I-0323 print_command_help | C031;C023 | H | Hilfetext (C031/C023, EG-017) zu Fragen, --yes oder Introspektion; beschreibt Verhalten, keine eigene Interaktion; Gegenprobe gegen Code nur stichwortartig in Abschnitt 2 (E-0025:25) |
| 6802 | I-0323 print_command_help | C031;C023 | H | Hilfetext (C031/C023, EG-017) zu Fragen, --yes oder Introspektion; beschreibt Verhalten, keine eigene Interaktion; Gegenprobe gegen Code nur stichwortartig in Abschnitt 2 (E-0025:25) |
| 6849 | I-0326 service_container_state | C012 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 6864 | I-0326 service_container_state | C012 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 6879 | I-0326 service_container_state | C012 | O | Docker-Restart-Policy ^(no|on-failure)$: das Wort no ist ein Policy-Name, keine Antwort |
| 6915 | I-0329 _tcp_port_reachable | C033;C017 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 6927 | I-0330 _proxy_container_publishes_port | C033;C012 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 6974 | I-0332 service_published_ips | C011;C017 | O | jq-Ausdruck mit select(); kein Menü, keine Eingabe |
| 7099 | I-0335 wanted_stack_services | C012;C019 | O | DHCP-Modus off (Modus-Wort aus .env/SOT, EG-010), kein Ja/Nein |
| 7158 | I-0337 _stack_health_round | C012 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 7166 | I-0337 _stack_health_round | C012 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 7205 | I-0339 started_stack_health_gate | C012;C013 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 7254 | I-0340 rollback_stack_update | C024;C026 | M | Meldungs- oder Retry-Wort ohne Eingabe |
| 7299 | I-0340 rollback_stack_update | C024;C026 | M | Meldungs- oder Retry-Wort ohne Eingabe |
| 7375 | I-0342 stack_update_step | C024;C023 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 7548 | I-0356 install_repo_follow_channel | C004;C032 | B-INT | Vergleich eines Zustandsflags oder Zählers mit 0; Zeile gelesen, Zuweisung der Variable nicht einzeln nachgesehen; kein Benutzereingabewort erkennbar |
| 7561 | I-0356 install_repo_follow_channel | C004;C032 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 7592 | I-0357 remove_root_checkout | C004;C027 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 7604 | I-0357 remove_root_checkout | C004;C027 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 7755 | I-0363 update_resume_handoff | C024;C030 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 7758 | I-0363 update_resume_handoff | C024;C030 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 7776 | I-0364 stack_container_drift | C024;C012 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 7838 | I-0366 perform_stack_update_flow | C024 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 7850 | I-0366 perform_stack_update_flow | C024 | B-INT | Vergleich eines Zustandsflags oder Zählers mit 0; Zeile gelesen, Zuweisung der Variable nicht einzeln nachgesehen; kein Benutzereingabewort erkennbar |
| 7855 | I-0366 perform_stack_update_flow | C024 | B-INT | Vergleich eines Zustandsflags oder Zählers mit 0; Zeile gelesen, Zuweisung der Variable nicht einzeln nachgesehen; kein Benutzereingabewort erkennbar |
| 7875 | I-0366 perform_stack_update_flow | C024 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 7891 | I-0366 perform_stack_update_flow | C024 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 7927 | I-0366 perform_stack_update_flow | C024 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 7930 | I-0366 perform_stack_update_flow | C024 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 8025 | I-0369 stack_up | C013 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 8052 | I-0370 timespan_seconds | C036 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 8110 | I-0372 cmd_openrc_loop | C014;C030 | B-INT | Vergleich eines Zustandsflags oder Zählers mit 0; Zeile gelesen, Zuweisung der Variable nicht einzeln nachgesehen; kein Benutzereingabewort erkennbar |
| 8114 | I-0372 cmd_openrc_loop | C014;C030 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 8115 | I-0372 cmd_openrc_loop | C014;C030 | B-INT | Vergleich eines Zustandsflags oder Zählers mit 0; Zeile gelesen, Zuweisung der Variable nicht einzeln nachgesehen; kein Benutzereingabewort erkennbar |
| 8122 | I-0372 cmd_openrc_loop | C014;C030 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 8123 | I-0372 cmd_openrc_loop | C014;C030 | B-INT | Vergleich eines Zustandsflags oder Zählers mit 0; Zeile gelesen, Zuweisung der Variable nicht einzeln nachgesehen; kein Benutzereingabewort erkennbar |
| 8135 | I-0373 lancache_auto_update_should_proceed | C024 | B-LES | Leser eines gespeicherten Schalters nur als Wort 1 (Rust parse_bool kennt mehr Wörter): in der Vormerkung K-012 nicht genannt, Ergänzung (B2) |
| 8173 | I-0374 cmd_auto_update | C024;C031 | B-LES | Leser eines gespeicherten Schalters nur als Wort 1 (Rust parse_bool kennt mehr Wörter): in der Vormerkung K-012 nicht genannt, Ergänzung (B2) |
| 8227 | I-0378 merge_retired_ui_settings | C027 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 8228 | I-0378 merge_retired_ui_settings | C027 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 8248 | I-0378 merge_retired_ui_settings | C027 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 8279 | I-0378 merge_retired_ui_settings | C027 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 8301 | I-0379 reconcile_auto_update_timer_state | C014;C024 | B-LES | Leser eines gespeicherten Schalters nur als Wort 1 (Rust parse_bool: true/false/1/yes/on/0/no/off): in der Vormerkung K-012/V-65 genannt (B2) |
| 8316 | I-0380 cmd_converge_tick | C030;C031 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 8462 | I-0387 logbundle_collect_secret_values | C033;C021 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 8470 | I-0387 logbundle_collect_secret_values | C033;C021 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 8506 | I-0388 logbundle_redact_stream | C033;C021 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 8521 | I-0389 logbundle_capture | C033 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 8535 | I-0390 logbundle_redact_env_file | C033;C021 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 8558 | I-0391 logbundle_named_volume_listing | C033 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 8559 | I-0391 logbundle_named_volume_listing | C033 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 8605 | I-0393 cmd_create_logs_for_issue | C033;C031 | F-ASK | Aufruf oder Definition einer Fragefunktion oder eines Hilfsparsers der ask-Familie (choose_*, prompt_dns_*, require_value, lower_case, ask) |
| 8686 | I-0393 cmd_create_logs_for_issue | C033;C031 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 8768 | I-0395 cmd_reset_to_last_known_good_config | C026;C031 | YES | --yes/-y (assume_yes) überspringt die Bestätigung; Parser je Befehl getrennt (8772 und 9333, siehe B4) |
| 8772 | I-0395 cmd_reset_to_last_known_good_config | C026;C031 | YES | --yes/-y (assume_yes) überspringt die Bestätigung; Parser je Befehl getrennt (8772 und 9333, siehe B4) |
| 8805 | I-0395 cmd_reset_to_last_known_good_config | C026;C031 | YES | --yes/-y (assume_yes) überspringt die Bestätigung; Parser je Befehl getrennt (8772 und 9333, siehe B4) |
| 8808 | I-0395 cmd_reset_to_last_known_good_config | C026;C031 | YES | --yes/-y (assume_yes) überspringt die Bestätigung; Parser je Befehl getrennt (8772 und 9333, siehe B4) |
| 8814 | I-0395 cmd_reset_to_last_known_good_config | C026;C031 | YES | --yes/-y (assume_yes) überspringt die Bestätigung; Parser je Befehl getrennt (8772 und 9333, siehe B4) |
| 8838 | I-0396 list_kea_snapshot_ids | C019;C026 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 8842 | I-0397 http_post_json | C031 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 8848 | I-0397 http_post_json | C031 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 8885 | I-0400 compose_config_value | C011 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 8895 | I-0400 compose_config_value | C011 | O | jq-Ausdruck mit select(); kein Menü, keine Eingabe |
| 8896 | I-0400 compose_config_value | C011 | O | jq-Ausdruck mit select(); kein Menü, keine Eingabe |
| 8920 | I-0401 kea_ctrl_send | C019;C031 | RC | case-Zweig über einen Rückgabecode (Selektor `$rc`, `$apply_rc`, `$upstream_rc` oder `$?`, je an der Zeile davor gelesen), kein Ja/Nein |
| 8937 | I-0403 kea_reply_check | C019;C031 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 8947 | I-0403 kea_reply_check | C019;C031 | O | Kea-Antwort result_code ungleich 0: API-Ergebnis, kein Eingabewort |
| 8969 | I-0405 kea_snapshot_host_dir | C019;C026 | O | jq-Ausdruck mit select(); kein Menü, keine Eingabe |
| 8982 | I-0406 reset_kea_to_last_known_good_config | C019;C026 | YES | --yes/-y (assume_yes) überspringt die Bestätigung; Parser je Befehl getrennt (8772 und 9333, siehe B4) |
| 9019 | I-0406 reset_kea_to_last_known_good_config | C019;C026 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 9040 | I-0406 reset_kea_to_last_known_good_config | C019;C026 | YES | --yes/-y (assume_yes) überspringt die Bestätigung; Parser je Befehl getrennt (8772 und 9333, siehe B4) |
| 9073 | I-0408 print_snapshot_line | C023;C026 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 9098 | I-0411 list_dns_zones_with_snapshots | C018;C026 | O | jq-Ausdruck mit select(); kein Menü, keine Eingabe |
| 9115 | I-0413 ui_container_exec | C012;C031 | O | exec -T: kein TTY für den Container-Befehl; keine Benutzereingabe |
| 9116 | I-0413 ui_container_exec | C012;C031 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 9124 | I-0414 reset_stack_to_last_known_good_config | C026 | YES | --yes/-y (assume_yes) überspringt die Bestätigung; Parser je Befehl getrennt (8772 und 9333, siehe B4) |
| 9134 | I-0414 reset_stack_to_last_known_good_config | C026 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 9151 | I-0414 reset_stack_to_last_known_good_config | C026 | B-MERK | Interner Merker (0/1), in der Funktion durch Prüfschritte gesetzt; Zuweisung nicht einzeln nachgesehen; kein Ja/Nein einer Antwort |
| 9153 | I-0414 reset_stack_to_last_known_good_config | C026 | YES | --yes/-y (assume_yes) überspringt die Bestätigung; Parser je Befehl getrennt (8772 und 9333, siehe B4) |
| 9159 | I-0414 reset_stack_to_last_known_good_config | C026 | O | Antwort der UI-API .answer.ok gleich true: API-Ergebnis, kein Eingabewort |
| 9160 | I-0414 reset_stack_to_last_known_good_config | C026 | M | Meldungs- oder Retry-Wort ohne Eingabe |
| 9168 | I-0415 reset_dns_to_last_known_good_config | C018;C026 | YES | --yes/-y (assume_yes) überspringt die Bestätigung; Parser je Befehl getrennt (8772 und 9333, siehe B4) |
| 9183 | I-0415 reset_dns_to_last_known_good_config | C018;C026 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 9185 | I-0415 reset_dns_to_last_known_good_config | C018;C026 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 9192 | I-0415 reset_dns_to_last_known_good_config | C018;C026 | M | Text einer die-/printf-Meldung mit Wort choose/Check; keine Eingabe |
| 9200 | I-0415 reset_dns_to_last_known_good_config | C018;C026 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 9225 | I-0415 reset_dns_to_last_known_good_config | C018;C026 | B-MERK | Interner Merker (0/1), in der Funktion durch Prüfschritte gesetzt; Zuweisung nicht einzeln nachgesehen; kein Ja/Nein einer Antwort |
| 9228 | I-0415 reset_dns_to_last_known_good_config | C018;C026 | YES | --yes/-y (assume_yes) überspringt die Bestätigung; Parser je Befehl getrennt (8772 und 9333, siehe B4) |
| 9260 | I-0417 _env_keys_restore_locked | C009;C026 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 9276 | I-0418 rollback_env_keys | C009;C026;C013 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 9285 | I-0418 rollback_env_keys | C009;C026;C013 | RC | case-Zweig über einen Rückgabecode (Selektor `$rc`, `$apply_rc`, `$upstream_rc` oder `$?`, je an der Zeile davor gelesen), kein Ja/Nein |
| 9320 | I-0419 apply_env_change_gated | C009;C013;C030 | RC | case-Zweig über einen Rückgabecode (Selektor `$rc`, `$apply_rc`, `$upstream_rc` oder `$?`, je an der Zeile davor gelesen), kein Ja/Nein |
| 9321 | I-0419 apply_env_change_gated | C009;C013;C030 | RC | case-Zweig über einen Rückgabecode (Selektor `$rc`, `$apply_rc`, `$upstream_rc` oder `$?`, je an der Zeile davor gelesen), kein Ja/Nein |
| 9330 | I-0420 cmd_reset_sign_in | C021;C031 | YES | --yes/-y (assume_yes) überspringt die Bestätigung; Parser je Befehl getrennt (8772 und 9333, siehe B4) |
| 9333 | I-0420 cmd_reset_sign_in | C021;C031 | YES | --yes/-y (assume_yes) überspringt die Bestätigung; Parser je Befehl getrennt (8772 und 9333, siehe B4) |
| 9346 | I-0420 cmd_reset_sign_in | C021;C031 | M | Meldungs- oder Retry-Wort ohne Eingabe |
| 9348 | I-0420 cmd_reset_sign_in | C021;C031 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 9351 | I-0420 cmd_reset_sign_in | C021;C031 | YES | --yes/-y (assume_yes) überspringt die Bestätigung; Parser je Befehl getrennt (8772 und 9333, siehe B4) |
| 9353 | I-0420 cmd_reset_sign_in | C021;C031 | F-CONF | Aufruf Owner confirm/confirm_flag (I-0074/I-0077): Default N; Nein beendet oder überspringt (|| in derselben Zeile); Antwort über is_yes_no, ohne Terminal Abbruch durch ask |
| 9413 | I-0421 cmd_update_ip | C017;C031 | O | Überschrift print_step Prompt for ...; Ausgabe, die Fragen folgen |
| 9415 | I-0421 cmd_update_ip | C017;C031 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is_valid_ipv4 |
| 9423 | I-0421 cmd_update_ip | C017;C031 | B-LES | Leser eines gespeicherten Schalters nur als Wort 1 (Rust parse_bool: true/false/1/yes/on/0/no/off): in der Vormerkung K-012/V-65 genannt (B2) |
| 9425 | I-0421 cmd_update_ip | C017;C031 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is_valid_ipv4 |
| 9433 | I-0421 cmd_update_ip | C017;C031 | F-ASK | Aufruf oder Definition einer Fragefunktion oder eines Hilfsparsers der ask-Familie (choose_*, prompt_dns_*, require_value, lower_case, ask) |
| 9435 | I-0421 cmd_update_ip | C017;C031 | B-LES | Leser eines gespeicherten Schalters nur als Wort 1 (Rust parse_bool kennt mehr Wörter): in der Vormerkung K-012 nicht genannt, Ergänzung (B2) |
| 9436 | I-0421 cmd_update_ip | C017;C031 | F-ASK | Aufruf oder Definition einer Fragefunktion oder eines Hilfsparsers der ask-Familie (choose_*, prompt_dns_*, require_value, lower_case, ask) |
| 9447 | I-0421 cmd_update_ip | C017;C031 | F-CONF | Aufruf Owner confirm/confirm_flag (I-0074/I-0077): Default N; Nein beendet oder überspringt (|| in derselben Zeile); Antwort über is_yes_no, ohne Terminal Abbruch durch ask |
| 9453 | I-0421 cmd_update_ip | C017;C031 | B-LES | Leser eines gespeicherten Schalters nur als Wort 1 (Rust parse_bool kennt mehr Wörter): in der Vormerkung K-012 nicht genannt, Ergänzung (B2) |
| 9518 | I-0423 _dns_upstream_conf_round | C018 | RC | case-Zweig über einen Rückgabecode (Selektor `$rc`, `$apply_rc`, `$upstream_rc` oder `$?`, je an der Zeile davor gelesen), kein Ja/Nein |
| 9519 | I-0423 _dns_upstream_conf_round | C018 | RC | case-Zweig über einen Rückgabecode (Selektor `$rc`, `$apply_rc`, `$upstream_rc` oder `$?`, je an der Zeile davor gelesen), kein Ja/Nein |
| 9525 | I-0423 _dns_upstream_conf_round | C018 | B-MERK | Interner Merker (0/1), in der Funktion durch Prüfschritte gesetzt; Zuweisung nicht einzeln nachgesehen; kein Ja/Nein einer Antwort |
| 9562 | I-0424 cmd_configure_upstream_dns | C018;C031 | B-LES | Leser eines gespeicherten Schalters nur als Wort 1 (Rust parse_bool kennt mehr Wörter): in der Vormerkung K-012 nicht genannt, Ergänzung (B2) |
| 9564 | I-0424 cmd_configure_upstream_dns | C018;C031 | O | Überschrift print_step Prompt for ...; Ausgabe, die Fragen folgen |
| 9566 | I-0424 cmd_configure_upstream_dns | C018;C031 | F-ASK | Aufruf oder Definition einer Fragefunktion oder eines Hilfsparsers der ask-Familie (choose_*, prompt_dns_*, require_value, lower_case, ask) |
| 9567 | I-0424 cmd_configure_upstream_dns | C018;C031 | F-ASK | Aufruf oder Definition einer Fragefunktion oder eines Hilfsparsers der ask-Familie (choose_*, prompt_dns_*, require_value, lower_case, ask) |
| 9579 | I-0424 cmd_configure_upstream_dns | C018;C031 | B-EIG | Vergleich einer vom Assistenten selbst gesetzten Variable (0/1 aus confirm_flag, true aus der Frage ALLOW_INSECURE_UI, 1/0 aus der Antwort auf Start now); kein Textformproblem |
| 9581 | I-0424 cmd_configure_upstream_dns | C018;C031 | F-CONF | Aufruf Owner confirm/confirm_flag (I-0074/I-0077): Default N; Nein beendet oder überspringt (|| in derselben Zeile); Antwort über is_yes_no, ohne Terminal Abbruch durch ask |
| 9588 | I-0424 cmd_configure_upstream_dns | C018;C031 | RC | case-Zweig über einen Rückgabecode (Selektor `$rc`, `$apply_rc`, `$upstream_rc` oder `$?`, je an der Zeile davor gelesen), kein Ja/Nein |
| 9589 | I-0424 cmd_configure_upstream_dns | C018;C031 | RC | case-Zweig über einen Rückgabecode (Selektor `$rc`, `$apply_rc`, `$upstream_rc` oder `$?`, je an der Zeile davor gelesen), kein Ja/Nein |
| 9636 | I-0427 die_if_any_empty | C029 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 9668 | I-0432 is_nonempty_value | C036 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 9710 | I-0435 assert_secondary_host_free | C016;C035 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 9733 | I-0435 assert_secondary_host_free | C016;C035 | M | Meldungs- oder Retry-Wort ohne Eingabe |
| 9754 | I-0436 secondary_register_post | C016;C031 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 9762 | I-0436 secondary_register_post | C016;C031 | RC | case-Zweig über einen Rückgabecode (Selektor `$rc`, `$apply_rc`, `$upstream_rc` oder `$?`, je an der Zeile davor gelesen), kein Ja/Nein |
| 9780 | I-0437 own_secondary_dir | C016;C005 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 9828 | I-0438 cmd_secondary | C016;C031 | F-ASK | Aufruf oder Definition einer Fragefunktion oder eines Hilfsparsers der ask-Familie (choose_*, prompt_dns_*, require_value, lower_case, ask) |
| 9833 | I-0438 cmd_secondary | C016;C031 | F-ASK | Aufruf oder Definition einer Fragefunktion oder eines Hilfsparsers der ask-Familie (choose_*, prompt_dns_*, require_value, lower_case, ask) |
| 9838 | I-0438 cmd_secondary | C016;C031 | F-ASK | Aufruf oder Definition einer Fragefunktion oder eines Hilfsparsers der ask-Familie (choose_*, prompt_dns_*, require_value, lower_case, ask) |
| 9843 | I-0438 cmd_secondary | C016;C031 | F-ASK | Aufruf oder Definition einer Fragefunktion oder eines Hilfsparsers der ask-Familie (choose_*, prompt_dns_*, require_value, lower_case, ask) |
| 9848 | I-0438 cmd_secondary | C016;C031 | F-ASK | Aufruf oder Definition einer Fragefunktion oder eines Hilfsparsers der ask-Familie (choose_*, prompt_dns_*, require_value, lower_case, ask) |
| 9872 | I-0438 cmd_secondary | C016;C031 | TT | Politik 4: Schalter tty in cmd_secondary koppelt Prüfungen und gespeicherte Werte an das Terminal (K-002/V-49) |
| 9874 | I-0438 cmd_secondary | C016;C031 | TT | terminal_available-Aufruf (Owner I-0025) |
| 9875 | I-0438 cmd_secondary | C016;C031 | TT | Politik 4: Schalter tty in cmd_secondary koppelt Prüfungen und gespeicherte Werte an das Terminal (K-002/V-49) |
| 9877 | I-0438 cmd_secondary | C016;C031 | B-ARG | CLI-Schalter --rotate (cmd_secondary setzt rotate=1 beim Argument, 9853); eine Option, keine Ja/Nein-Antwort und kein gespeicherter Schalter |
| 9878 | I-0438 cmd_secondary | C016;C031 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is_secondary_name |
| 9888 | I-0438 cmd_secondary | C016;C031 | B-ARG | CLI-Schalter --rotate (cmd_secondary setzt rotate=1 beim Argument, 9853); eine Option, keine Ja/Nein-Antwort und kein gespeicherter Schalter |
| 9894 | I-0438 cmd_secondary | C016;C031 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 9909 | I-0438 cmd_secondary | C016;C031 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 9930 | I-0438 cmd_secondary | C016;C031 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 9931 | I-0438 cmd_secondary | C016;C031 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 9933 | I-0438 cmd_secondary | C016;C031 | TT | Politik 4: Schalter tty in cmd_secondary koppelt Prüfungen und gespeicherte Werte an das Terminal (K-002/V-49) |
| 9935 | I-0438 cmd_secondary | C016;C031 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is_http |
| 9936 | I-0438 cmd_secondary | C016;C031 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is_nonempty_value |
| 9947 | I-0438 cmd_secondary | C016;C031 | M | Text einer die-/printf-Meldung mit Wort choose/Check; keine Eingabe |
| 9948 | I-0438 cmd_secondary | C016;C031 | F-ASK | Aufruf oder Definition einer Fragefunktion oder eines Hilfsparsers der ask-Familie (choose_*, prompt_dns_*, require_value, lower_case, ask) |
| 9956 | I-0438 cmd_secondary | C016;C031 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is_valid_ipv4 |
| 9974 | I-0438 cmd_secondary | C016;C031 | M | Meldungs- oder Retry-Wort ohne Eingabe |
| 9975 | I-0438 cmd_secondary | C016;C031 | M | Meldungs- oder Retry-Wort ohne Eingabe |
| 9976 | I-0438 cmd_secondary | C016;C031 | M | Meldungs- oder Retry-Wort ohne Eingabe |
| 9977 | I-0438 cmd_secondary | C016;C031 | B-ARG | CLI-Schalter --rotate (cmd_secondary setzt rotate=1 beim Argument, 9853); eine Option, keine Ja/Nein-Antwort und kein gespeicherter Schalter |
| 9978 | I-0438 cmd_secondary | C016;C031 | M | Meldungs- oder Retry-Wort ohne Eingabe |
| 10000 | I-0438 cmd_secondary | C016;C031 | B-ARG | CLI-Schalter --rotate (cmd_secondary setzt rotate=1 beim Argument, 9853); eine Option, keine Ja/Nein-Antwort und kein gespeicherter Schalter |
| 10004 | I-0438 cmd_secondary | C016;C031 | F-ASK | Aufruf oder Definition einer Fragefunktion oder eines Hilfsparsers der ask-Familie (choose_*, prompt_dns_*, require_value, lower_case, ask) |
| 10007 | I-0438 cmd_secondary | C016;C031 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 10020 | I-0438 cmd_secondary | C016;C031 | TT | Politik 4: Schalter tty in cmd_secondary koppelt Prüfungen und gespeicherte Werte an das Terminal (K-002/V-49) |
| 10026 | I-0438 cmd_secondary | C016;C031 | F-CONF | Aufruf Owner confirm/confirm_flag (I-0074/I-0077): Default $https_default; Nein läuft in den else- oder Fortsetzungszweig; Antwort über is_yes_no, ohne Terminal Abbruch durch ask |
| 10030 | I-0438 cmd_secondary | C016;C031 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is_valid_ipv4 |
| 10042 | I-0438 cmd_secondary | C016;C031 | TT | Politik 4: Schalter tty in cmd_secondary koppelt Prüfungen und gespeicherte Werte an das Terminal (K-002/V-49) |
| 10101 | I-0438 cmd_secondary | C016;C031 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 10115 | I-0438 cmd_secondary | C016;C031 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 10121 | I-0438 cmd_secondary | C016;C031 | M | Meldungs- oder Retry-Wort ohne Eingabe |
| 10232 | I-0438 cmd_secondary | C016;C031 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 10254 | I-0438 cmd_secondary | C016;C031 | B-INT | Vergleich eines Zustandsflags oder Zählers mit 0; Zeile gelesen, Zuweisung der Variable nicht einzeln nachgesehen; kein Benutzereingabewort erkennbar |
| 10258 | I-0438 cmd_secondary | C016;C031 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 10288 | I-0439 old_secondary_act | C016;C013 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 10302 | I-0439 old_secondary_act | C016;C013 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 10321 | I-0440 secondary_start_failed | C016;C029 | M | Meldungs- oder Retry-Wort ohne Eingabe |
| 10322 | I-0440 secondary_start_failed | C016;C029 | M | Meldungs- oder Retry-Wort ohne Eingabe |
| 10326 | I-0441 LANCACHE_SOT | C007 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 10344 | I-0443 (Start: SOT und Install-Dir) | C001;C007 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 10378 | I-0444 (Dispatcher) | C031 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 10386 | I-0444 (Dispatcher) | C031 | IN | case-Label list-prompts im Dispatcher: setzt Introspektionsmodus und fällt auf install durch (EG-017/EG-054) |
| 10387 | I-0444 (Dispatcher) | C031 | K-IN | Kommentar zum Introspektionsmodus (list-prompts); beschreibt Schutz, keine eigene Interaktion |
| 10390 | I-0444 (Dispatcher) | C031 | IN | Introspektions-Wächter WIZARD_INTROSPECT_MODE: überspringt Mutation/Netz im list-prompts-Lauf; nur statisch gelesen, nicht ausgeführt |
| 10397 | I-0444 (Dispatcher) | C031 | IN | Introspektions-Wächter WIZARD_INTROSPECT_MODE: überspringt Mutation/Netz im list-prompts-Lauf; nur statisch gelesen, nicht ausgeführt |
| 10449 | I-0445 (Install: Einleitung und Voraussetzungen) | C015;C003 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 10457 | I-0445 (Install: Einleitung und Voraussetzungen) | C015;C003 | K-IN | Kommentar zum Introspektionsmodus (list-prompts); beschreibt Schutz, keine eigene Interaktion |
| 10458 | I-0445 (Install: Einleitung und Voraussetzungen) | C015;C003 | K-IN | Kommentar zum Introspektionsmodus (list-prompts); beschreibt Schutz, keine eigene Interaktion |
| 10460 | I-0445 (Install: Einleitung und Voraussetzungen) | C015;C003 | IN | Introspektions-Wächter WIZARD_INTROSPECT_MODE: überspringt Mutation/Netz im list-prompts-Lauf; nur statisch gelesen, nicht ausgeführt |
| 10506 | I-0446 (Install: Kanal, bestehende Installation) | C015;C032 | F-ASK | Aufruf oder Definition einer Fragefunktion oder eines Hilfsparsers der ask-Familie (choose_*, prompt_dns_*, require_value, lower_case, ask) |
| 10511 | I-0446 (Install: Kanal, bestehende Installation) | C015;C032 | IN | Introspektions-Wächter WIZARD_INTROSPECT_MODE: überspringt Mutation/Netz im list-prompts-Lauf; nur statisch gelesen, nicht ausgeführt |
| 10528 | I-0446 (Install: Kanal, bestehende Installation) | C015;C032 | F-CONF | Aufruf Owner confirm/confirm_flag (I-0074/I-0077): Default N; Nein beendet oder überspringt (|| in derselben Zeile); Antwort über is_yes_no, ohne Terminal Abbruch durch ask |
| 10537 | I-0446 (Install: Kanal, bestehende Installation) | C015;C032 | F-CONF | Aufruf Owner confirm/confirm_flag (I-0074/I-0077): Default N; Nein-Folge in der Folgezeile (|| die); Antwort über is_yes_no, ohne Terminal Abbruch durch ask |
| 10556 | I-0447 (Install: Netzwerk) | C015;C017 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 10564 | I-0447 (Install: Netzwerk) | C015;C017 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 10568 | I-0447 (Install: Netzwerk) | C015;C017 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is_valid_ipv4 |
| 10573 | I-0447 (Install: Netzwerk) | C015;C017 | F-YN | Aufruf Owner yn_default (I-0030, EG-077): SOT-Vorgabe als Y/N für die folgende Frage (343-344: nur 1|true und 0|false) |
| 10575 | I-0447 (Install: Netzwerk) | C015;C017 | F-CONF | Aufruf Owner confirm_flag (I-0077, EG-078): Default aus yn_default; Nein lässt das Flag auf 0, das der Aufrufer in der Zeile davor gesetzt hat (10574, 10663, 10890); Antwort über is_yes_no, ohne Terminal Abbruch durch ask |
| 10579 | I-0447 (Install: Netzwerk) | C015;C017 | B-EIG | Vergleich einer vom Assistenten selbst gesetzten Variable (0/1 aus confirm_flag, true aus der Frage ALLOW_INSECURE_UI, 1/0 aus der Antwort auf Start now); kein Textformproblem |
| 10581 | I-0447 (Install: Netzwerk) | C015;C017 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is_valid_ipv4 |
| 10587 | I-0447 (Install: Netzwerk) | C015;C017 | IN | Introspektions-Wächter WIZARD_INTROSPECT_MODE: überspringt Mutation/Netz im list-prompts-Lauf; nur statisch gelesen, nicht ausgeführt |
| 10594 | I-0447 (Install: Netzwerk) | C015;C017 | F-ASK | Aufruf oder Definition einer Fragefunktion oder eines Hilfsparsers der ask-Familie (choose_*, prompt_dns_*, require_value, lower_case, ask) |
| 10596 | I-0447 (Install: Netzwerk) | C015;C017 | B-EIG | Vergleich einer vom Assistenten selbst gesetzten Variable (0/1 aus confirm_flag, true aus der Frage ALLOW_INSECURE_UI, 1/0 aus der Antwort auf Start now); kein Textformproblem |
| 10597 | I-0447 (Install: Netzwerk) | C015;C017 | F-ASK | Aufruf oder Definition einer Fragefunktion oder eines Hilfsparsers der ask-Familie (choose_*, prompt_dns_*, require_value, lower_case, ask) |
| 10602 | I-0447 (Install: Netzwerk) | C015;C017 | B-EIG | Vergleich einer vom Assistenten selbst gesetzten Variable (0/1 aus confirm_flag, true aus der Frage ALLOW_INSECURE_UI, 1/0 aus der Antwort auf Start now); kein Textformproblem |
| 10612 | I-0448 (Install: Daten, Cache, Auto-Update) | C015;C006;C028 | M | Text einer die-/printf-Meldung mit Wort choose/Check; keine Eingabe |
| 10613 | I-0448 (Install: Daten, Cache, Auto-Update) | C015;C006;C028 | F-ASK | Aufruf oder Definition einer Fragefunktion oder eines Hilfsparsers der ask-Familie (choose_*, prompt_dns_*, require_value, lower_case, ask) |
| 10614 | I-0448 (Install: Daten, Cache, Auto-Update) | C015;C006;C028 | V-S2-3 | LANCACHE_STATE_DIR aus REPLY von ask 10613 nur per realpath -m; Antwort wird an der Frage nicht geprüft (Prüfung erst 11184 über validate_initial_env, siehe B3) |
| 10616 | I-0448 (Install: Daten, Cache, Auto-Update) | C015;C006;C028 | K-IN | Kommentar zum Introspektionsmodus (list-prompts); beschreibt Schutz, keine eigene Interaktion |
| 10619 | I-0448 (Install: Daten, Cache, Auto-Update) | C015;C006;C028 | IN | Introspektions-Wächter WIZARD_INTROSPECT_MODE: überspringt Mutation/Netz im list-prompts-Lauf; nur statisch gelesen, nicht ausgeführt |
| 10630 | I-0448 (Install: Daten, Cache, Auto-Update) | C015;C006;C028 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is_absolute_path |
| 10635 | I-0448 (Install: Daten, Cache, Auto-Update) | C015;C006;C028 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is_positive_integer |
| 10646 | I-0448 (Install: Daten, Cache, Auto-Update) | C015;C006;C028 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is_positive_integer |
| 10659 | I-0448 (Install: Daten, Cache, Auto-Update) | C015;C006;C028 | F-YN | Aufruf Owner yn_default (I-0030, EG-077): SOT-Vorgabe als Y/N für die folgende Frage (343-344: nur 1|true und 0|false) |
| 10661 | I-0448 (Install: Daten, Cache, Auto-Update) | C015;C006;C028 | F-YN | Liest das Y aus yn_default zurück, um enabled/disabled anzuzeigen: EG-077-Mitglied (consolidate I-0448@10661, E-0074:44); zweite Darstellung der Y/N-Abbildung neben 343-344 |
| 10664 | I-0448 (Install: Daten, Cache, Auto-Update) | C015;C006;C028 | F-CONF | Aufruf Owner confirm_flag (I-0077, EG-078): Default aus yn_default; Nein lässt das Flag auf 0, das der Aufrufer in der Zeile davor gesetzt hat (10574, 10663, 10890); Antwort über is_yes_no, ohne Terminal Abbruch durch ask |
| 10665 | I-0448 (Install: Daten, Cache, Auto-Update) | C015;C006;C028 | B-EIG | Vergleich einer vom Assistenten selbst gesetzten Variable (0/1 aus confirm_flag, true aus der Frage ALLOW_INSECURE_UI, 1/0 aus der Antwort auf Start now); kein Textformproblem |
| 10678 | I-0449 (Install: LAN-Domain, Upstream-DNS) | C015;C018 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is_lan_domain |
| 10687 | I-0449 (Install: LAN-Domain, Upstream-DNS) | C015;C018 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248) |
| 10701 | I-0449 (Install: LAN-Domain, Upstream-DNS) | C015;C018 | F-ASK | Aufruf oder Definition einer Fragefunktion oder eines Hilfsparsers der ask-Familie (choose_*, prompt_dns_*, require_value, lower_case, ask) |
| 10720 | I-0450 (Install: DHCP) | C015;C019 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 10723 | I-0450 (Install: DHCP) | C015;C019 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is_valid_dhcp_mode |
| 10768 | I-0450 (Install: DHCP) | C015;C019 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is_absolute_path |
| 10770 | I-0450 (Install: DHCP) | C015;C019 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is_valid_cidr |
| 10772 | I-0450 (Install: DHCP) | C015;C019 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is_valid_ipv4 |
| 10774 | I-0450 (Install: DHCP) | C015;C019 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is_valid_ipv4 |
| 10776 | I-0450 (Install: DHCP) | C015;C019 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is_valid_ipv4 |
| 10789 | I-0450 (Install: DHCP) | C015;C019 | F-CONF | Aufruf Owner confirm/confirm_flag (I-0074/I-0077): Default N; Nein-Folge in der Folgezeile (|| die); Antwort über is_yes_no, ohne Terminal Abbruch durch ask |
| 10790 | I-0450 (Install: DHCP) | C015;C019 | M | Text einer die-/printf-Meldung mit Wort choose/Check; keine Eingabe |
| 10795 | I-0450 (Install: DHCP) | C015;C019 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248) |
| 10797 | I-0450 (Install: DHCP) | C015;C019 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is_va |
| 10799 | I-0450 (Install: DHCP) | C015;C019 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is |
| 10807 | I-0450 (Install: DHCP) | C015;C019 | F-CONF | Aufruf Owner confirm/confirm_flag (I-0074/I-0077): Default N; Nein läuft in den else- oder Fortsetzungszweig; Antwort über is_yes_no, ohne Terminal Abbruch durch ask |
| 10808 | I-0450 (Install: DHCP) | C015;C019 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is_valid_ |
| 10810 | I-0450 (Install: DHCP) | C015;C019 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is_valid_ipv4 |
| 10812 | I-0450 (Install: DHCP) | C015;C019 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is_valid_dhcp |
| 10814 | I-0450 (Install: DHCP) | C015;C019 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is_valid_dns_name |
| 10816 | I-0450 (Install: DHCP) | C015;C019 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is_val |
| 10819 | I-0450 (Install: DHCP) | C015;C019 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248) |
| 10831 | I-0450 (Install: DHCP) | C015;C019 | F-CONF | Aufruf Owner confirm/confirm_flag (I-0074/I-0077): Default N; Nein läuft in den else- oder Fortsetzungszweig; Antwort über is_yes_no, ohne Terminal Abbruch durch ask |
| 10832 | I-0450 (Install: DHCP) | C015;C019 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248) |
| 10835 | I-0450 (Install: DHCP) | C015;C019 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248) |
| 10837 | I-0450 (Install: DHCP) | C015;C019 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248) |
| 10862 | I-0450 (Install: DHCP) | C015;C019 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is_va |
| 10864 | I-0450 (Install: DHCP) | C015;C019 | F-ASK | Aufruf Owner ask_checked/ask_list (I-0027/I-0029, EG-023): Wiederholung bis die Prüfung besteht; ohne Terminal Abbruch durch ask (247-248); Check is_valid_ipv4 |
| 10876 | I-0451 (Install: PTR und NTP) | C015;C018;C019 | F-ASK | Aufruf oder Definition einer Fragefunktion oder eines Hilfsparsers der ask-Familie (choose_*, prompt_dns_*, require_value, lower_case, ask) |
| 10884 | I-0451 (Install: PTR und NTP) | C015;C018;C019 | F-YN | Aufruf Owner yn_default (I-0030, EG-077): SOT-Vorgabe als Y/N für die folgende Frage (343-344: nur 1|true und 0|false) |
| 10888 | I-0451 (Install: PTR und NTP) | C015;C018;C019 | F-YN | Liest das Y aus yn_default zurück, um enabled/disabled anzuzeigen: EG-077-Mitglied (consolidate I-0451@10888, E-0074:44); zweite Darstellung der Y/N-Abbildung neben 343-344 |
| 10891 | I-0451 (Install: PTR und NTP) | C015;C018;C019 | F-CONF | Aufruf Owner confirm_flag (I-0077, EG-078): Default aus yn_default; Nein lässt das Flag auf 0, das der Aufrufer in der Zeile davor gesetzt hat (10574, 10663, 10890); Antwort über is_yes_no, ohne Terminal Abbruch durch ask |
| 10894 | I-0451 (Install: PTR und NTP) | C015;C018;C019 | B-EIG | Vergleich einer vom Assistenten selbst gesetzten Variable (0/1 aus confirm_flag, true aus der Frage ALLOW_INSECURE_UI, 1/0 aus der Antwort auf Start now); kein Textformproblem |
| 10914 | I-0452 (Install: Admin-UI-Zugang) | C015;C021 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 10918 | I-0452 (Install: Admin-UI-Zugang) | C015;C021 | F-CONF | Aufruf Owner confirm/confirm_flag (I-0074/I-0077): Default N; Nein läuft in den else- oder Fortsetzungszweig; Antwort über is_yes_no, ohne Terminal Abbruch durch ask |
| 10920 | I-0452 (Install: Admin-UI-Zugang) | C015;C021 | F-ASK | Aufruf oder Definition einer Fragefunktion oder eines Hilfsparsers der ask-Familie (choose_*, prompt_dns_*, require_value, lower_case, ask) |
| 10921 | I-0452 (Install: Admin-UI-Zugang) | C015;C021 | V-S2-3 | UI_AUTH_USER aus REPLY von ask 10920 ohne ask_checked; ungeprüft bis validate_initial_env 11184 (siehe B3) |
| 10923 | I-0452 (Install: Admin-UI-Zugang) | C015;C021 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 10924 | I-0452 (Install: Admin-UI-Zugang) | C015;C021 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 10940 | I-0452 (Install: Admin-UI-Zugang) | C015;C021 | IN | Introspektions-Wächter WIZARD_INTROSPECT_MODE: überspringt Mutation/Netz im list-prompts-Lauf; nur statisch gelesen, nicht ausgeführt |
| 10957 | I-0452 (Install: Admin-UI-Zugang) | C015;C021 | F-YN | Aufruf Owner yn_default (I-0030, EG-077): SOT-Vorgabe als Y/N für die folgende Frage (343-344: nur 1|true und 0|false) |
| 10958 | I-0452 (Install: Admin-UI-Zugang) | C015;C021 | F-CONF | Aufruf Owner confirm/confirm_flag (I-0074/I-0077): Default $insecure_yn; Nein läuft in den else- oder Fortsetzungszweig; Antwort über is_yes_no, ohne Terminal Abbruch durch ask |
| 10964 | I-0452 (Install: Admin-UI-Zugang) | C015;C021 | M | Meldungs- oder Retry-Wort ohne Eingabe |
| 10971 | I-0452 (Install: Admin-UI-Zugang) | C015;C021 | B-EIG | Vergleich einer vom Assistenten selbst gesetzten Variable (0/1 aus confirm_flag, true aus der Frage ALLOW_INSECURE_UI, 1/0 aus der Antwort auf Start now); kein Textformproblem |
| 10981 | I-0453 (Install: Beginn der Mutationen) | C015;C009 | IN | Introspektions-Wächter WIZARD_INTROSPECT_MODE: überspringt Mutation/Netz im list-prompts-Lauf; nur statisch gelesen, nicht ausgeführt |
| 11015 | I-0453 (Install: Beginn der Mutationen) | C015;C009 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 11051 | I-0454 render_initial_env | C010 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 11167 | I-0455 validate_initial_env | C010 | P | Parser: read/mapfile liest aus Here-String, Datei oder Prozess (done-Umleitung einzeln geprüft), nie vom Terminal oder stdin des Skripts |
| 11202 | I-0456 (Install: .env schreiben, Verzeichnisse, Host-Services) | C015;C009;C014 | B-EIG | Vergleich einer vom Assistenten selbst gesetzten Variable (0/1 aus confirm_flag, true aus der Frage ALLOW_INSECURE_UI, 1/0 aus der Antwort auf Start now); kein Textformproblem |
| 11231 | I-0456 (Install: .env schreiben, Verzeichnisse, Host-Services) | C015;C009;C014 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 11344 | I-0458 (Install: Pull und Start) | C015;C013 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 11346 | I-0458 (Install: Pull und Start) | C015;C013 | B-EIG | Vergleich einer vom Assistenten selbst gesetzten Variable (0/1 aus confirm_flag, true aus der Frage ALLOW_INSECURE_UI, 1/0 aus der Antwort auf Start now); kein Textformproblem |
| 11348 | I-0458 (Install: Pull und Start) | C015;C013 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 11350 | I-0458 (Install: Pull und Start) | C015;C013 | B-EIG | Vergleich der vom Assistenten gesetzten Variable start_now (0 aus Nein auf Start now?); kein Textformproblem |
| 11353 | I-0458 (Install: Pull und Start) | C015;C013 | B-EIG | Vergleich einer vom Assistenten selbst gesetzten Variable (0/1 aus confirm_flag, true aus der Frage ALLOW_INSECURE_UI, 1/0 aus der Antwort auf Start now); kein Textformproblem |
| 11358 | I-0458 (Install: Pull und Start) | C015;C013 | B-EIG | Vergleich einer vom Assistenten selbst gesetzten Variable (0/1 aus confirm_flag, true aus der Frage ALLOW_INSECURE_UI, 1/0 aus der Antwort auf Start now); kein Textformproblem |
| 11363 | I-0458 (Install: Pull und Start) | C015;C013 | B-EIG | Vergleich der vom Assistenten gesetzten Variable start_now (0 aus Nein auf Start now?); kein Textformproblem |
| 11375 | I-0459 (Install: Health, Upstream-Prüfung, Abschluss) | C015;C012;C018 | K | Kommentar mit Wortfund (prompt/read/stdin/again/ask); beschreibt Verhalten, keine eigene Interaktion |
| 11377 | I-0459 (Install: Health, Upstream-Prüfung, Abschluss) | C015;C012;C018 | B-INT | Vergleich eines Zustandsflags mit 1/true; Zuweisung der Variable über die ersten vier `grep`-Treffer je Variablenname nachgesehen (2728 und 8025 einzeln gelesen; kein Benutzereingabewort, kein gespeicherter Schalter) |
| 11387 | I-0459 (Install: Health, Upstream-Prüfung, Abschluss) | C015;C012;C018 | RC | case-Zweig über einen Rückgabecode (Selektor `$rc`, `$apply_rc`, `$upstream_rc` oder `$?`, je an der Zeile davor gelesen), kein Ja/Nein |
| 11388 | I-0459 (Install: Health, Upstream-Prüfung, Abschluss) | C015;C012;C018 | RC | case-Zweig über einen Rückgabecode (Selektor `$rc`, `$apply_rc`, `$upstream_rc` oder `$?`, je an der Zeile davor gelesen), kein Ja/Nein |
| 11401 | I-0459 (Install: Health, Upstream-Prüfung, Abschluss) | C015;C012;C018 | RC | Vergleich von Rückgabecode oder Zähler (-eq/-ne/(( ))), kein Ja/Nein |
| 11405 | I-0459 (Install: Health, Upstream-Prüfung, Abschluss) | C015;C012;C018 | B-INT | Vergleich eines Zustandsflags oder Zählers mit 0; Zeile gelesen, Zuweisung der Variable nicht einzeln nachgesehen; kein Benutzereingabewort erkennbar |
| 11416 | I-0459 (Install: Health, Upstream-Prüfung, Abschluss) | C015;C012;C018 | B-EIG | Vergleich einer vom Assistenten selbst gesetzten Variable (0/1 aus confirm_flag, true aus der Frage ALLOW_INSECURE_UI, 1/0 aus der Antwort auf Start now); kein Textformproblem |
| 11425 | I-0459 (Install: Health, Upstream-Prüfung, Abschluss) | C015;C012;C018 | B-EIG | Vergleich einer vom Assistenten selbst gesetzten Variable (0/1 aus confirm_flag, true aus der Frage ALLOW_INSECURE_UI, 1/0 aus der Antwort auf Start now); kein Textformproblem |

## 5 Gegenproben zu `read`, Ja/Nein und Terminal

Jedes `read` außerhalb von `ask` (Bewertung je Zeile steht in der Tabelle, Kategorie P):
- 61 `while ... read`-Schleifen: 54 mit `done <<< "$var"`, 6 mit `done < Datei` (6237, 6261, 6432, 7592, 8506, 8535), 1 mit `done < <(lancache_image_ref_vars)` (10101). Ich habe zu jeder Schleife die zugehörige `done`-Zeile mit einem `awk` gleicher Einrückung herausgesucht und gelesen. Keine Schleife liest ohne Umleitung.
- 23 weitere `read`-Zeilen: alle mit `<<<`, `<<'EOF'` (59) oder `<&fd`. Davon sind zwei C022 (215 Antwort-Datei der Introspektion `<&"$WIZARD_INTROSPECT_ANSWERS_FD"`, 252 `<&"$tty_fd"`).
- 16 `mapfile`-Zeilen: alle `<<<`.
- `/dev/tty` steht genau zweimal im Code, in `terminal_available` (231) und in `ask` (249). `stty`, `read -s`, `read -t`, `select` als Bash-Befehl sowie `whiptail` und `dialog` kommen nicht vor; `select(` steht nur in jq-Ausdrücken (2960, 6974, 8895, 8896, 8969, 9098).
- Ergebnis: `ask` (252) ist die einzige Stelle, die vom Bediener liest (Terminal), `wizard_introspect_record_prompt` (215) die einzige, die Antworten aus einer Datei nimmt. Das gilt für den Stand der Datei und für die Wörter, die das Muster erfasst; ein Aufruf eines externen Programms, das selbst fragt (zum Beispiel `docker`, `git`, `sudo`), wäre nicht über `read` sichtbar. Die Fremdwerkzeuge mit `-y`/`--noconfirm` stehen in B6.

Jede Prüfung auf Ja/Nein:
- Eingabeprüfung: `is_yes_no` (1118-1122, `y|yes|n|no` nach `lower_case`) und `confirm` (1112, `y` oder `yes`). Beides ausgeführt in P1 bis P3. Es gibt keine dritte Auswertung einer Ja/Nein-Antwort (Suche nach den Mustern aus P1 und P4 sowie `[y/N]`, `y|yes|n|no`, `[Yy]*`: nur 1102, 1106, 1112, 1120, dazu die Y/N-Rückübersetzungen 10661 und 10888).
- Vorgabe: `yn_default` (343-344) mit `1|true` und `0|false`, sonst `die`. Aufrufer 10573, 10659, 10884, 10957 verwenden `|| exit $?`, sodass das `die` im `$(...)` den Lauf beendet.
- Flag: `confirm_flag` (1135-1138) setzt nur die 1; die 0 setzen die Aufrufer vorher selbst (773, 10574, 10663, 10890; EG-078).
- Antworten auf Ja/Nein ohne `confirm`-Wrapper: 10661 und 10888 lesen das `Y` aus `yn_default` zurück (EG-077, Kategorie F-YN in der Tabelle), 11350 und 11363 vergleichen `start_now` mit `0` (gesetzt durch `confirm "Start now?" "Y" || start_now=0`, 11310; eigene Variable). Das sind die einzigen weiteren Stellen, die eine Ja/Nein-Antwort auswerten.
- Gespeicherte Schalter lesen: B-LES in der Tabelle (B2).
- `--yes`: zwei Parser (B4).

## 6 Befunde, Verdachtsfälle, Beobachtungen

Einstufung nach AG-INT-001: „bestätigt“ nur mit Ausführung und Erreichbarkeit, sonst „statisch“ oder „Verdacht“.

**B1 (bestätigt durch Ausführung, Erreichbarkeit heute nicht gegeben):** `confirm` mit kleingeschriebenem Default `y` zeigt `[y/N]` und liefert bei Enter Ja. Das Inventar führt es als Verdacht an I-0074 (ohne Nummer), E-0006:25. Der Kommentar 1103-1105 verspricht, Hinweis und Default könnten nicht abweichen; das gilt nur für `Y` und `N`.
- Ausführung P2 (`confirm "Q?" "y"`, Antwort leer): Ausgabe `PROMPT Q? [y/N] y`, danach `ANS=yes`, rc 0.
- Erreichbarkeit: Ich habe alle 24 Aufrufstellen von `confirm` und `confirm_flag` gelesen (Zeilen 732, 738, 774, 866, 1152, 1263, 1275, 1812, 9090, 9353, 9447, 9581, 10026, 10528, 10537, 10575, 10664, 10789, 10807, 10831, 10891, 10918, 10958, 11310; dazu der Wrapper 1137). Alle übergeben `"Y"`, `"N"` oder eine Variable, die nur `Y`/`N` erhält (`use_yn` 724/726, `yn` 763/769, `https_default` 10024/10025, `yn_default`-Ausgabe 343-344). Ein Kleinbuchstabe kommt heute nicht vor. Die Lücke liegt am Owner (`confirm`, EG-076/EG-077) und würde bei einer neuen Aufrufstelle wirksam.
- Richtung für P08: Default am Owner auf `Y`/`N` normalisieren oder ablehnen (am Owner, nicht an den Aufrufern).

**B2 (statisch, Erweiterung einer Vormerkung):** Gespeicherte Schalter werden in `setup.sh` nur als Wort `1` gelesen, Rust akzeptiert acht Wörter (`services/lancache-ng/src/lancache-ng.rs` 3237-3255: nach `trim` und Kleinschreibung `true`/`false`/`1`/`yes`/`on`/`0`/`no`/`off`). Die Vormerkung K-012/V-65 nennt 3053, 5397, 9423 und 8301. S2 findet zusätzlich Leser gespeicherter Schalter an fünf Zeilen (drei Variablen), die nur `1` kennen: 8135 und 8173 (`auto_update_enabled`, Wert aus `env_or_sot_default AUTO_UPDATE_ENABLED` 8165; bei `true` gilt der Auto-Update-Lauf als aus), 9435 und 9453 (`https_on` aus `get_env_var HTTPS_ENABLED` 9421, gleicher Wert wie 9423) und 9562 (`old_reverse` aus `env_or_sot_default DNS_LOCAL_REVERSE_ZONES` 9547, Anzeige „Current configuration“ der PTR-Zonen, 9558-9562). Zwei weitere Zeilen lesen Altwerte der 1.x-Migration und sind eine andere Klasse: 5583 (`DHCP_MODE=1` wird zu `kea`) und 5588 (`DHCP_ENABLED=1`); welche Wörter die 1.x-Fassung schrieb, habe ich nicht geprüft. Für 48 Vergleiche mit 1/true (Kategorie B-INT; mechanisch gezählt) habe ich je Variablenname die ersten vier `grep`-Treffer der Zuweisungen angesehen (29 Variablennamen; `state` 2728 und `wait` 8025 zusätzlich einzeln gelesen, dazu `CONVERGENCE_TIMER_WAS_ENABLED` nur über die grep-Treffer 4353, 4364, 4389, 4390 gesehen, `state` 2723-2728 gelesen; `CONVERGENCE_TIMER_WAS_ACTIVE` per `grep -n 'CONVERGENCE_TIMER_WAS_ACTIVE='` nachgesehen: Zuweisungen 4352, 4363, 4375, also intern gesetzt); sie kommen aus Argumenten, Host-Abfragen, Zählern oder Zustandsdateien, nicht aus der `.env`. Die Leser aus der `.env` sind die B-LES- und B-ALT-Zeilen oben, nicht B-INT. Die 13 zusätzlichen 0-Vergleiche aus P4 (B-INT, mechanisch gezählt: 575, 625, 680, 1271, 4370, 7548, 7850, 7855, 8110, 8115, 8123, 10254, 11405) habe ich an der gelesenen Zeile beurteilt, ohne jede Zuweisung nachzusehen. Ausgeführt habe ich nichts davon. Reichweite und Wirkung beschreibt E-0094 (Abschnitte 3.11 bis 3.14, V-65) für HTTPS; für `AUTO_UPDATE_ENABLED` und `DNS_LOCAL_REVERSE_ZONES` habe ich sie nicht geprüft. Die Bedingung der Vormerkung (Rollenprüfung in `update-ip` zuerst, E-0094:1048; die Fassung E-0094:999 ist in der Quelle als berichtigt markiert) bleibt unberührt. **C022-eigener Fall (Don't 8):** `prompt_dns_local_reverse_zones` liest den Schalter in 769 (`[[ "$current" != 1 ]] || yn="Y"`). Der Install übergibt `install_reverse_zones` aus `prod_env_default DNS_LOCAL_REVERSE_ZONES` (10875-10876), die SOT-Vorgabe ist 1 (`build-manifest.yml` 942, laut `awk` unter `runtime` und `defaults`), dort gibt es kein Textformproblem. `configure-upstream-dns` übergibt `old_reverse` aus `env_or_sot_default` (9547, 9567); steht in der `.env` ein anderes Bool-Wort als `1` (das Schema nennt den Typ `bool`, `build-manifest.yml` 1935), zeigt die Frage die Vorgabe N, und bei Enter bleibt das Flag 0; im Aufrufer (9555-9582 gelesen) steht vor `confirm "Apply changes?" "N"` (9581) kein Schreibbefehl, sondern die Anzeige, die Fragen 9566-9567, der Vergleich und der Zweig „No change“ mit `exit 0`; den Rumpf von `prompt_dns_upstream` ab 736 und den Schreibweg nach 9581 habe ich nicht gelesen. Auch die Anzeige der aktuellen Konfiguration (9562) liest den alten Wert nur als `1` und zeigt sonst „off“. Statisch; ob ein Schreibweg ein anderes Wort als `1` schreibt, habe ich nicht geprüft.

**B3 (statisch, Verdacht, nicht ausgeführt):** Zwei Freitext-Fragen der Installation laufen über `ask` ohne `ask_checked`: „Data folder“ (10613, danach `realpath -m "$REPLY"` 10614) und „Username“ (10920, danach `UI_AUTH_USER="$REPLY"` 10921). Beide Werte stehen in `render_initial_env` (`LANCACHE_STATE_DIR=${LANCACHE_STATE_DIR}` an 11043, `UI_AUTH_USER=${UI_AUTH_USER}` an 11144), also prüft `validate_initial_env` (11160-11177, ruft `validate_env_value`; `env_value_is_safe` lehnt `$`, Backtick, `"`, `'`, Backslash, `#` und Zeilenumbruch ab, danach `die`) sie erst kurz vor dem Schreiben der `.env`. Mutationen davor: `mkdir -p "$LANCACHE_STATE_DIR"` mit dem ungeprüften Pfad (10620), das Angebot `ip addr add` (`ensure_host_ipv4`, 10971, nur nach Ja), das Wegsetzen einer alten `.env.local` per `mv` (10989); dazu die Registry- und Secret-Schritte 10995-11018 und 10947 (Seiteneffekte nicht gelesen). Der Fragetext „(not the install folder)“ hat in meiner Suche keine Prüfung gefunden: Die Suche nach `STATE_DIR` und `INSTALL_DIR` in einer Zeile ergab nur 3805 (eine Zuweisung) und 10613 (den Fragetext). Ob eine andere Prüfung (Compose, SOT-Schema) greift, habe ich nicht gelesen: nicht geprüft. Berührt AG-OP-010 (Prüfung vor Mutation) und V013 (ungültige Eingabe: Wiederholung bzw. Abbruch). Das Verhalten wäre: eine ungültige Antwort bricht erst später ab statt zu wiederholen, nach einem Verzeichnis, einer möglichen Host-IP und dem Wegsetzen der `.env.local`. Im Introspektionsmodus läuft `validate_initial_env` nicht (Aufruf 11184 liegt im Block `if [[ "$WIZARD_INTROSPECT_MODE" != "1" ]]` ab 10981; sein schließendes `fi` steht bei 11237, gelesen: 11233-11240 mit dem Kommentar "ends the block opened before Writing .env"; ein einzeiliges `if ...; fi` in Spalte 1 zwischen 10981 und 11237 gibt es nicht, `awk` leer), `list-prompts` kann solche Antworten also nicht ablehnen.

**B4 (statisch, Duplikat-Verdacht nach AG-CODE-011):** Zwei Parser desselben Schalters `--yes|-y`: `cmd_reset_to_last_known_good_config` (8768-8775, andere Wörter landen in `positional`) und `cmd_reset_sign_in` (9330-9336, jedes andere Wort wird zu `install_dir`, also auch ein Tippfehler wie `--yse`). Zwei Überspringarten: `confirm_snapshot_rollback` (9089) kehrt bei `assume_yes=1` zurück, `cmd_reset_sign_in` (9351) umschließt die Frage mit `if`. Der Hilfetext nennt `-y` nur bei `reset-to-last-known-good-config` (6802); bei `reset-sign-in` nennt er `--yes` (6533, 6641, 6644), `-y` steht dort nicht im Hilfetext, obwohl 9333 es akzeptiert (`grep -n -E -- '(^|[[:space:]])-y([[:space:],]|$)' setup.sh` im Bereich 6479-6822: nur 6802). Andere Befehle mit Frage (`update-ip`, `configure-upstream-dns`, `secondary`, `install`) haben keinen `--yes`; ohne Terminal brechen sie ab (P4 für `confirm`). Eine Gruppe „Bestätigung überspringen“ ist nicht gebildet (I-0395 trägt laut `inventory.tsv` Spalte 20 `EG-016@8817,8820` und `EG-063@8794-8820`, I-0420 `EG-054`, `EG-049`, `EG-146`, `EG-005`, `EG-109`; soweit ich Definitionen gelesen habe, ist keine davon eine Gruppe für das Überspringen der Bestätigung: EG-054 ist die Befehlstabelle (E-0069:19), EG-063 eine Alias-Tabelle (E-0070:67), EG-016 Befehlshinweise, EG-146 der Anmeldezustand der Admin-UI; die Definitionen von EG-049, EG-005 und EG-109 habe ich nicht nachgeschlagen).

**B5 (statisch, Duplikat-Verdacht):** Der Introspektions-Wächter steht an 10 Stellen in drei Schreibweisen: `= "1"` (239, 867, 10940), `= 1` (665), `!= "1"` (10460, 10511, 10587, 10619, 10981, 11314). Ändert sich die Semantik des Flags, müssen alle zehn folgen (AG-CODE-011 Absatz zur gemeinsamen Pflege). E-0089:995 hat die Wächter nur statisch gelesen. Ich habe sie gezählt, nicht ausgeführt. Ein Test außerhalb von `setup.sh` fehlt in meiner Suche (`git grep` nach `list-prompts` und `WIZARD_INTROSPECT` findet nur Doku: `docs/combined-release-and-checklist.md` 544/546 und `docs/design-plannings/capability-inventory.md` 370); das ist keine vollständige Test-Suche (nur diese zwei Wörter). Der Kommentar 10458 („lets list-prompts run cheaply in CI“) hat in meiner Suche keinen Aufrufer unter `.github/` (nur `docs/`); eine CI-Nutzung ist damit nicht belegt (Beobachtung, kein Defekt).

**B6 (Beobachtung, gehört zu C003/C015, nicht bewertet):** Paketmanager laufen ohne Rückfrage (`apt-get install -y` 1308, `apt-get update -y` 1331/1490/1505/1532, `dnf|yum install -y` 1332/1693/1700/1702/1704, `pacman -Syu --noconfirm` 1333, `gpg --yes` 1498). Mit `pacman -Syu` wird das ganze System aktualisiert (E-0006:22 führt das als Pass-2-Frage). Ob der Operator vorher zustimmt, entscheidet nicht diese Stelle; `install` installiert fehlende Werkzeuge vor den Fragen (`ensure_stack_requirements_installed` im Block ab 10460, der mit dem `fi` bei 10495 endet, gelesen; ein einzeiliges `if ...; fi` in Spalte 1 zwischen 10460 und 10495 gibt es nicht, `awk` leer; nur ohne Introspektion). Als Design der Paketinstallation nicht bewertet.

**B7 (bestätigt durch Ausführung, klein):** Ein ohne Terminal abgebrochener `ask_checked` hinterlässt eine leere Temp-Datei. `ask_checked` legt `reason_file` mit `mktemp` an (274), ruft `ask` (275), und `die` darin beendet den Lauf, bevor `rm -f` (288) läuft; es gibt keinen EXIT-Trap dafür. Ausführung P6: `TMPDIR=<eigenes Verzeichnis> setsid -w bash -c '... confirm "Q?" "Y"' </dev/null` endet mit `DIE: setup.sh needs a terminal ...`, rc 1, danach lag genau eine 0-Byte-Datei `tmp.*` im `TMPDIR`. Dasselbe gilt für jedes `die` in der Prüffunktion und für `exit $?` bei der Normalisierung (281). Reichweite: jede Frage über `ask_checked` (also auch `ask_list`, `confirm`, `confirm_flag`) ohne Terminal; das einfache `ask` (10613, 10920) legt keine Temp-Datei an.

**Probe-Ergebnisse (alle mit `set -euo pipefail`, bash 5.3.9 in der Sandbox, Stub-Funktionen, nicht im `build-tools`-Image, AG-VAL-030 damit nur teilweise erfüllt):**
- P1 (Introspektion, Antworten `""`, `maybe`, `yes`): `confirm "Q1?" "Y"` → Ja (Enter nimmt den Default); `confirm "Q2?" "N"` → erst `ERR: Answer y or n: maybe`, dann Ja. Wiederholung bei Tippfehler und Default bei Enter funktionieren.
- P2: siehe B1.
- P3 (nur `maybe` als Antwort): `ERR: Answer y or n: maybe`, dann `DIE: list-prompts: 'Q? [y/N]' rejected its answer; add a valid one to the answers file.`, rc 1. Eine abgelehnte Antwort ohne neue Antwort endet mit Fehler statt mit einer Endlosschleife.
- P4 (ohne Terminal: `setsid -w`, stdin `/dev/null`, kein Introspektionsmodus): `DIE: setup.sh needs a terminal to ask 'Q? [Y/n]'; ...`, rc 1. Eine Frage ohne Terminal nimmt keinen Default an (V006), jedenfalls für `confirm` unter diesen Bedingungen. Nicht ausgeführt: `curl | bash` mit echtem Terminal, `choose_bind_ip` ohne Terminal (rc 1), `ensure_docker_userland_proxy` ohne Terminal, `cmd_secondary` mit `tty=0`.
- P5 (`set -e` in der `&&`-Liste): Funktion `chk` mit `r=$(false)` in `chk && echo ...` mit `set -euo pipefail` läuft nach dem fehlgeschlagenen Aufruf weiter (Ausgabe `after-failing-assignment (still running)` und `&&-list: set -e did not stop inside chk`). Das belegt das Konstrukt, nicht eine Wirkung in `setup.sh`.
- P6: siehe B7.

## 7 Dieselbe Fehlerklasse (Don't 8)

- Klasse B7 (Temp-Datei bleibt bei `die` liegen): Weitere `mktemp`-Stellen ohne Aufräumen auf dem `die`-Pfad: 3683 (`tmp` der Public Suffix List, `write_file_atomically ... || die` 3693-3694 lässt `$tmp` liegen), 7590 (`list`; `die` in 7591 und 7593 lässt `$list` liegen). Mit Trap oder Aufräumfunktion sind 4027 (EXIT-Trap 4029), 5383 (`migrate_env_restore`), 6317 (`restore_cleanup`), 8641 (Aufräumfunktion laut E-0095 s2a, in `setup.sh` selbst nicht gelesen). Statisch, nicht ausgeführt.
- Klasse B1/B2 (Owner nimmt Eingaben nicht in eine Form): `yn_default` kennt nur `1|true|0|false` (343-344), `is_yes_no` nur `y|yes|n|no`, Rust acht Wörter. Keine zweite Ja/Nein-Auswertung gefunden (Abschnitt 5).
- Klasse B3 (Antwort wird erst spät geprüft): Die anderen `ask`-Aufrufe sind 10613 und 10920 (außerhalb der ask_checked-Aufrufer), sonst läuft jede Frage über `ask_checked`/`ask_list`/`confirm`. Gesucht mit `grep -nE '(^|[^_a-z])ask +"' setup.sh`: 4 Treffer (275, 286, 10613, 10920), davon 2 außerhalb von C022.

## 8 Was ich nicht geprüft habe (Do 21)

- Nicht jede der 398 Vorab-Fundstellen habe ich mit eigenem Umgebungsfenster im Scratch-Stand gelesen (Abschnitt 1). Die T-Einordnung der Werkzeug- und Inventardateien beruht auf dem zitierten Zeilentext.
- Der Issue-Verlauf (Do 10) ist in zwei Durchgängen gelesen, die Reihenfolge Text vor Kommentaren (AG-GH-019) erst im zweiten Durchgang eingehalten (Abschnitt 0); verwertet habe ich daraus für S1/S2 nichts (Abschnitt 0). Die Gegenstände, die der Maintainer im Issue regelt (CI 2.0, Versionsverwaltung, Rust-Konsolidierung, `ci.bats`), habe ich nicht auf Auswirkungen für C022 untersucht: nicht geprüft.
- Keine Ausführung von `setup.sh` selbst, kein Aufruf der Befehle `install`, `secondary`, `update-ip`, `configure-upstream-dns`, `reset-sign-in`, `reset-to-last-known-good-config`; keine Probe mit echtem Terminal oder `curl | bash`; keine Probe im `build-tools`-Image oder auf einer Runner-Infrastruktur.
- Die Wirkung der Introspektions-Wächter (B5), der Bool-Leser (B2), der ungeprüften Freitext-Antworten (B3) und der Temp-Datei-Reste außerhalb von `ask_checked` (Abschnitt 7) habe ich nicht ausgeführt (B7 selbst schon, Probe P6).
- Die Header-Prüfung für `*.tsv` und `*.txt` (Abschnitt 0, AG-HDR) und die Zeitzone von `date` gegen eine unabhängige Quelle (AG-LAW-002) habe ich nicht geprüft.
- Die Gegenprobe zu den Hilfetexten (A-Zeile E-0025:25) beschränkt sich auf vier Stellen (6714-6727, 6641-6644, 6673, 6802).
- S3 bis S6 und S5 (README, Rust, SOT, CI) sind nicht mein Auftrag; nur die in Abschnitt 2 und 6 genannten `git grep`-Stichproben habe ich gemacht.
- Alle Prüffunktionen von `ask_checked` (außer `dns_name_normalized` und `is_yes_no`) habe ich nicht einzeln auf Fehlschläge im Inneren gelesen (A-Zeile E-0003:19).
- Ob `setup.sh` mit dem Stand, auf den sich die Zeilennummern beziehen, byte-gleich ist, habe ich nur gegen `HEAD` des Worktrees geprüft (`cmp`), nicht gegen den Scratch-Stand (den darf ich nicht lesen). Die größte Zeile in `inventory.tsv` ist 11438 und gleich `wc -l setup.sh`.

## 9 Abschlussprüfung, Advisor-Durchläufe, Takt, Basis

Zeiten stammen aus `TZ=Europe/Berlin git log --date=format-local:'%H:%M:%S %Z'` oder aus `date`; alles andere steht als Zeitfenster. Die Commit-Zeitstempel sind Sandbox-Zeit, nicht gegen eine unabhängige Quelle geprüft (AG-LAW-002).

**Advisor-Durchläufe (AG-WF-033/-035).** Das Gate gilt erst als erfüllt, wenn ein Durchlauf ohne offene Befunde endet.

| Runde | Stand davor | Kernbefunde | Behebung |
|---|---|---|---|
| 1 | `433abb86` (09:33:36 CET) | Temp-Reste meiner Proben und Lesen von `/tmp/claude-0/*` nicht offengelegt; Vorgriff auf Abschnitt 9; 5583 und alle B-INT-Zeilen pauschal eingeordnet; B1/B3 Zeilenangaben; S2 erfasste Ja/Nein-Prüfungen nur als Vergleich mit 1/true (Muster P4 fehlte); Gegenprobe der Muster per `cmp` fehlte; lange Vorab-Zeilen nur gekürzt gesehen; Do 10 nicht gelesen; AG-HDR für die drei Dateien nicht geklärt | `171f54bd` (12:32:19 CET, erste Handlung nach der Fortsetzung; enthält die Arbeit zwischen 09:33 CET und dem Abbruch durch das API-Limit) |
| 2 | `171f54bd` | Aussage „Körper plus Kommentare gelesen“ falsch (nur Kommentare, Text erst nachgelesen); AGENTS.md nach der Fortsetzung neu lesen, `.github/AGENTS.md` und `CLAUDE.md`; Offenlegung des `/tmp`-Lesens und der Takt-Lücke, Uhrzeiten als Zeitfenster; Kategorie RC pauschal (Merker, `--rotate`); B2-Zahl der Variablennamen | `d376ddf2` (12:35:52 CET) |
| 3 | `d376ddf2` | Do-10-Satz widersprüchlich; Abschnitt 1 („Gelesen“) unvollständig; `select`-Satz (jq); B2-Aussage zu `CONVERGENCE_TIMER_WAS_ENABLED` | `7397d16c` (12:37:57 CET) |
| 4 | `7397d16c` | zwei nicht gemessene Uhrzeiten im Do-10-Satz; Kommentare erneut lesen (Text vor Kommentaren); B3-Aussage zum Introspektionsblock ohne Zeilenbeleg | `50bd8023` (12:40:10 CET) |
| 5 | `50bd8023` | Zahlen in B2 (48 und 13), `CONVERGENCE_TIMER_WAS_ACTIVE`, „dritten“ statt vierten Lauf, „Zwei Proben“ statt einer, nicht gelesene Schritte in B3, Beleg für das `fi` bei 11237 | `2b758cd0` (12:45:38 CET, zusammen mit diesem Abschnitt) |
| 6 | `2b758cd0` | Do-10-Rundenzählung verkehrt; unbegrenzter `git log` hat eine Ausgabedatei unter `/root/.claude/.../tool-results/` erzeugt (nicht geöffnet, jetzt Punkt 8 in Abschnitt 0); drei falsche Sätze zu `171f54bd`, zum Takt und zu `2b758cd0`; Lesezeitpunkt nach `c53944e4` unbelegt | `b2187929` (12:48:42 CET) |
| 7 | `b2187929` | Muster-Entstehung in Abschnitt 3 falsch dargestellt (nur P1 vor der Suche); „kein Netz“ falsch (`gh issue view`); zitierter Befehl `grep -n ... ask` nicht so ausgeführt; B2 „vier Leser“ gegen fünf Zeilen, Quellenzeile E-0094:999 statt :1048; E-0006:20 statt :22; systematische Prüfung von Zitaten, Befehlen und Zahlen (E-0003:23 war :22) | `b388c24f` (12:51:20 CET) |
| 8 | `b388c24f` | falsches Blockende 10474 (richtig `fi` 10495); Hilfetext zu `--yes` bei `reset-sign-in` falsch dargestellt; Gruppen von I-0395 unbelegt; C022-eigener Bool-Leser 769 in B2 fehlte; Negativaussage zu Frageschleifen ohne Suche (6 `while true`-Stellen); Methode zu B-INT-Zeilen überzeichnet; `confirm_flag`-Zeilen mit falschem Nein-Text; B7-, B3- und Abschnitt-7-Formulierungen | `acbdc7ec` (12:57:54 CET) |
| 9 | `acbdc7ec` | Negativaussage zu `until`-Treffern falsch (Code in 1779, 7121, 9505); B2-Aussage „Enter schaltet aus“ über den Beleg hinaus, Zuordnung von Zeile 942 unbelegt; B4-Negativaussagen zu Gruppen und `-y` ohne Suche; B6 einzeiliges `if ... fi` nicht geprüft | `8f7b2a32` (13:00:46 CET) |
| 10 | `8f7b2a32` | B2: „Vorschau 9562“ und „geschrieben wird erst nach 9581“ gingen über den Beleg hinaus (beide Formulierungen stammen aus dem Advisor-Vorschlag der Runde 9); behoben nach Lesen von 9555-9582: 9562 ist die Anzeige der aktuellen Konfiguration, im Aufrufer vor 9581 kein Schreibbefehl | `a780e67c` (13:03:31 CET) |
| 11 | `a780e67c` | B2: „davor nur Ausgaben und der Zweig No change“ ungenau (9566-9567 sind die Fragen); „vor 9581 wird nichts geschrieben“ nur für den Aufrufer belegt, `prompt_dns_upstream` ab 736 nicht gelesen | `42cf674b` (13:05:23 CET) |
| 12 | `42cf674b` | keine Befunde im geprüften Umfang (die beiden Ersetzungen aus Runde 11, Abschnitt 9) | – |

**Basis (AG-WF-001, Do 4).** Beim Start `origin/current_dev` 68c3a518. Nach der Fortsetzung zwischen 12:32 und 12:35 CET wieder 68c3a518 (`git fetch -q origin current_dev && git rev-parse --short origin/current_dev`), also kein Rebase nötig. Die Prüfung unmittelbar vor dem letzten Commit steht am Ende dieses Abschnitts.

**Lesedurchgänge der Governance-Dateien (AG-WF-035).**
- Stufe 1 (vor 09:12 CET): `AGENTS.md` vollständig, in drei Abschnitten.
- Nach der ersten Fortsetzung: `AGENTS.md` erneut vollständig, begonnen im selben Aufrufblock wie `c53944e4`, abgeschlossen vor der ersten S2-Suche (vor 09:15:11 CET).
- Nach der zweiten Fortsetzung (zwischen 12:32 und 12:35 CET): `AGENTS.md` ein drittes Mal vollständig (Blob `61c6f13`, gleich `origin/current_dev`), dazu `.github/AGENTS.md` und `CLAUDE.md` (beide ein Satz, byte-gleich). Ob die zweite Fortsetzung eine Kontextkompaktierung war, habe ich nicht festgestellt.

**Commit-Takt (Do 8, AG-GH-013).** Alle Commits des Branches ab Start (CET): `cc9263f2` 09:08:16 (Koordinator-Marker), `c53944e4` 09:12:16 (mein Marker mit Task-ID), `16c37f31` 09:12:28 (Koordinator-Marker mit meiner ID), `70a32d3b` 09:15:11, `a92c93ed` 09:25:48, `433abb86` 09:33:36, `171f54bd` 12:32:19, `d376ddf2` 12:35:52, `7397d16c` 12:37:57, `50bd8023` 12:40:10, `2b758cd0` 12:45:38, `b2187929` 12:48:42, `b388c24f` 12:51:20, `acbdc7ec` 12:57:54, `8f7b2a32` 13:00:46, `a780e67c` 13:03:31; `42cf674b` 13:05:23 und dieser Commit (Zeit im `git log` des Abschlussberichts). Lücke: Zwischen 09:33:36 und 12:32:19 CET liegt kein Commit. Die Arbeit nach 09:33 bis zum Abbruch durch das API-Limit (Zeitpunkt des Abbruchs nicht gemessen) lag länger als 15 Minuten ungesichert; ich habe sie nach der Fortsetzung als erste Handlung gesichert. Ein Push ist nicht freigegeben, alle Commits liegen nur lokal (AG-WF-026: der Worktree bleibt bis zur geprüften Übernahme durch den Koordinator bestehen).

**Lücke bei der Checkliste.** Die Fortsetzungsnachricht des Koordinators enthielt die Checkliste nicht wörtlich (AG-WF-035/Checkliste: jede Fortsetzung). Ich habe weitergearbeitet, weil die wörtliche Fassung aus der Stufe-2-Freigabe vorliegt und die Nachricht die Regeln als unverändert bezeichnete.

**Prüfumfang des Advisors.** Runden 1 bis 8: Abschnitte 0 bis 9 als Fließtext vollständig gegen den Verlauf; ab Runde 9 jeweils der Diff seit der Vorrunde und Abschnitt 9. Die 531 Zeilen der Tabelle in Abschnitt 4 nach Kategorien geprüft, nicht jede Zeile einzeln; die 398 Begründungen in `s1-zuordnung.tsv` nicht einzeln, nur über die mechanische Abdeckungsprüfung (Abschnitt 2); `s2-stellen.txt` über `cmp` gegen den dokumentierten Befehl (Abschnitt 3).

**Basis zum Schluss (Do 4).** `origin/current_dev` = 68c3a518 um 13:07:22 CET; gleich der Startbasis 68c3a518, kein Rebase nötig.
