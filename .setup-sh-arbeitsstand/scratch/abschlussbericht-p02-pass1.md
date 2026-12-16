# Abschlussbericht P02 Pass 1 (nach AG-WF-041; Advisor-Gate Runde 15 im sechsten Durchgang ohne Befund, E-0049 R15-5)

## Context read
- Auftrag `maintainer-documents/setup.sh/Lancache-NG_setup.sh_Entwicklungsauftrag_2026-12-04_v2.md` (P00–P14; §4.1–4.3, §5, §13).
- AGENTS.md (origin/current_dev 37921576, 245 Zeilen, 224 Regeln, sha256 6e392055…) nach jeder Compaction vollständig,
  zuletzt 2026-12-05 vor 10:00:47 CET; CLAUDE.md, .github/AGENTS.md (nur Verweise); .github/agent-dispatch-checklist.md
  per `cmp` gleich der Sitzungskopie.
- baseline/setup.sh = origin/current_dev:setup.sh, blob 42d7557843df1c7caa97d4917dd9741d6a77536d, 11438 Zeilen
  (2026-12-05 09:57:08 CET nach `git fetch` im Main-Checkout gegen origin/current_dev 37921576 bestätigt, E-0049).
- GNU Bash Manual 5.3 (`raw/gnu-bash-manual-5.3.txt`): 3.1.2, 3.5 (3.5.1–3.5.9), 3.6, 3.7.1, 6.1, 6.7.
- ShellCheck-Wiki (lokal per curl, Kopien unter `raw/extern/`): SC1010, SC1064, SC1072, SC1073, SC2005, SC2013, SC2015,
  SC2016, SC2034, SC2086, SC2088, SC2155, SC2259, SC2261, Directive.
- shfmt-AST (`shfmt -ln bash --to-json`), build-tools-Image ghcr.io/wiki-mod/lancache-ng/build-tools@sha256:ecb6f8ea….
- Repo-Konsumenten lesend (Pass-2-Vorbereitung): .github/scripts/ci.sh, ci.bats, .github/yaml/build-manifest.yml,
  docs/combined-release-and-checklist.md, README.md, deploy/prod/docker-compose.yml, services/ui/.../domains.html,
  services/lancache-ng/src/lancache-ng.rs (nur Fundstellen), .gitattributes, .gitignore. Tabu: maintainer-documents/rust_mono_api.

## Changed scope
- Nur Scratch (`/opt/lancache_ng/scratch/setup.sh`, eigenes Git): inventory.tsv, 01-work-status.md, evidence/E-0003…E-0049,
  evidence/raw/* (Prüfskripte, Ausgaben, Proben, Wiki-Kopien), maintainer_fragenliste.html, dieser Bericht
  (abschlussbericht-p02-pass1.md), pass2-arbeitsstand/ (Arbeitsstand Pass 2, kein Nachweis). Produktcode und Repo
  unverändert (vor P08 verboten).
- Nach außen veröffentlicht: maintainer_fragenliste als privates Artefakt
  https://claude.ai/artifact/Bwtm4iiCHVVtd2WEZ4RQ4u, in dieser Runde die Versionen 4 bis 6 (F-002 bis F-005).
- Memory der Agentenumgebung (/root/.claude/projects/-opt-lancache-ng/memory/), am 2026-12-05 zwischen 07:23 und 07:42 CET geändert:
  root-dir-taboo.md, questions-not-interruptions.md, maintainer-setup-sh-knowledge.md, MEMORY.md.
- Arbeitsablage `.arbeit/` (git-exclude), nicht Teil der Nachweise.

## Deliberate exclusions
- Keine Änderung an setup.sh oder anderen Repo-Dateien (P08-Gate). Kein Issue (F-001). Rust-Monolith-Auftrag tabu.
- Pass-2-Felder (callers, effect_transitive, capability, equiv_group, owner_candidate, disposition) bewusst leer.

## Validation
- Sechs-Skripte-Lauf (`raw/e0049-r15-lauf-head.out`): p1check, cmpclosure, cmpcalls, cmpstate, cmpeffects, e0047-belege,
  e0049-formen auf a69b0b7 (2026-12-05 09:21:51–09:29:39 CET), je rc 0, Ausgaben per `cmp` gegen die committeten
  Belege: alle sieben gleich, stderr je 0 Zeilen.
- Negativkontrolle Volllauf (parallele Fassung, ohne Filter) auf a69b0b7, 09:21:51–09:36:37 CET, rc 0: 106 WIE-ERWARTET,
  1 GRENZE-BELEGT (n12b), 0 ABWEICHUNG, byte-gleich zur sequenziellen Referenz `raw/e0047-negcontrol.out`.
- Wirksame Eingaben der Prüfskripte bestimmt (`raw/e0049-r15-4-eingaben.out`) und seit a69b0b7 unverändert.
- Wort-Probe 59/59 Host und build-tools (byte-gleich), Gegenprobe rc 1 (2 bzw. 3 ABWEICHUNG); fd-Probe; $?-Probe.
- `bash -n`, `shellcheck -x --severity=warning` (Host 0.11.0 und build-tools) rc 0 auf db2e586 (`raw/e0049-r15-prechecks.out`);
  die Skripte sind seitdem unverändert (`raw/e0049-r15-4-eingaben.out` Schritt 6).
- `git diff --check 6a899d0 HEAD` auf 1c3d09e (2026-12-05 10:00:47 CET, rc 2 = Treffer): nur die zehn Rohbelege der
  Ausnahmetabelle (R13-6, R14-E) mit denselben Anzahlen, per `cmp` gleich dem Vorlauf (E-0049, Läufe und Hashes).
- Hashtabellen mechanisch geprüft (`raw/e0049-r15-hashpruefung.out`): `sha256sum -c`, Zählschritte gegen Sollwert,
  Vollständigkeit in beide Richtungen gegen `git diff --name-only 926a57f HEAD -- evidence/raw inventory.tsv`,
  Gegenproben (Tabellenkopie mit vertauschter Zeile, falscher Sollwert) jeweils erkannt.
- Nicht ausgeführt: Lauf auf Runner-Infrastruktur (kein Zugriff vorgesehen); reale Ausführung von setup.sh (P02 ist Lesen).

## Documentation
- AG-DOC-001: Pass 1 ändert keine Produktdoku; Drift zwischen Doku und setup.sh wird in Pass 2 (12-compatibility) erfasst
  (130 Doku-Fundstellen mit Befehlsformen gesammelt).

## Risks and open work
- Grenzen der Prüfungen: n12b (Z1 prüft Klasse je Element); stdin von Kindprozessen (Pass 2); async abhängig vom Aufrufer;
  dynamische Dateipfade; `$'…'` mit NUL/Nicht-ASCII und `$"…"` ergeben null (Baseline 0); Operandenzahl bei Brace/Pfad/
  Word Splitting in Z1; Über-Approximation von Brace/Glob außerhalb der Feldwörter (360 Wörter, nur gezählt).
- Pass 2 offen inkl. Prüfpunkt (4) CI-Verwebung (Kandidat list-prompts) und is_valid_ipv6 ohne Aufrufer.
- Offene Maintainer-Entscheidungen nach AG-WF-025 (maintainer_fragenliste, https://claude.ai/artifact/Bwtm4iiCHVVtd2WEZ4RQ4u):
  F-002 [AG-INT-002] mit Verweis aus [AG-WF-019], F-003 [AG-VAL-036], F-004 [AG-VAL-003], F-005 [AG-VAL-006]. Die
  früheren Bewertungen „kein Vorschlag nötig“ (E-0049 R12-3, R13-5, Runde 13/14) widersprachen AG-WF-025 und sind als
  ÜBERHOLT markiert. AGENTS.md bleibt bis zur Entscheidung unverändert (AG-WF-016).

## Abweichungen und Vorfälle (AG-REL-001, AG-WF-026)
- Fremde Sprachen/Werkzeuge: python3 (2× plus ein versehentlicher leerer Aufruf `python3 -`, TaskStop b4nuii0fv), perl,
  `sed -i` (4×, Commit 4cabb81), docker run/pull/imagetools, curl (Wiki-Seiten); BusyBox `diff` (Host-diff ist ein Link
  auf /bin/busybox) und GNU patch 2.8.1 (ein verworfener Diff-Versuch für die Probenkopien, Rekonstruktion per patch).
- Abhängiger Schritt auf ungeprüftem Zustand (dreimal: 4cabb81, 3df8eb1, Diff-Neuerzeugung der Probenkopien lief nicht,
  Folgeschritte prüften die alte Datei). Meine Aussage an den Maintainer, BusyBox-diff habe `--suppress-blank-empty`
  stillschweigend übergangen, war falsch (die Option lehnt BusyBox mit rc 1 ab; sie wurde nie übergeben); richtiggestellt.
  Arbeitsschritt 5 erweitert, Vorschlag F-002 (E-0049 R15-2).
- TaskStops: bwe481kwc, bqqw7amss, bu23g02bb, baibsv2fx, b4nuii0fv.
- AG-WF-042: Ausgaben überschrieben bzw. gelöscht ohne vorherigen Commit (Runde 10, negcontrol.out mehrfach), nicht heilbar.
- Dateien unter `/` angelegt (/inpclass, /p1h.sh, /invraw; leere Variablen); inzwischen nicht mehr vorhanden.
- Arbeitsdateien zunächst im Harness-Scratchpad /tmp/claude-0 statt in der Projekt-Scratchablage (§4.1); seit 2026-12-05 07:23 CET `.arbeit/`.
- Commit 3df8eb1 trotz `git diff --cached --check` rc 2 (Leerzeile am Ende des Hashbelegs): Commit mit `;` statt `&&`
  an den Check gehängt; behoben in cc05eeb (Ursache im Prüfskript, Beleg neu erzeugt), eingetragen in E-0049.
- Advisor-Gates: Runden 1–15 (Befunde je Runde in E-0047/E-0048/E-0049); Runde 15 in sechs Durchgängen (Läufe auf
  HEAD, wirksame Eingaben, Hashprüfung mit Sollwerten und Gegenproben, AG-WF-025-Vorschläge F-002 bis F-005); der sechste
  Durchgang auf 1c3d09e blieb ohne Befund (E-0049 R15-5).
- Nicht ins Scratch-Git übernommen (Endleerraum = leeres letztes TSV-Feld; in Pass 2 mit belegtem Befehl neu erzeugt,
  bis dahin in `.arbeit/`): pass2-callers-roh.tsv, pass2-ask-checked.tsv, pass2-erreichbarkeit.tsv. Ihre Ergebnisse
  stehen in pass2-arbeitsstand/pass2-vorbereitung.md und klartext-befehle-entwurf.md.

## Follow-up
- P02 Pass 2 (Reihenfolge in 01-work-status), danach P03–P08.
- Entscheidungen F-002 bis F-005 durch den Maintainer; bei Zustimmung Änderung von AGENTS.md als eigener, freizugebender
  Schritt (AG-WF-016, AG-CI-020 Tracking für Governance-Änderungen).
