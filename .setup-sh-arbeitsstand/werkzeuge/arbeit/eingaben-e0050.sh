#!/usr/bin/env bash
# Aufruf: bash .arbeit/eingaben-e0050.sh <Lauf-Commit>   (im Scratch-Wurzelverzeichnis; schreibt nach stdout)
# Welche Dateien unter dem Scratch-Verzeichnis lesen die Pruefskripte, und hat sich davon seit <Lauf-Commit> etwas geaendert?
# Gibt Treiber, jeden Befehl und sein Ergebnis aus. Methode wie raw/e0049-r15-4-eingaben.out, Lauf-Commit als Argument.
# rc 0: jeder Schritt im erlaubten Bereich (schritt.sh); rc 1: mindestens ein Schritt nicht; rc 2: Aufruf vor den Schritten.
set -u -o pipefail  # pipefail: ein Schritt mit Pipe meldet den rc jedes Glieds, nicht nur des letzten
# -r "0 1" steht nur an einzelnen grep-Befehlen (rc 1: keine Zeile); in einer Pipe meldet pipefail den rc des
# rechtesten fehlgeschlagenen Glieds, ein Filter mit rc 1 bei Fehler (uniq, paste, wc, tee) waere dort nicht erkennbar.
B=${1:?Lauf-Commit fehlt}
cd /opt/lancache_ng/scratch/setup.sh || exit 2
git rev-parse --verify -q "${B}^{commit}" >/dev/null || { echo "FEHLER: kein Commit: ${B}"; exit 2; }
R=evidence/raw
SK="${R}/p1check.sh ${R}/cmpclosure.sh ${R}/cmpcalls.sh ${R}/cmpstate.sh ${R}/cmpeffects.sh ${R}/e0047-belege.sh ${R}/e0049-formen.sh ${R}/e0050-gegenprobe.sh ${R}/e0047-negcontrol.sh ${R}/codetexte.sh ${R}/stdinquelle.sh ${R}/pruef-stderr.sh"
# shellcheck source=SCRIPTDIR/../evidence/raw/schritt.sh
source evidence/raw/schritt.sh || exit 2
# Kuerzt Ausgabezeilen auf 160 Zeichen (gekuerzte enden mit …); als Text im Schritt, damit das Protokoll den Befehl zeigt
kurz="awk '{ if (length(\$0) > 160) \$0 = substr(\$0, 1, 160) \"…\"; print }'"
kopf=$(git rev-parse --short HEAD) || { echo "FEHLER: git rev-parse HEAD"; exit 2; }
jetzt=$(TZ=Europe/Berlin date '+%Y-%m-%d %H:%M:%S %Z') || { echo "FEHLER: date"; exit 2; }
echo "HEAD ${kopf}, ${jetzt}" || exit 2
echo "Treiber (.arbeit/eingaben-e0050.sh), Lauf-Commit ${B}:" || exit 2
cat "$0" || exit 2
echo "Skripte: die neun vom Volllauf (.arbeit/lauf-e0050b.sh) ausgefuehrten (sechs Pruefskripte, e0049-formen, e0050-gegenprobe, Negativkontrolle) und die drei per source geladenen Helfer." || exit 2
# 1. Variablen, die aus dem Scratch-Argument ($1 bzw. D) gebildet werden
schritt -r "0 1" "grep -nE '^[^#]*\\b(D|INV|SRC|MAN|DEC)=' ${SK}"
# 2. jede Verwendung dieser Variablen mit Pfad (auch \"\$D\"/…, \${D}), ohne Kommentarzeilen
schritt -r "0 1" "grep -noE '\\\$\\{?(D|INV|SRC|MAN|DEC)(:-[^}]*)?\\}?\"?(/[^ \"'\\'');|]*)?' ${SK} >.arbeit/tmp/eingaben-2-treffer"
schritt -r "0 1" "grep -v ':[0-9]*:#' .arbeit/tmp/eingaben-2-treffer >.arbeit/tmp/eingaben-2-code"
schritt "awk -F: '{print \$3}' .arbeit/tmp/eingaben-2-code | sort | uniq -c"
# 2b. Stellen mit blossem "$D" (ohne Pfad): wohin wird das Scratch-Verzeichnis weitergereicht?
schritt -r "0 1" "grep -nE '\\\$\\{?D\\}?\"([^/]|\$)' ${SK} >.arbeit/tmp/eingaben-2b"
schritt "${kurz} .arbeit/tmp/eingaben-2b"
# 3. scratch-relative Pfade ohne Variable (evidence/, inventory, baseline, 01-work-status, 00-baseline, maintainer_fragenliste)
schritt -r "0 1" "grep -nE '^[^#]*(evidence/|inventory\\.tsv|baseline/|0[01]-|maintainer_fragenliste)' ${SK} >.arbeit/tmp/eingaben-3-treffer"
schritt -r "0 1" "grep -vE '\\\$\\{?(D|INV|SRC|MAN|DEC)\\}?\"?/' .arbeit/tmp/eingaben-3-treffer >.arbeit/tmp/eingaben-3-ohne-var"
schritt "${kurz} .arbeit/tmp/eingaben-3-ohne-var"
# 3b. breite Suche: Pfade ueber das eigene Skriptverzeichnis (BASH_SOURCE), Elternverzeichnis (..), E-Dateien, .md
schritt -r "0 1" "grep -nE 'BASH_SOURCE|\\.\\./|E-[0-9*]|\\.md' ${SK} >.arbeit/tmp/eingaben-3b-treffer"
schritt -r "0 1" "grep -vE '^[^:]+:[0-9]+:[[:space:]]*#' .arbeit/tmp/eingaben-3b-treffer >.arbeit/tmp/eingaben-3b-code"
schritt "${kurz} .arbeit/tmp/eingaben-3b-code"
# 4. absolute Pfade auf das Scratch-Verzeichnis
schritt -r "0 1" "grep -n '/opt/lancache_ng/scratch' ${SK}"
# 5. Dateien, die keines der Ziele aus 2. ist: 01-work-status.md, 00-baseline.md, maintainer_fragenliste.html
schritt -r "0 1" "grep -nE '01-work-status|00-baseline|fragenliste' ${SK}"
# 5b. alle Aenderungen seit dem Lauf (Arbeitsbaum eingeschlossen)
schritt "git diff --name-status ${B} --"
schritt "git status --short"
# 6. wirksame Eingaben seit dem Lauf unveraendert (inklusive der callers-Tabellen, die mk seit E-0050 kopiert)
schritt "git diff --stat ${B} -- inventory.tsv baseline ${R}/*.sh ${R}/a3b-decisions.tsv ${R}/gnu-bash-manual-5.3.txt ${R}/p2-dyn-kandidaten.tsv ${R}/p2-einstiege.tsv ${R}/p2-extern-stellen.txt ${R}/p2-grep-rest-klassen.tsv"
schritt -r "0 1" "git diff --quiet ${B} -- inventory.tsv baseline ${R}/*.sh ${R}/a3b-decisions.tsv ${R}/gnu-bash-manual-5.3.txt ${R}/p2-dyn-kandidaten.tsv ${R}/p2-einstiege.tsv ${R}/p2-extern-stellen.txt ${R}/p2-grep-rest-klassen.tsv"
# 6b. $R/*.sh in 6. umfasst mehr als die Pruefskripte: jede seit dem Lauf geaenderte oder neue .sh unter $R
#     mit den Pruefskripten, die ihren Namen enthalten (leer: keines liest oder startet sie)
schritt "{ git diff --name-only ${B} -- '${R}/*.sh' && git ls-files --others --exclude-standard -- '${R}/*.sh'; } | sort -u >.arbeit/tmp/eingaben-neu-sh"
#     grep -l: rc 1 (kein Leser) ist ein gueltiges Ergebnis, rc 2 bricht den Schritt ab
schritt "( while IFS= read -r f; do n=\${f##*/}; case \" ${SK} \" in *\" \$f \"*) s=ja;; *) s=nein;; esac; l=\$(grep -l -F -- \"\$n\" ${SK}); r=\$?; [[ \$r -le 1 ]] || exit \$r; l=\${l//\$'\\n'/ }; printf '%s in SK: %s, wird gelesen von: [%s]\\n' \"\$f\" \"\$s\" \"\$l\" || exit 2; done <.arbeit/tmp/eingaben-neu-sh )"
# 6c. Globs und Endungen in den Pfaden der Pruefskripte: ein Glob kann eine neue Datei ohne ihren Namen erfassen
#     (Treffer einordnen: E-*.md -> Schritt 7, raw/* als case-Muster -> Schritt 8); dazu .out- und .md-Ziele
schritt -r "0 1" "grep -nE '(evidence|raw|\\\$D|\\\$R|\\\$\\{D\\}|E-)[^ ;|]*[*?[]' ${SK} >.arbeit/tmp/eingaben-6c-glob-treffer"
schritt -r "0 1" "grep -vE '^[^:]+:[0-9]+:[[:space:]]*#' .arbeit/tmp/eingaben-6c-glob-treffer >.arbeit/tmp/eingaben-6c-glob-code"
schritt "${kurz} .arbeit/tmp/eingaben-6c-glob-code"
schritt -r "0 1" "grep -nE '(raw|\\\$R)/[^ \"]*\\.out|\\.md' ${SK} >.arbeit/tmp/eingaben-6c-ziel-treffer"
schritt -r "0 1" "grep -vE '^[^:]+:[0-9]+:[[:space:]]*#' .arbeit/tmp/eingaben-6c-ziel-treffer >.arbeit/tmp/eingaben-6c-ziel-code"
schritt "${kurz} .arbeit/tmp/eingaben-6c-ziel-code"
# 7. Menge der E-Dateinamen seit dem Lauf unveraendert (p1check prueft Existenz und listet Namen)
schritt "git diff --name-status --diff-filter=ADR ${B} -- 'evidence/E-*.md' | wc -l"
schritt "git status --porcelain -- 'evidence/E-*.md' | awk '/^[?][?]/{n++} END{print n+0}'"
# 8. im Inventar referenzierte Rohbelege (negcontrol kopiert sie, p1check prueft Existenz) seit dem Lauf unveraendert
schritt "awk -F'\\t' 'NR>1{n=split(\$15,a,\";\"); for(i=1;i<=n;i++) if(a[i] ~ /^raw\\//) print \"evidence/\" a[i]}' inventory.tsv | sort -u | tee .arbeit/tmp/inv-raw | wc -l"
#    ohne xargs: xargs meldet rc 1 und 128 des Befehls beide als 123, Unterschied (1) und git-Fehler (128) waeren gleich
schritt -r "0 1" "git diff --quiet ${B} -- \$(<.arbeit/tmp/inv-raw)"
# 9. Main-Checkout: p1check liest origin/current_dev und origin/current_dev:setup.sh, e0047-belege den festen Commit 37921576
schritt -r "0 1" "grep -nE '\"\\\$\\{?M\\}?\"' ${SK} >.arbeit/tmp/eingaben-9"
schritt "${kurz} .arbeit/tmp/eingaben-9"
schritt "git -C /opt/lancache_ng/maincheckout_current_dev_do_NOT_work_here rev-parse origin/current_dev origin/current_dev:setup.sh"
# Aufraeumen der Zwischendateien
schritt "rm -- .arbeit/tmp/eingaben-2-treffer .arbeit/tmp/eingaben-2-code .arbeit/tmp/eingaben-2b .arbeit/tmp/eingaben-3-treffer .arbeit/tmp/eingaben-3-ohne-var .arbeit/tmp/eingaben-3b-treffer .arbeit/tmp/eingaben-3b-code .arbeit/tmp/eingaben-neu-sh .arbeit/tmp/eingaben-6c-glob-treffer .arbeit/tmp/eingaben-6c-glob-code .arbeit/tmp/eingaben-6c-ziel-treffer .arbeit/tmp/eingaben-6c-ziel-code .arbeit/tmp/inv-raw .arbeit/tmp/eingaben-9"
schritt_ende
