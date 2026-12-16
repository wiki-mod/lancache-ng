#!/usr/bin/env bash
# Loest die build-tools-Identitaet auf (Index-Digest, Ledger ACCEPTED je Kind) und fuehrt mit genau diesem Digest
# Proben auf dem Host und im Image aus: ERR-Trap-Probe und Wort-Probe (bytegenau), F-008-Kopien (.arbeit/f008-*.sh,
# Vergleich mit den E-0049-Belegen), statische Pruefung (e0050g-statisch.sh), Eingabenpruefung (.arbeit/eingaben-e0050.sh,
# gueltig, mit fehlender SK-Datei und mit scheiterndem uniq), Formtest e0050f-pipes.sh, Abgleich der Ebene 0 mit
# raw/e0050g-pipes-einordnung.out, Gegenproben zu pruef-stderr.sh (statisch, pipes), tar-Probe, Fehlermechanismus je
# Datei, Gegenprobe e0050-gegenprobe.sh (awk-Fehler rc 2), dazu e0050e-race.sh im Image.
# Aufruf: bash evidence/raw/e0050e-buildtools-lauf.sh <tag> <belegpraefix> <lauf-commit>
#         z. B. ghcr.io/wiki-mod/lancache-ng/build-tools:nightly e0050h fb056fd (im Scratch-Wurzelverzeichnis, TMPDIR gesetzt)
# Belege unter evidence/raw: <praefix>-err-trap-host.out, <praefix>-err-trap-buildtools-<digest8>.out,
# <praefix>-wort-probe-buildtools-<digest8>.out, <praefix>-f008-dollarq-{host,buildtools-<digest8>}.out,
# <praefix>-statisch-{host,buildtools-<digest8>}.out, <praefix>-statisch-neg-{host,buildtools-<digest8>}.out,
# <praefix>-eingaben-{gueltig,neg,neg-uniq}-{host,buildtools-<digest8>}.out, <praefix>-pipes-{form,rmneg}-{host,buildtools-<digest8>}.out,
# <praefix>-statisch-sortneg-{host,buildtools-<digest8>}.out, <praefix>-gegenprobe-awkneg-{host,buildtools-<digest8>}.out,
# <praefix>-tar-probe.out, <praefix>-gegenprobe-beleg.out (dazu Laeufe von .arbeit/gegenprobe-beleg.sh und p2-erreichbarkeit.sh).
# Protokoll nach stdout. rc 0: jeder Schritt im erlaubten Bereich (schritt.sh); rc 1: nicht; rc 2: Aufruf vor den Schritten.
set -u -o pipefail  # pipefail: ein Schritt mit Pipe meldet den rc jedes Glieds, nicht nur des letzten
TAG=${1:?Tag fehlt}
P=${2:?Belegpraefix fehlt}
L=${3:?Lauf-Commit fehlt}
cd /opt/lancache_ng/scratch/setup.sh || exit 2
R=/opt/lancache_ng/scratch/setup.sh/evidence/raw
A=/opt/lancache_ng/scratch/setup.sh/.arbeit
M=/opt/lancache_ng/maincheckout_current_dev_do_NOT_work_here
T=${TMPDIR:?}
# Belegnamen werden nicht wiederverwendet (nur die Belege, die dieses Skript schreibt; das Protokoll lenkt der Aufrufer).
for f in "${R}/${P}-err-trap-"* "${R}/${P}-wort-probe-"* "${R}/${P}-f008-"* "${R}/${P}-statisch-"* "${R}/${P}-eingaben-"* "${R}/${P}-pipes-"* "${R}/${P}-tar-probe"* "${R}/${P}-gegenprobe-"*; do [[ -e "${f}" ]] && { echo "FEHLER: Belege mit Praefix ${P} existieren schon: ${f}"; exit 2; }; done
# shellcheck source=SCRIPTDIR/schritt.sh
source "${R}/schritt.sh" || exit 2
jetzt=$(TZ=Europe/Berlin date '+%Y-%m-%d %H:%M:%S %Z') || exit 2
echo "Start ${jetzt}; Tag ${TAG}; Praefix ${P}" || exit 2
schritt "docker buildx imagetools inspect --raw ${TAG} >${T}/${P}-index.json"
schritt "sha256sum ${T}/${P}-index.json"
d=$(sha256sum <"${T}/${P}-index.json") || exit 2
d=${d%% *}
[[ ${d} =~ ^[0-9a-f]{64}$ ]] || { echo "FEHLER: kein Digest: ${d}"; exit 2; }
IMG=${TAG%:*}@sha256:${d}; k=${d:0:8}
echo "Index-Digest = sha256 der rohen Index-Bytes: sha256:${d}; Image ${IMG}" || exit 2
schritt "jq -r '.manifests[] | [.digest, .platform.os + \"/\" + .platform.architecture] | @tsv' ${T}/${P}-index.json >${T}/${P}-kinder.tsv"
schritt "cat ${T}/${P}-kinder.tsv"
schritt "git -C ${M} ls-remote origin refs/ci/acceptance/ledger >${T}/${P}-ledger-ref"
schritt "cat ${T}/${P}-ledger-ref"
read -r lsha _ <"${T}/${P}-ledger-ref" || exit 2
[[ ${lsha} =~ ^[0-9a-f]{40}$ ]] || { echo "FEHLER: Ledger-Ref nicht lesbar"; exit 2; }
schritt "git -C ${M} fetch -q origin refs/ci/acceptance/ledger"
schritt "git -C ${M} show ${lsha}:records >${T}/${P}-records"
schritt "awk 'END{print NR \" Zeilen\"}' ${T}/${P}-records"
# Ledger-Zustaende: der Writer (ci.sh) schreibt nur ACCEPTED; jede andere Zahl hier ist zu pruefen.
schritt "awk -F'\t' '{print \$4}' ${T}/${P}-records | sort | uniq -c"
# Jedes Kind des Index (Digest, Plattform) braucht im Ledger eine Zeile build-tools <plattform> ACCEPTED <digest>
# (gleiche Regel wie _ci_build_tools_accepted in .github/scripts/ci.sh).
la="'BEGIN{while((getline l < K)>0){split(l,v,\"\t\"); w[v[2] \"\t\" v[1]]=1; n++}} \$2==\"build-tools\" && \$4==\"ACCEPTED\" && ((\$3 \"\t\" \$5) in w){print; delete w[\$3 \"\t\" \$5]; m++} END{print \"Kinder \" n \", davon ACCEPTED \" m+0; exit (n>0 && m==n)?0:1}'"
schritt "awk -F'\t' -v K=${T}/${P}-kinder.tsv ${la} ${T}/${P}-records"
# Auswertung eines schritt-Protokolls einer Gegenprobe: genau die Schritte, deren Befehlszeile das Muster m trifft, enden
# mit FEHLER, und mindestens einer; rc 0 nur dann (awk -v m=<muster> ${fs} <protokoll>).
fs="'function fl() {if (s) {if (c != e) x++; if (e) f++}} /^[\$] / {fl(); s = 1; c = (\$0 ~ m); e = 0; next} /^rc [0-9]+ FEHLER/ {e = 1} END {fl(); print \"FEHLER-Schritte \" f+0 \", abweichend von der Erwartung \" x+0; exit (x > 0 || f == 0)}'"
# Gegenprobe: ein Kind mit falschem Digest muss genau rc 1 liefern (rc 2 waere ein awk-Fehler).
schritt "awk -F'\t' -v OFS='\t' 'NR==1{\$1=\"sha256:\" sprintf(\"%064d\", 0)} 1' ${T}/${P}-kinder.tsv >${T}/${P}-kinder-falsch.tsv"
schritt -r 1 "awk -F'\t' -v K=${T}/${P}-kinder-falsch.tsv ${la} ${T}/${P}-records"
schritt "docker pull -q ${IMG}"
schritt "docker image inspect --format '{{.Id}} {{json .RepoDigests}}' ${IMG}"
schritt "sha256sum ${R}/e0050e-buildtools-lauf.sh ${R}/schritt.sh ${R}/e0050h-neg-pipes.txt ${R}/e0050j-pipes-form-1.txt ${R}/e0050j-pipes-form-2.txt ${A}/eingaben-e0050.sh ${R}/e0050g-statisch.sh ${R}/e0050f-pipes.sh ${R}/e0050e-err-trap-lauf.sh ${R}/e0050e-err-trap-probe.sh ${R}/pruef-stderr.sh ${R}/e0049-wort-probe.sh ${R}/codetexte.sh ${R}/e0049-wort-probe.out ${R}/e0050e-race.sh ${A}/f008-e0049-dollarq-probe.sh ${A}/f008-e0049-fd-probe.sh ${R}/e0049-dollarq-probe.out ${R}/e0049-fd-probe.out"
# ERR-Trap-Probe
schritt "bash ${R}/e0050e-err-trap-lauf.sh >${R}/${P}-err-trap-host.out 2>&1"
schritt "docker run --rm --network none -v ${R}:${R}:ro --entrypoint bash ${IMG} ${R}/e0050e-err-trap-lauf.sh >${R}/${P}-err-trap-buildtools-${k}.out 2>&1"
schritt "cmp ${R}/${P}-err-trap-host.out ${R}/${P}-err-trap-buildtools-${k}.out"
# Wort-Probe
schritt "bash ${R}/e0049-wort-probe.sh >${T}/${P}-wort-host.out 2>&1"
schritt "docker run --rm --network none -v ${R}:${R}:ro --entrypoint bash ${IMG} ${R}/e0049-wort-probe.sh >${R}/${P}-wort-probe-buildtools-${k}.out 2>&1"
schritt "cmp ${T}/${P}-wort-host.out ${R}/e0049-wort-probe.out"
schritt "cmp ${R}/${P}-wort-probe-buildtools-${k}.out ${R}/e0049-wort-probe.out"
# F-008-Kopie dollarq: braucht ein leeres Arbeitsverzeichnis; Vergleich mit dem E-0049-Beleg
schritt "mkdir ${T}/${P}-dq && bash ${A}/f008-e0049-dollarq-probe.sh ${T}/${P}-dq >${R}/${P}-f008-dollarq-host.out 2>&1"
schritt "rmdir -- ${T}/${P}-dq"
schritt "docker run --rm --network none -v ${A}/f008-e0049-dollarq-probe.sh:/p.sh:ro --entrypoint bash ${IMG} -c 'w=\$(mktemp -d) && bash /p.sh \"\${w}\"' >${R}/${P}-f008-dollarq-buildtools-${k}.out 2>&1"
schritt "cmp ${R}/${P}-f008-dollarq-host.out ${R}/e0049-dollarq-probe.out"
schritt "cmp ${R}/${P}-f008-dollarq-buildtools-${k}.out ${R}/e0049-dollarq-probe.out"
# F-008-Kopie fd: stdin S wie in E-0049; je 30 Laeufe, jede Ausgabe muss gleich dem E-0049-Beleg sein
# Subshell: exit beendet nur die Schleife, nicht den Treiber.
schritt "( for ((i = 1; i <= 30; i++)); do printf 'S\n' | bash ${A}/f008-e0049-fd-probe.sh >${T}/${P}-fd-host-\${i}.out 2>&1 || { echo \"Lauf \${i} rc \$?\"; exit 1; }; cmp ${T}/${P}-fd-host-\${i}.out ${R}/e0049-fd-probe.out || exit 1; done; echo 'Host: 30 Laeufe rc 0, alle gleich e0049-fd-probe.out' )"
schritt "( for ((i = 1; i <= 30; i++)); do printf 'S\n' | docker run --rm --network none -i -v ${A}/f008-e0049-fd-probe.sh:/p.sh:ro --entrypoint bash ${IMG} /p.sh >${T}/${P}-fd-bt-\${i}.out 2>&1 || { echo \"Lauf \${i} rc \$?\"; exit 1; }; cmp ${T}/${P}-fd-bt-\${i}.out ${R}/e0049-fd-probe.out || exit 1; done; echo 'build-tools: 30 Laeufe rc 0, alle gleich e0049-fd-probe.out' )"
# Statische Pruefung (bash -n, shellcheck, Pipe-Liste) mit gleichem Bestand auf Host und im Image; Bytevergleich.
schritt "bash ${R}/e0050g-statisch.sh >${R}/${P}-statisch-host.out 2>&1"
schritt "docker run --rm --network none -v /opt/lancache_ng/scratch/setup.sh:/opt/lancache_ng/scratch/setup.sh:ro -v /opt/lancache_ng/scripts:/opt/lancache_ng/scripts:ro -e TMPDIR=/tmp --entrypoint bash ${IMG} ${R}/e0050g-statisch.sh >${R}/${P}-statisch-buildtools-${k}.out 2>&1"
schritt "cmp ${R}/${P}-statisch-host.out ${R}/${P}-statisch-buildtools-${k}.out"
# Gegenprobe der Einordnung: Kopie mit raw/e0050h-neg-pipes.txt im Bestand und einem Tabelleneintrag ohne Verbraucher;
# rc muss genau 1 sein. Erwartet (Kopf der Gegenprobe-Datei): 9 Verbraucher, 7 UNKLASSIFIZIERT, tee LIEST, head
# ENDET-VOR-EOF; genau ein Tabellenrest gibt-es-nicht.sh:1; keine FEHLER-rc- oder Werkzeug-Zeile (pruef-stderr.sh).
schritt "awk 'index(\$0, \"B=(evidence/raw/*.sh \")==1 {sub(/\\)\$/, \" evidence/raw/e0050h-neg-pipes.txt)\"); n++} {print} index(\$0, \"cat >\\\"\${W}/statisch-tabelle.txt\\\" <<\")==1 {print \"gibt-es-nicht.sh:1|cat|LIEST|Gegenprobe\"; m++} END{exit (n==1 && m==1)?0:1}' ${R}/e0050g-statisch.sh >${T}/${P}-neg-statisch.sh"
schritt -r 1 "bash ${T}/${P}-neg-statisch.sh >${R}/${P}-statisch-neg-host.out 2>&1"
schritt -r 1 "docker run --rm --network none -v /opt/lancache_ng/scratch/setup.sh:/opt/lancache_ng/scratch/setup.sh:ro -v /opt/lancache_ng/scripts:/opt/lancache_ng/scripts:ro -e TMPDIR=/tmp --entrypoint bash ${IMG} ${T}/${P}-neg-statisch.sh >${R}/${P}-statisch-neg-buildtools-${k}.out 2>&1"
schritt "cmp ${R}/${P}-statisch-neg-host.out ${R}/${P}-statisch-neg-buildtools-${k}.out"
schritt "awk -F'\\t' 'NF >= 8 && \$2 ~ /^e0050h-neg-pipes[.]txt:/ {k[\$1]++; n++} /^TABELLE-OHNE-VERBRAUCHER\\t/ {t++; if (\$2 == \"gibt-es-nicht.sh:1\") g++} /^FEHLER (rc |Werkzeug)/ {w++} END {print \"UNKLASSIFIZIERT \" k[\"UNKLASSIFIZIERT\"]+0 \", LIEST \" k[\"LIEST\"]+0 \", ENDET-VOR-EOF \" k[\"ENDET-VOR-EOF\"]+0 \", gesamt \" n+0 \", Tabellenrest \" t+0 \" (gibt-es-nicht.sh:1: \" g+0 \"), FEHLER rc/Werkzeug \" w+0; exit !(k[\"UNKLASSIFIZIERT\"] == 7 && k[\"LIEST\"] == 1 && k[\"ENDET-VOR-EOF\"] == 1 && n == 9 && t == 1 && g == 1 && w == 0)}' ${R}/${P}-statisch-neg-host.out"
# Gegenprobe pruef-stderr.sh in e0050g-statisch.sh: Kopie, deren sort der Ergebnisliste eine fehlende Datei liest (genau
# eine Ersetzung). Der unausgewertete rc 2 muss als genau eine FEHLER-rc-Zeile erscheinen, Skript-rc genau 1; Host = Image
# fuer diese Zeilen (die Meldung von sort selbst ist werkzeugabhaengig).
schritt "awk '/^sort -t/ && /statisch-einordnung[.]tsv\"\$/ {\$0 = \"sort /gibt/es/nicht.tsv\"; n++} {print} END{exit n==1?0:1}' ${R}/e0050g-statisch.sh >${T}/${P}-statisch-sortneg.sh"
schritt -r 1 "bash ${T}/${P}-statisch-sortneg.sh >${R}/${P}-statisch-sortneg-host.out 2>&1"
schritt -r 1 "docker run --rm --network none -v /opt/lancache_ng/scratch/setup.sh:/opt/lancache_ng/scratch/setup.sh:ro -v /opt/lancache_ng/scripts:/opt/lancache_ng/scripts:ro -e TMPDIR=/tmp --entrypoint bash ${IMG} ${T}/${P}-statisch-sortneg.sh >${R}/${P}-statisch-sortneg-buildtools-${k}.out 2>&1"
schritt "grep '^FEHLER rc ' ${R}/${P}-statisch-sortneg-host.out >${T}/${P}-sortneg-host"
schritt "grep '^FEHLER rc ' ${R}/${P}-statisch-sortneg-buildtools-${k}.out >${T}/${P}-sortneg-bt"
schritt "cmp ${T}/${P}-sortneg-host ${T}/${P}-sortneg-bt"
schritt "awk '/^FEHLER rc / {n++; if (\$0 ~ /^FEHLER rc 2 .*: sort [/]gibt[/]es[/]nicht[.]tsv\$/) m++} END {print \"FEHLER-rc-Zeilen \" n+0 \", davon sort /gibt/es/nicht.tsv \" m+0; exit !(n == 1 && m == 1)}' ${T}/${P}-sortneg-host"
# Gegenprobe pruef-stderr.sh in e0050f-pipes.sh: Kopie mit absoluten source-Pfaden (zwei Ersetzungen), deren rm am Ende
# zusaetzlich eine fehlende Datei nennt (eine Ersetzung); genau eine FEHLER-rc-Zeile fuer dieses rm, Host = Image.
schritt "awk '{n += gsub(/[\$][(]dirname \"[\$][{]BASH_SOURCE[[]0[]][}]\"[)]\\//, \"${R}/\")} /^rm -- / {\$0 = \$0 \" /gibt/es/nicht\"; m++} {print} END{exit (n == 2 && m == 1) ? 0 : 1}' ${R}/e0050f-pipes.sh >${T}/${P}-pipes-rmneg.sh"
schritt -r 1 "bash ${T}/${P}-pipes-rmneg.sh ${R}/e0050j-pipes-form-2.txt >${R}/${P}-pipes-rmneg-host.out 2>&1"
schritt -r 1 "docker run --rm --network none -v ${R}:${R}:ro -v ${T}:${T}:ro -e TMPDIR=/tmp --entrypoint bash ${IMG} ${T}/${P}-pipes-rmneg.sh ${R}/e0050j-pipes-form-2.txt >${R}/${P}-pipes-rmneg-buildtools-${k}.out 2>&1"
schritt "grep '^FEHLER rc ' ${R}/${P}-pipes-rmneg-host.out >${T}/${P}-rmneg-host"
schritt "grep '^FEHLER rc ' ${R}/${P}-pipes-rmneg-buildtools-${k}.out >${T}/${P}-rmneg-bt"
schritt "cmp ${T}/${P}-rmneg-host ${T}/${P}-rmneg-bt"
schritt "awk '/^FEHLER rc / {n++; if (\$0 ~ /^FEHLER rc 1 .*: rm -- .* [/]gibt[/]es[/]nicht\$/) m++} END {print \"FEHLER-rc-Zeilen \" n+0 \", davon rm /gibt/es/nicht \" m+0; exit !(n == 1 && m == 1)}' ${T}/${P}-rmneg-host"
# Probe zu sicherung.sh Zeile 249 (git archive | tar -x), nur Host (sicherung.sh laeuft auf dem Host)
schritt "bash ${R}/e0050h-tar-probe.sh >${R}/${P}-tar-probe.out 2>&1"
schritt "grep -E '^rc |^fehl |von 300' ${R}/${P}-tar-probe.out"
# Fehlerklasse unausgewerteter rc: Mechanismus je Datei des Bestands (pruef-stderr.sh, schritt.sh, set -e). Ohne
# Mechanismus erlaubt nur: Bibliotheken (codetexte, stdinquelle, schritt, pruef-stderr), e0050-gegenprobe (zweiter Weg,
# eigene Pruefung mit || exit 2) und e0050e-race (Gegenstand ist der rc). Letzter Schritt rc 0: keine weitere Datei.
schritt "awk 'FNR == 1 {f[++n] = FILENAME} !/^[[:space:]]*#/ && /source .*pruef-stderr[.]sh/ {m[FILENAME] = m[FILENAME] \"+pruef-stderr\"} !/^[[:space:]]*#/ && /source .*schritt[.]sh/ {m[FILENAME] = m[FILENAME] \"+schritt\"} /^[[:space:]]*set -[a-zA-Z]*e/ {m[FILENAME] = m[FILENAME] \"+set-e\"} END {for (i = 1; i <= n; i++) {x = f[i]; sub(/.*[/]/, \"\", x); y = m[f[i]]; print ((y == \"\") ? \"KEINER\" : substr(y, 2)) \"\\t\" x}}' ${R}/*.sh ${A}/*.sh /opt/lancache_ng/scripts/sicherung.sh >${T}/${P}-mechanismus"
schritt "cat ${T}/${P}-mechanismus"
schritt "awk -F'\\t' '\$1 == \"KEINER\" && \$2 !~ /^(codetexte|stdinquelle|schritt|pruef-stderr|e0050-gegenprobe|e0050e-race)[.]sh\$/ {print; n++} END {exit n > 0}' ${T}/${P}-mechanismus"
# e0050-gegenprobe.sh: ein awk-Fehler in Teil 2 (rc 2) endet mit "FEHLER: awk Teil 2 rc 2" und rc 2, nicht als
# "Ende: UNTERSCHIEDE" (rc 1). Kopie liest statt treffer.tsv eine fehlende Datei (genau eine Ersetzung).
schritt "awk '/\"[\$][{]KL[}]\" \"[\$][{]W[}]\\/treffer[.]tsv\"\$/ {n += sub(/\"[\$][{]W[}]\\/treffer[.]tsv\"\$/, \"/gibt/es/nicht.tsv\")} {print} END{exit n==1?0:1}' ${R}/e0050-gegenprobe.sh >${T}/${P}-gegenprobe-awkneg.sh"
schritt -r 2 "bash ${T}/${P}-gegenprobe-awkneg.sh /opt/lancache_ng/scratch/setup.sh ${T}/${P}-gegenprobe-w >${R}/${P}-gegenprobe-awkneg-host.out 2>&1"
schritt "rm -r -- ${T}/${P}-gegenprobe-w"
schritt -r 2 "docker run --rm --network none -v /opt/lancache_ng/scratch/setup.sh:/opt/lancache_ng/scratch/setup.sh:ro -v ${A}/tmp:${A}/tmp --entrypoint bash ${IMG} ${T}/${P}-gegenprobe-awkneg.sh /opt/lancache_ng/scratch/setup.sh ${T}/${P}-gegenprobe-w >${R}/${P}-gegenprobe-awkneg-buildtools-${k}.out 2>&1"
schritt "rm -r -- ${T}/${P}-gegenprobe-w"
# Genau eine FEHLER-Zeile, keine Ende-Zeile, die Meldung von awk zur fehlenden Datei vorhanden.
an="'/^FEHLER: awk Teil 2 rc 2\$/ {f++} /^Ende: / {e++} /gibt[/]es[/]nicht/ {g++} END {print \"FEHLER-Zeile \" f+0 \", Ende-Zeilen \" e+0 \", Meldung fehlende Datei \" g+0; exit !(f == 1 && e == 0 && g >= 1)}'"
schritt "awk ${an} ${R}/${P}-gegenprobe-awkneg-host.out"
schritt "awk ${an} ${R}/${P}-gegenprobe-awkneg-buildtools-${k}.out"
# .arbeit/gegenprobe-beleg.sh (pruef-stderr.sh, Pipes zerlegt): Protokoll ab "$ gültiger Fall" ohne Endzeile gleich
# raw/e0050-gegenprobe.out (Beleg der vorigen Fassung) plus "rc 0": die Fassung jenes Belegs gab den rc des letzten
# grep nicht aus (eingebetteter Treibertext dort), die heutige gibt ihn aus; erwartet ist genau diese eine Zeile mehr.
schritt "bash ${A}/gegenprobe-beleg.sh >${R}/${P}-gegenprobe-beleg.out 2>&1"
schritt "awk '/^[\$] gültiger Fall\$/{p=1} p && !/^Ende Treiber /' ${R}/e0050-gegenprobe.out >${T}/${P}-gb-alt && printf 'rc 0\\n' >>${T}/${P}-gb-alt"
schritt "awk '/^[\$] gültiger Fall\$/{p=1} p && !/^Ende Treiber /' ${R}/${P}-gegenprobe-beleg.out >${T}/${P}-gb-neu"
schritt "wc -l ${T}/${P}-gb-alt ${T}/${P}-gb-neu"
schritt "cmp ${T}/${P}-gb-alt ${T}/${P}-gb-neu"
# .arbeit/p2-erreichbarkeit.sh (Entwurf; pruef-stderr.sh, awk-rc unveraendert weitergegeben): Ausgabe und beide Tabellen
# gleich der Fassung aus .arbeit-git 49db597 auf denselben Eingaben.
schritt "git --git-dir=${A}-git show 49db597:p2-erreichbarkeit.sh >${T}/${P}-erreich-alt.sh"
schritt "bash ${T}/${P}-erreich-alt.sh /opt/lancache_ng/scratch/setup.sh ${T}/${P}-erreich-alt ${A}/p2-neustart.tsv >${T}/${P}-erreich-alt.out 2>&1"
schritt "bash ${A}/p2-erreichbarkeit.sh /opt/lancache_ng/scratch/setup.sh ${T}/${P}-erreich-neu ${A}/p2-neustart.tsv >${T}/${P}-erreich-neu.out 2>&1"
schritt "cmp ${T}/${P}-erreich-alt.out ${T}/${P}-erreich-neu.out"
schritt "cmp ${T}/${P}-erreich-alt/befehle.tsv ${T}/${P}-erreich-neu/befehle.tsv"
schritt "cmp ${T}/${P}-erreich-alt/erreichbarkeit.tsv ${T}/${P}-erreich-neu/erreichbarkeit.tsv"
schritt "cat ${T}/${P}-erreich-neu.out"
schritt "rm -r -- ${T}/${P}-erreich-alt ${T}/${P}-erreich-neu"
# Eingabenpruefung gueltig: Skript-rc 0 auf dem Host und im Image (git im Image; Scratch und Main-Checkout ro, .arbeit/tmp rw)
schritt "bash ${A}/eingaben-e0050.sh ${L} >${R}/${P}-eingaben-gueltig-host.out 2>&1"
schritt "docker run --rm --network none -v /opt/lancache_ng/scratch/setup.sh:/opt/lancache_ng/scratch/setup.sh:ro -v ${A}/tmp:${A}/tmp -v ${M}:${M}:ro --entrypoint bash ${IMG} ${A}/eingaben-e0050.sh ${L} >${R}/${P}-eingaben-gueltig-buildtools-${k}.out 2>&1"
# Ungueltiger Fall: Kopie mit einer fehlenden Datei vorn in SK (genau eine Ersetzung); Skript-rc muss genau 1 sein.
schritt "awk '/^SK=\"/{sub(/^SK=\"/, \"SK=\\\"\${R}/fehlt-gegenprobe.sh \"); n++} {print} END{exit n==1?0:1}' ${A}/eingaben-e0050.sh >${T}/${P}-eingaben-neg.sh"
schritt -r 1 "bash ${T}/${P}-eingaben-neg.sh ${L} >${R}/${P}-eingaben-neg-host.out 2>&1"
schritt -r 1 "docker run --rm --network none -v /opt/lancache_ng/scratch/setup.sh:/opt/lancache_ng/scratch/setup.sh:ro -v ${A}/tmp:${A}/tmp -v ${M}:${M}:ro --entrypoint bash ${IMG} ${T}/${P}-eingaben-neg.sh ${L} >${R}/${P}-eingaben-neg-buildtools-${k}.out 2>&1"
# Befehle, rc je Schritt und fehl: Host = Image (Kopf- und Zeitzeilen ausgenommen)
schritt "grep -E '^(\\\$ |rc |fehl )' ${R}/${P}-eingaben-gueltig-host.out >${T}/${P}-rc-gueltig-host"
schritt "grep -E '^(\\\$ |rc |fehl )' ${R}/${P}-eingaben-gueltig-buildtools-${k}.out >${T}/${P}-rc-gueltig-bt"
schritt "grep -E '^(\\\$ |rc |fehl )' ${R}/${P}-eingaben-neg-host.out >${T}/${P}-rc-neg-host"
schritt "grep -E '^(\\\$ |rc |fehl )' ${R}/${P}-eingaben-neg-buildtools-${k}.out >${T}/${P}-rc-neg-bt"
schritt "cmp ${T}/${P}-rc-gueltig-host ${T}/${P}-rc-gueltig-bt"
schritt "cmp ${T}/${P}-rc-neg-host ${T}/${P}-rc-neg-bt"
schritt "grep -E '^rc [1-9]|^fehl ' ${T}/${P}-rc-gueltig-host"
schritt "grep -E '^rc [1-9]|^fehl ' ${T}/${P}-rc-neg-host"
# Genau die Schritte, die SK (mit der fehlenden Datei) nennen, enden mit FEHLER.
schritt "awk -v m='fehlt-gegenprobe[.]sh' ${fs} ${R}/${P}-eingaben-neg-host.out"
# Ergebniszeilen gueltig gegen raw/e0050f-eingaben-gate6.out (vorige Treiberfassung): ab "Skripte: die neun" ohne Befehls-,
# rc-, fehl- und Leerzeilen; diff rc 1 = Unterschied.
schritt "readlink -f /usr/bin/diff"
schritt "awk '/^Skripte: die neun/{p=1; next} p && !/^\\\$ / && !/^rc / && !/^fehl / && !/^\$/' ${R}/e0050f-eingaben-gate6.out >${T}/${P}-v-alt"
schritt "awk '/^Skripte: die neun/{p=1; next} p && !/^\\\$ / && !/^rc / && !/^fehl / && !/^\$/' ${R}/${P}-eingaben-gueltig-host.out >${T}/${P}-v-neu"
# Beide Auszuege nicht leer: ein Filter ohne Treffer auf beiden Seiten ergaebe sonst einen leeren Vergleich mit rc 0.
schritt "test -s ${T}/${P}-v-alt && test -s ${T}/${P}-v-neu"
schritt -r "0 1" "diff ${T}/${P}-v-alt ${T}/${P}-v-neu"
# Zweiter ungueltiger Fall: das letzte Glied der einzigen Pipe-Ausgabe (uniq) scheitert mit rc 1 (fehlende Datei); der
# Schritt hat Vorgabe 0 und muss FEHLER melden, Skript-rc genau 1 (genau eine Ersetzung).
schritt "awk '{n += sub(/[|] uniq -c\"\$/, \"| uniq -c /gibt/es/nicht\\\"\")} {print} END{exit n==1?0:1}' ${A}/eingaben-e0050.sh >${T}/${P}-eingaben-neg-uniq.sh"
schritt -r 1 "bash ${T}/${P}-eingaben-neg-uniq.sh ${L} >${R}/${P}-eingaben-neg-uniq-host.out 2>&1"
schritt -r 1 "docker run --rm --network none -v /opt/lancache_ng/scratch/setup.sh:/opt/lancache_ng/scratch/setup.sh:ro -v ${A}/tmp:${A}/tmp -v ${M}:${M}:ro --entrypoint bash ${IMG} ${T}/${P}-eingaben-neg-uniq.sh ${L} >${R}/${P}-eingaben-neg-uniq-buildtools-${k}.out 2>&1"
schritt "grep -E '^(\\\$ |rc |fehl )' ${R}/${P}-eingaben-neg-uniq-host.out >${T}/${P}-rc-neg-uniq-host"
schritt "grep -E '^(\\\$ |rc |fehl )' ${R}/${P}-eingaben-neg-uniq-buildtools-${k}.out >${T}/${P}-rc-neg-uniq-bt"
schritt "cmp ${T}/${P}-rc-neg-uniq-host ${T}/${P}-rc-neg-uniq-bt"
schritt "awk -v m='uniq -c /gibt/es/nicht' ${fs} ${R}/${P}-eingaben-neg-uniq-host.out"
# Formtest raw/e0050f-pipes.sh: Formdateien = Testdateien aus raw/e0050f-pipes-selbsttest.out (cat -A gleich);
# Host = Image; Felder 2-5 und 9 gleich den Feldern 2-6 des alten Belegs (dort ohne stdin- und Rest-Spalten).
schritt "awk '/ Testdatei 1 [(]cat -A[)]:\$/{p=1; next} /^Testdatei 2 /{p=0} p' ${R}/e0050f-pipes-selbsttest.out >${T}/${P}-form-1-alt"
schritt "awk '/^Testdatei 2 [(]cat -A[)]:\$/{p=1; next} /^Erwartet: /{p=0} p' ${R}/e0050f-pipes-selbsttest.out >${T}/${P}-form-2-alt"
schritt "cat -A ${R}/e0050j-pipes-form-1.txt >${T}/${P}-form-1-neu"
schritt "cat -A ${R}/e0050j-pipes-form-2.txt >${T}/${P}-form-2-neu"
schritt "cmp ${T}/${P}-form-1-alt ${T}/${P}-form-1-neu"
schritt "cmp ${T}/${P}-form-2-alt ${T}/${P}-form-2-neu"
schritt "bash ${R}/e0050f-pipes.sh ${R}/e0050j-pipes-form-1.txt ${R}/e0050j-pipes-form-2.txt >${R}/${P}-pipes-form-host.out 2>&1"
schritt "docker run --rm --network none -v ${R}:${R}:ro -e TMPDIR=/tmp --entrypoint bash ${IMG} ${R}/e0050f-pipes.sh ${R}/e0050j-pipes-form-1.txt ${R}/e0050j-pipes-form-2.txt >${R}/${P}-pipes-form-buildtools-${k}.out 2>&1"
schritt "cmp ${R}/${P}-pipes-form-host.out ${R}/${P}-pipes-form-buildtools-${k}.out"
schritt "awk -F'\\t' '\$1 ~ /^e0050f-pipes-test2?[.]sh\$/' ${R}/e0050f-pipes-selbsttest.out >${T}/${P}-form-alt-zeilen"
schritt "cut -f2-6 ${T}/${P}-form-alt-zeilen >${T}/${P}-form-alt"
schritt "cut -f2-5,9 ${R}/${P}-pipes-form-host.out >${T}/${P}-form-neu"
schritt "cmp ${T}/${P}-form-alt ${T}/${P}-form-neu"
# Verbraucher der Ebene 0 (Ort, Kopf; sortiert, mit Dubletten) gegen die Hauptliste von raw/e0050g-pipes-einordnung.out;
# Abweichungen nur in e0050g-statisch.sh, e0050e-race.sh und .arbeit/gegenprobe-beleg.sh (seit jenem Beleg geaendert).
# Letzter Schritt: rc 1 = keine andere Abweichung.
schritt "awk -F'\\t' 'NF==5 && \$1 ~ /^(LIEST|LIEST-EIN-WERT|LIEST-NICHT|ENDET-VOR-EOF|UNKLASSIFIZIERT)\$/ {print \$2 \"\\t\" \$3}' ${R}/e0050g-pipes-einordnung.out >${T}/${P}-e0-alt-roh"
schritt "awk -F'\\t' 'NF>=8 && \$1 ~ /^(LIEST|LIEST-EIN-WERT|LIEST-NICHT|ENDET-VOR-EOF|UNKLASSIFIZIERT)\$/ && \$7==0 {print \$2 \"\\t\" \$3}' ${R}/${P}-statisch-host.out >${T}/${P}-e0-neu-roh"
schritt "sort ${T}/${P}-e0-alt-roh >${T}/${P}-e0-alt"
schritt "sort ${T}/${P}-e0-neu-roh >${T}/${P}-e0-neu"
schritt "wc -l ${T}/${P}-e0-alt ${T}/${P}-e0-neu"
# Beide Auszuege nicht leer (wie bei v-alt/v-neu): sonst waeren diff und die B2b-Pruefung leer erfuellt.
schritt "test -s ${T}/${P}-e0-alt && test -s ${T}/${P}-e0-neu"
schritt -r "0 1" "diff ${T}/${P}-e0-alt ${T}/${P}-e0-neu >${T}/${P}-e0-diff"
schritt "cat ${T}/${P}-e0-diff"
schritt -r "0 1" "grep -E '^[-+][^-+]' ${T}/${P}-e0-diff >${T}/${P}-e0-abw"
schritt -r 1 "grep -vE '^[-+](e0050g-statisch|e0050e-race|gegenprobe-beleg)[.]sh:' ${T}/${P}-e0-abw"
# SIGPIPE-Race (F-008): Anzahl schwankt je Lauf, daher kein Bytevergleich; Ergebnis steht im Protokoll.
schritt "docker run --rm --network none -v ${R}:${R}:ro --entrypoint bash ${IMG} ${R}/e0050e-race.sh"
schritt "rm -- ${T}/${P}-index.json ${T}/${P}-kinder.tsv ${T}/${P}-kinder-falsch.tsv ${T}/${P}-ledger-ref ${T}/${P}-records ${T}/${P}-wort-host.out ${T}/${P}-fd-host-*.out ${T}/${P}-fd-bt-*.out ${T}/${P}-eingaben-neg.sh ${T}/${P}-rc-gueltig-host ${T}/${P}-rc-gueltig-bt ${T}/${P}-rc-neg-host ${T}/${P}-rc-neg-bt ${T}/${P}-v-alt ${T}/${P}-v-neu ${T}/${P}-neg-statisch.sh ${T}/${P}-eingaben-neg-uniq.sh ${T}/${P}-rc-neg-uniq-host ${T}/${P}-rc-neg-uniq-bt ${T}/${P}-form-1-alt ${T}/${P}-form-2-alt ${T}/${P}-form-1-neu ${T}/${P}-form-2-neu ${T}/${P}-form-alt-zeilen ${T}/${P}-form-alt ${T}/${P}-form-neu ${T}/${P}-e0-alt-roh ${T}/${P}-e0-neu-roh ${T}/${P}-e0-alt ${T}/${P}-e0-neu ${T}/${P}-e0-diff ${T}/${P}-e0-abw ${T}/${P}-statisch-sortneg.sh ${T}/${P}-sortneg-host ${T}/${P}-sortneg-bt ${T}/${P}-pipes-rmneg.sh ${T}/${P}-rmneg-host ${T}/${P}-rmneg-bt ${T}/${P}-mechanismus ${T}/${P}-gegenprobe-awkneg.sh ${T}/${P}-gb-alt ${T}/${P}-gb-neu ${T}/${P}-erreich-alt.sh ${T}/${P}-erreich-alt.out ${T}/${P}-erreich-neu.out"
jetzt=$(TZ=Europe/Berlin date '+%Y-%m-%d %H:%M:%S %Z') || exit 2
echo "Ende ${jetzt}" || exit 2
schritt_ende
