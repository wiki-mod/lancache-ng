# Audit-Anleitung setup.sh: Stil und Ownership (Entwurf, Auftrag §7.6, S01–S14)

Stand: 2026-12-16. **Entwurf im Scratch.** Wohin die Anleitung im Repository kommt, ist der D15-Punkt (§17, §18). Das braucht eine Freigabe und kommt mit P08. Bis dahin ist diese Datei die Arbeitsfassung für P09–P12.

Zweck (§7.6 letzter Absatz): Ein anderer Agent soll mit dieser Anleitung allein den Stil von setup.sh prüfen und eine Abweichung objektiv feststellen können. Dazu gibt es je Prüfpunkt:
- Frage,
- Positiv- und Negativkriterien,
- Beispiel aus dem Referenzstand,
- Prüfmethode als Befehl,
- Abdeckung,
- Abnahmebedingung.

Grundlagen:
- Auftrag §7.1–§7.6, §10.2.
- AGENTS.md: AG-CODE-011, AG-CODE-012, AG-CODE-013, AG-VAL-007, AG-VAL-029, AG-VAL-030, AG-VAL-032.
- docs/policy/naming-conventions-policy.md Z. 167–190 und CONTRIBUTING.md Z. 138–145.
- `.github/scripts/ci.sh` mit den Prüfungen `comments`, `shell-guards`, `shellcheck`, `language-policy`.
- Befunde E-0117 (keine Shell-Stil-Howto-Audit-Datei vorhanden, belegter Negativbefund) und E-0118 (Referenzkandidat).

## 0 Begriffe und Variablen

| Name | Bedeutung |
| --- | --- |
| `REF` | Stilreferenz, Commit `8452d6493a10e980b22410cad7b7d40660ae418b`, setup.sh-Blob `0277c046` (E-0118 §2). **Arbeitsreferenz bis zur Maintainerentscheidung F-015**. Fällt die Entscheidung anders aus, werden REF und die Beispielzeilen ersetzt; die Kriterien bleiben. |
| `CAND` | Zu prüfender Stand (Commit). Geprüft wird immer der Blob, nicht der Arbeitsbaum: `git show "$CAND:setup.sh" > cand.sh`. |
| Inventar | Eine Zeile je Funktion bzw. Top-Level-Block mit den Spalten `id kind line_from line_to symbol parent behavior inputs outputs calls vars_read vars_written locals effects_direct evidence p1_status callers effect_transitive capability equiv_group owner_candidate suspicion finding disposition status notes` (26, tabgetrennt). |
| Befund | Abweichung mit Zeile, Kriterium und Beleg. Jeder Befund bekommt eine ID und landet in der Nachweisablage (S14). |

Regeln für jeden Prüflauf:
1. Erst denken: Was ist die Fähigkeit, welche Synonyme gibt es? Dann suchen, dann bewerten (AG-CODE-011).
2. Jeder Befehl wird mit Ausgabe abgelegt. Eine Aussage ohne abgelegten Befehl gilt als nicht geprüft.
3. Proben laufen in einem Wegwerf-Container mit `--rm --network none` (build-tools-Image, bash vorhanden), nie auf dem Host.

## S01 Welche Revision ist Stilreferenz?

- **Positiv:**
  - Die Referenz ist ein Commit mit Blob-Hash.
  - Die Herkunft ist belegt, also PR und der Merge auf current_dev.
  - Die Auswahl ist begründet: §7.1 „bewusst etablierter Stil“, nicht einfach die älteste Datei.
  - Die Maintainerentscheidung ist mit Datum vermerkt.
- **Negativ:**
  - Die Referenz ist „aktueller Stand“ oder „wie bisher“ ohne Hash.
  - Mehrere Referenzen werden je nach Merkmal gemischt.
  - Die Entscheidung fehlt.
- **Beispiel:** E-0118 §2, mit Commit, Blob, Merge #1951 und den Gründen.
- **Methode:**
  ```bash
  git cat-file -t "$REF" && git rev-parse "$REF:setup.sh"
  git merge-base --is-ancestor "$REF" origin/current_dev; echo "ancestor=$?"
  ```
- **Abdeckung:** genau eine Referenz.
- **Abnahme:**
  - Der Blob-Hash stimmt mit dem Nachweis überein.
  - Die Entscheidung ist in der Fragenliste oder im PR dokumentiert.

## S02 Dateiaufbau

- **Positiv:** Die Reihenfolge der Abschnitte entspricht der Referenz:
  1. Kopf (Shebang, AG-HDR-Zeilen, Datei-What/Why/From; REF Z. 1–6).
  2. Bash-Guard.
  3. Strikte Semantik und Locale.
  4. Zentrale Werte (Units, Repo-URL, Paketgruppen).
  5. Farben und Ausgabefunktionen (REF Z. 74–92).
  6. Dialoge.
  7. Hilfsfunktionen.
  8. Befehlsfunktionen `cmd_*`.
  9. Dispatcher am Dateiende (REF Z. 7742–7757), danach der Installationsablauf.

  Neue Abschnitte dürfen nur mit Beleg dazukommen. Gewollte Folgeänderungen sind in E-0118 §4 aufgeführt (Guard `7883caff`, umask `d5499ba1`).
- **Negativ:**
  - Eine Funktion wird definiert, nachdem der Top-Level-Ablauf begonnen hat, ohne dass sie dafür gebraucht wird.
  - Ein zentraler Wert steht mitten in der Datei.
  - Es gibt einen zweiten Dispatcher.
  - Ein Abschnitt hat keinen What-Block.
- **Methode:** Funktionsreihenfolge und Abschnittsköpfe beider Stände erfassen und vergleichen:
  ```bash
  grep -n -E '^[a-z_][a-z0-9_]*\(\) *\{' ref.sh  | cut -d'(' -f1 > ref.fn
  grep -n -E '^[a-z_][a-z0-9_]*\(\) *\{' cand.sh | cut -d'(' -f1 > cand.fn
  diff <(cut -d: -f2 ref.fn) <(cut -d: -f2 cand.fn)
  grep -n -E '^(set |umask |LANG=|readonly |[A-Z_]+=|case |if |while |for )' cand.sh   # Top-Level-Anweisungen
  ```
- **Abdeckung:** alle Top-Level-Zeilen. Gemessen (E-0121): REF 304 Definitionen in Spalte 0 und 307 insgesamt, 68c3a518 419/422. Die eingerückten sind die inneren Trap-Funktionen `backup_cleanup`, `restore_cleanup` und `logbundle_cleanup`. 68c3a518 hat 343 nicht eingerückte Anweisungszeilen nach dem Dispatcher (E-0118 §4).
- **Abnahme:** Jede Abweichung im Diff ist entweder belegt gewollt oder ein Befund.

## S03 Globale Deklarationen

- **Positiv:**
  - Globale Werte sind in GROSSBUCHSTABEN geschrieben und stehen am Kopf oder in genau einer Ladefunktion. Ein Beispiel ist `load_script_dir_sot` auf 68c3a518 Z. 10333.
  - Jede globale Variable wird vor dem ersten Lesen gesetzt.
  - In Funktionen ist jede Variable `local` oder ein bewusst globaler Zustand in GROSSBUCHSTABEN.
- **Negativ:**
  - Eine kleingeschriebene Zuweisung in einer Funktion ohne `local` (Variable leckt in den globalen Scope; Issue #940).
  - Eine globale Variable wird gelesen, die auf einem Pfad nie gesetzt wird. Das bricht unter `set -u`.
  - Zwei Stellen initialisieren dieselbe globale Variable.
- **Beispiel (REF):** `ask_checked` (Z. 158) deklariert alle Variablen als `local`, auch den Nameref `local -n _ask_checked_ref`.
- **Methode:**
  - ShellCheck `--enable=all` (SC2034, SC2154 und SC2153).
  - Je Funktion: Inventarspalten `vars_written` gegen `locals`.
  - Jede Funktion, bei der eine kleingeschriebene Variable in `vars_written` und nicht in `locals` steht, ist ein Befund-Kandidat.
- **Abdeckung:** alle Funktionen des Inventars.
- **Abnahme:** keine Kandidaten ohne Bewertung.

## S04 Konstanten und SOT-Werte

- **Positiv:**
  - Ein Wert, den die SOT kennt, wird über einen ihrer Leser gelesen (`lancache_sot_value`, `prod_env_default`, `env_or_sot_default`). Beispiel: 68c3a518 Z. 1789 `want=$(lancache_sot_value docker_userland_proxy runtime)`.
  - Je Wert gibt es genau einen SOT-Key und einen Owner, und alle Verbraucher sind bekannt.
- **Negativ:** Ein SOT-Wert steht als Literal in setup.sh, etwa ein Containername, ein Port, ein Pfad oder ein Profilname. Der Wert stimmt dann nur zufällig überein.
- **Methode:**
  ```bash
  grep -o -E 'lancache_sot_value [a-z_]+ [a-z_]+|prod_env_default [A-Z_]+' cand.sh | sort | uniq -c
  ```
  Danach je Wert aus `sot.yml` (Spalte Wert) prüfen, ob er als Literal in cand.sh vorkommt, mit `grep -n -F -- "<wert>" cand.sh`. Jeder Treffer außerhalb eines Kommentars wird bewertet.
- **Abdeckung:** alle Keys, die setup.sh liest, und alle Literale aus Ports, Pfaden und Namen.
- **Abnahme:** Jeder Literal-Treffer ist entweder kein SOT-Wert oder steht mit Begründung als Ausnahme in S12.

## S05 Funktionsnamen und Scope

- **Positiv:**
  - Namen in snake_case (Naming-Policy Z. 167–190). Befehle heißen `cmd_<befehl>`.
  - Konstanten und Umgebungsvariablen in SCREAMING_SNAKE_CASE.
  - Keine Schlüsselwortform `function name`. In REF kommt `function` nur in awk-Programmen vor (Z. 2781, 3615).
- **Negativ:**
  - camelCase.
  - Das Schlüsselwort `function`.
  - Ein Name, der etwas anderes beschreibt, als die Funktion tut (Verhalten laut Inventar `behavior`).
  - Zwei Namen für dieselbe Fähigkeit. Das ist auch ein S10-Befund.
- **Methode:**
  ```bash
  grep -n -E '^\s*[A-Za-z_][A-Za-z0-9_]*\(\) *\{' cand.sh | sed -E 's/\(\).*//' | grep -E '[A-Z]'
  grep -n -E '^\s*function [A-Za-z_]' cand.sh
  ```
  Hinweis: Die Prüfung schneidet nach dem Namen ab. Ohne diesen Schnitt melden Einzeiler wie `print_ok() { … ${GREEN} … }` Scheintreffer.
- **Abdeckung:** alle Funktionsdefinitionen.
- **Abnahme:**
  - Beide Befehle ergeben 0 Treffer, bis auf awk-Programme. In REF und 68c3a518 trifft das zu (E-0121).
  - Jede Funktion hat ein bewertetes `behavior`.

## S06 Funktionskörper und Syntax

- **Positiv:**
  - Vier Leerzeichen Einzug. Tabs und andere Einzüge kommen nur in Heredocs vor.
  - Tests mit `[[ ]]`. `[ ]` steht nur im Bash-Guard und in `sh -c`- oder Container-Skripten.
  - `$(…)` statt Backticks.
  - `printf` statt `echo -e`.
  - Fehler werden ausdrücklich behandelt (`|| die "… (exit $?)"`). Siehe J-44: errexit wird nicht als Fehlerbehandlung vorausgesetzt.
- **Negativ:**
  - `echo -e`, Backticks als Befehlssubstitution, `[ ]` in Bash-Code.
  - Ein fehlbarer Aufruf ohne Behandlung in einem Kontext, in dem errexit nicht greift (SC2310, SC2311, SC2312).
  - `$?` nach `if` (AG-VAL-029).
  - Pipes, die an SIGPIPE sterben können (AG-VAL-030, AG-VAL-032).
- **Beispiel (REF):** `list_has_line` (Z. 97 ff.) mit `local`, `[[ ]]`, `IFS= read -r` und explizitem `return 0`.
- **Methode:**
  ```bash
  bash -n cand.sh
  shellcheck --norc -x --enable=all --severity=style cand.sh
  bash .github/scripts/ci.sh check shell-guards
  ```
  Dazu für Einzug und Tests die Heredoc-Prüfung aus E-0118 §4: Eine abweichende Zeile muss innerhalb eines Heredocs liegen.
- **Gemessen (E-0121):** In REF und in 68c3a518 je 0 `echo -e`. Backticks gibt es in beiden nur in Kommentaren (REF 3025/3290, 68c3a518 4158/4493).
- **Abdeckung:** jede Zeile.
- **Abnahme:**
  - ShellCheck meldet 0 Befunde ohne jede Unterdrückung (Goal).
  - `shell-guards` ist sauber.
  - Jede Einzugsabweichung liegt in einem Heredoc.

## S07 Kommentare What/Why/From

- **Positiv:**
  - Jede Funktion und jeder Top-Level-Block hat einen Block aus `# What:`, `# Why:` und, wo eine Herkunft existiert, `# From: Issue #N | PR #M`.
  - Jede Kommentarzeile ist höchstens 60 Zeichen lang, Einzug eingerechnet.
  - `#N` steht nur in `From:`.
  - Der Inhalt stimmt mit dem Code überein (AG-CODE-012).
- **Negativ:**
  - Der Block fehlt.
  - What beschreibt etwas anderes als der Code.
  - Why wiederholt nur What.
  - Chronik-Text („früher“, „jetzt“, „fixed in“).
  - Veraltete Zeilenverweise.
  - Der Block hat mehr als drei Zeilen.
- **Erlaubte Gruppenblöcke** (E-0118 §2):
  - Die Ausgabefunktionen `print_*` und `die` teilen sich einen Block (REF Z. 84–92).
  - Inhalte von Heredocs zählen nicht als setup.sh-Funktionen.
- **Beispiel (REF):** Z. 4–6 (Datei) und Z. 141–143 (`ask`: „reads from /dev/tty, not stdin“ / „curl … | bash occupies stdin“).
- **Methode:**
  ```bash
  bash .github/scripts/ci.sh check comments
  ```
  Dazu je Funktion manuell: Stimmt What mit Inventarspalte `behavior` überein? Stimmt die From-Referenz mit der Herkunft laut `git log -S` überein?
- **Gemessen (E-0121):** REF hat 577 What-Zeilen, 68c3a518 hat 943.
- **Abdeckung:** alle Blöcke.
- **Abnahme:**
  - `comments` ist sauber.
  - Jede Funktion ohne eigenen Block ist als Gruppen- oder Heredoc-Fall belegt.
  - Jede inhaltliche Abweichung ist ein Befund.

## S08 Ausgabe und Dialog nur über die kanonischen Owner

- **Positiv:**
  - Meldungen laufen nur über `print_step`, `print_ok`, `print_warn`, `print_error`, `print_skip` und `die`.
  - Rahmen und Abschlussbanner laufen über `print_title_box` und `print_result_banner` (68c3a518 Z. 118–138, seit PR #2017).
  - Jede andere formatierte Ausgabe mit Farbvariablen gehört zu einem dieser Owner, oder sie ist als eigene Fähigkeit mit einem Owner belegt.
  - Terminaleingaben laufen nur über `ask`, `ask_checked`, `ask_list`, `confirm` und `confirm_flag`.
  - Es gibt eine einzige interaktive Lesestelle aus dem Terminal (68c3a518 Z. 252 `read -r REPLY <&"$tty_fd"`).
  - Die Terminalerkennung hat einen Owner (`terminal_available`).
  - Farben stehen nur im Kanal, der ein Terminal ist (§7.1). Offen ist BF-017: Die Farbentscheidung prüft nur stdout.
- **Negativ:**
  - Eigenes `printf` mit Farbcodes außerhalb der Owner. Auf 68c3a518 sind das 23 Zeilen, Kandidaten für P02–P04 (E-0121 Befund 2). Darunter baut 5020 `print_step` auf stderr nach, und 4968 baut `print_error` in einem Heredoc nach.
  - Ein zweites `read` von `/dev/tty`.
  - `read -p` oder `select`.
  - Eine eigene Ja/Nein-Schleife.
  - Escape-Sequenzen in umgeleitetem stderr.
- **Methode:**
  ```bash
  grep -n -E '\bread\b[^|]*(/dev/tty|tty_fd)' cand.sh     # Lesen vom Terminal: genau eine Stelle
  grep -n -E '\bread\b[^|]* -p |^\s*select ' cand.sh       # muss leer sein
  grep -n -E '\\033|\$'"'"'\\e|\$\{(BOLD|RED|GREEN|YELLOW|CYAN|RESET)\}' cand.sh   # Farbcodes außerhalb der Owner
  grep -n -E '/dev/tty|-t [012]' cand.sh                    # Terminalerkennung
  ```
  Probe für Farben: Ausgabe mit `-t` und `2>datei` prüfen (Verfahren wie BF-017, E-0118 §4a).
- **Gemessen (E-0121):**
  - Lesen vom Terminal: REF 151, 68c3a518 252.
  - Terminalerkennung auf 68c3a518 nur in 90 und 227–249.
  - Die erste Fassung mit `\bread\b` traf hunderte Fehlermeldungen und ist verworfen.
- **Abdeckung:** jede Lese-, Farb- und Terminalstelle.
- **Abnahme:**
  - Jede Lesestelle ist einem Owner zugeordnet oder liest nachweislich eine Datei oder Pipe.
  - Die Farbprobe liefert keine Escape-Sequenzen in einem Kanal ohne Terminal.

## S09 Dispatcher

- **Positiv:**
  - Ein Aliasblock bildet alte Schreibweisen auf Befehlsnamen ab (REF Z. 7742–7749).
  - Danach folgt genau ein `case` mit einem Zweig je Befehl (REF Z. 7757).
  - Vor dem Dispatcher läuft nur, was jeder Befehl braucht: SOT laden und Standardverzeichnis setzen (68c3a518 Z. 10333–10345). Das darf den Host nicht verändern.
  - `--help` und `help` ändern nichts (§10.2 letzter Punkt).
- **Negativ:**
  - Ein zweiter `case` über denselben Befehl (E-0116 §4a, F-014).
  - Zustandsänderung vor dem Dispatcher.
  - Ein Befehl ohne Hilfeeintrag oder ein Hilfeeintrag ohne Befehl.
- **Methode:**
  ```bash
  grep -n -E '^case "\$setup_command"' cand.sh
  ```
  Probe im Wegwerf-Container: Markerdatei anlegen, dann jeden Befehl mit `--help` aufrufen und danach `find / -xdev -newer /marker` laufen lassen. Erwartet sind nur Treffer in `/proc` oder `/tmp` des Laufs.
- **Abdeckung:** alle Befehle aus `print_command_help` und alle Aliase.
- **Abnahme:**
  - Es gibt genau einen Dispatcher-`case`, der Aliasblock zählt nicht.
  - Die Hilfeprobe zeigt keine Änderung.

## S10 Gleichartige Operationen zentralisiert (AG-CODE-011)

- **Positiv:**
  - Jede Fähigkeit (Inventarspalte `capability`) hat genau einen `owner_candidate` je `equiv_group`.
  - Äquivalenz wird nach Verhalten bewertet, nicht nach dem Namen.
  - Je Konsolidierung gibt es eine Vorher-Suche und eine Nachher-Suche mit Befehl und Treffern.
- **Negativ:**
  - Zwei Funktionen mit gleichem Verhalten unter verschiedenen Namen.
  - Ein Sonderfall, der eine Owner-Funktion nachbaut.
  - Eine Konsolidierung ohne Nachher-Suche.
  - Schichtweise Flicken (AG-CODE-011, Manöverkritik 2026-12-08).
- **Methode:** Je Fähigkeit zuerst Synonyme nennen (denken), dann suchen:
  ```bash
  grep -n -E '<synonym1>|<synonym2>' cand.sh
  ```
  Danach Verhalten vergleichen (bewerten) und das Ergebnis in `equiv_group` und `owner_candidate` eintragen. Die Beweislast liegt beim Getrenntbleiben.
- **Abdeckung:** alle Inventarzeilen.
- **Abnahme:** Keine `equiv_group` hat mehr als einen Owner. Jede getrennt gebliebene ähnliche Funktion hat eine schriftliche Begründung.

## S11 Lesende und verändernde Abläufe getrennt

- **Positiv:**
  - Jeder Befehl folgt der Reihenfolge prüfen → sichern → handeln (Design-Absicht, §10.2 Punkt 2).
  - Prüfungen verändern nichts.
  - Status-, Hilfe- und Introspection-Pfade haben in `effect_transitive` keinen schreibenden Effekt.
  - Docker-Neustarts und Paketupdates kommen nach allen vorab möglichen Prüfungen und werden eigens autorisiert (§10.2 Punkt 3).
- **Negativ:**
  - Eine Prüfung nach einer Zustandsänderung, obwohl sie vorher möglich wäre. Beispiele sind P-W4-1, P-W4-2 und P-W4-3 in E-0120.
  - Eine Meldung „nothing was changed“ nach einer Änderung.
- **Methode:**
  - Je Befehl die Aufrufkette mit `effects_direct` und `effect_transitive` in Ablaufreihenfolge auflisten und die erste schreibende Stelle markieren.
  - Jede Prüfung (`die`, `assert_*`) danach ist ein Kandidat.
  - Reale Negativkontrolle im Wegwerf-Container: Der Befehl scheitert gezielt an der letzten Prüfung. Danach Zustand vergleichen (Dateien, `readlink current`, Container, Units).
- **Abdeckung:** alle Befehle.
- **Abnahme:** Jeder Kandidat ist entweder als echte Abhängigkeit dokumentiert (§10.2 Punkt 2) oder ein Befund.

## S12 Ausnahmen

- **Positiv:**
  - Jede Abweichung von einem Kriterium dieser Anleitung hat eine ID `AX-<nr>`, die Regel, eine Begründung, eine Fundstelle und die Freigabe mit Datum und Ort.
- **Ausnahmeliste (Stand Entwurf):**

  | ID | Regel | Fundstelle | Begründung | Freigabe |
  | --- | --- | --- | --- | --- |
  | AX-001 | S06 Tests mit `[[ ]]` | 68c3a518 Z. 11 (Bash-Guard) | Die Zeile muss auch unter `sh` laufen, um „needs bash“ zu melden | offen, P08 |
- **Negativ:**
  - ShellCheck-Unterdrückung jeder Art: `# shellcheck disable=`, `source=/dev/null`, `.shellcheckrc`. Das Goal schließt sie aus; `ci.sh check shellcheck` meldet sie.
  - Eine Ausnahme ohne Freigabe.
  - Eine Ausnahme, die eine Regel dauerhaft aushebelt (AG-INT-002).
- **Methode:**
  ```bash
  grep -n -E 'shellcheck +(disable|source)=' cand.sh; ls .shellcheckrc 2>/dev/null
  ```
  Dazu einen Abgleich der Ausnahmeliste gegen die Befundliste.
- **Abnahme:**
  - 0 Unterdrückungen.
  - Jede Ausnahme in der Liste ist freigegeben.

## S13 Vollständigkeit

- **Positiv:**
  - Jede Zeile von cand.sh gehört zu genau einer Inventarzeile (`line_from` bis `line_to`). Das gilt auch für unveränderte Abschnitte.
  - Der geprüfte Blob-Hash ist vermerkt.
- **Negativ:**
  - Nur der Diff ist geprüft.
  - Zeilen fehlen oder sind doppelt erfasst.
  - Das Inventar gehört zu einem anderen Blob.
- **Methode:**
  ```bash
  python3 -I -c '
  import sys
  rows=[l.rstrip("\n").split("\t") for l in open(sys.argv[1],encoding="utf-8")][1:]
  n=sum(1 for _ in open(sys.argv[2],encoding="utf-8"))
  cov=[0]*(n+1)
  for r in rows:
      if r[5].strip() not in ("","-"):
          continue   # verschachtelt: zählt über die äußere Zeile
      if r[2].isdigit() and r[3].isdigit():
          for i in range(int(r[2]),int(r[3])+1): cov[i]+=1
  print("fehlend",[i for i in range(1,n+1) if cov[i]==0][:20],"doppelt",[i for i in range(1,n+1) if cov[i]>1][:20])
  ' inventory.tsv cand.sh
  ```
  Verschachtelte Zeilen (`parent` ≠ `-`) zählen nicht, sie liegen innerhalb ihrer äußeren Zeile. Gemessen (E-0121): inventory.tsv gegen 68c3a518 ergibt 11438 Zeilen, 456 genutzte Einträge, 0 fehlend, 0 doppelt.
- **Abnahme:**
  - Keine fehlenden Zeilen.
  - Keine doppelten Zeilen.
  - Der Hash im Bericht ist gleich `git rev-parse "$CAND:setup.sh"`.

## S14 Dauerhafte Dokumentation

- **Positiv:** Alle Nachweise liegen versioniert vor:
  - Befehle, Ausgaben, Inventar, Befunde, Ausnahmen.
  - Ab P08 über Branch und PR (F-001), vorher im Scratch-Git mit Sicherung.
  - Jeder Nachweis ist über Commit und Pfad wieder lesbar (Readback).
- **Negativ:**
  - Ergebnisse stehen nur im Chat oder im Arbeitsbaum.
  - Ein Nachweis verweist auf eine Datei, die es im genannten Commit nicht gibt.
- **Methode:** Je Nachweis `git show <commit>:<pfad> | head` und den Hash der Ausgabe mit dem Bericht vergleichen. Sicherung mit `scripts/sicherung.sh pruefen`, Ergebnis „gleich“.
- **Abnahme:** Jeder im Bericht genannte Nachweis lässt sich auslesen.

## Offene Punkte dieses Entwurfs

- **S01:** REF hängt an F-015. Beispiele mit REF-Zeilen müssen nach der Entscheidung gegebenenfalls ersetzt werden.
- **D15:** Zielort im Repository (eigene Datei unter `docs/policy/` oder Abschnitt in einer bestehenden Policy). Das klärt der P08-Freigabe-Eintrag.
- **S08:** BF-017 ist offen, Root Fix in P09.
- **S11:** P-W4-1 bis P-W4-3 und P-W3-1 bis P-W3-3 sind offen, Probe in P11.
- Die Befehle in S02, S05 und S08 sind Suchhilfen. Ihr Ergebnis wird je Treffer bewertet und nicht als Zahl abgenommen.
