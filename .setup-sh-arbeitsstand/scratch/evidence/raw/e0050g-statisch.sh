#!/usr/bin/env bash
# Statische Pruefung des eigenen Skriptbestands: Werkzeugversionen, bash -n, shellcheck nach dem Massstab des
# Maintainers (F-006), Pipe-Liste (e0050f-pipes.sh), Code-Texte in Ebenen und Einordnung jedes Pipe-Verbrauchers.
# Laeuft auf dem Host und in build-tools mit gleicher Ausgabe (keine absoluten TMPDIR-Pfade in der Ausgabe).
# Aufruf: bash evidence/raw/e0050g-statisch.sh   (TMPDIR gesetzt; Ausgabe nach stdout)
# rc 1 bei: bash-n-Fehler, shellcheck-rc > 1, Fehler der Pipe-Liste oder Code-Texte, unklassifiziertem Verbraucher,
# Tabelleneintrag ohne Verbraucher, unausgewertetem rc != 0 eines Befehls oder stderr-Zeile (pruef-stderr.sh).
set -u -o pipefail
cd /opt/lancache_ng/scratch/setup.sh || exit 2
# shellcheck source=SCRIPTDIR/codetexte.sh
source evidence/raw/codetexte.sh || exit 2
B=(evidence/raw/*.sh .arbeit/*.sh /opt/lancache_ng/scripts/sicherung.sh)
W=${TMPDIR:?}
PRUEF_AUFRAEUMEN="${W}/statisch-stderr.log"
# shellcheck source=SCRIPTDIR/pruef-stderr.sh
source evidence/raw/pruef-stderr.sh "${W}/statisch-stderr.log" || exit 2
v=$(bash --version) || exit 2; printf '%s\n' "${v%%$'\n'*}"
v=$(shellcheck --version) || exit 2; printf '%s\n' "${v}"
v=$(shfmt --version) || exit 2; printf 'shfmt %s\n' "${v}"
v=$(jq --version) || exit 2; printf '%s\n' "${v}"
echo "Bestand: ${#B[@]} Dateien (evidence/raw/*.sh .arbeit/*.sh /opt/lancache_ng/scripts/sicherung.sh)"
fehl=0
echo "== bash -n je Datei"
for f in "${B[@]}"; do r=0; bash -n "${f}" || r=$?; echo "rc ${r} ${f}"; [[ ${r} -eq 0 ]] || fehl=1; done
echo "== shellcheck --norc -x --enable=all --severity=style -f gcc <Bestand>"
# rc 1 heisst Befunde (unten einzeln), rc > 1 ist ein Fehler des Aufrufs.
r=0; shellcheck --norc -x --enable=all --severity=style -f gcc "${B[@]}" >"${W}/statisch-sc.out" || r=$?
echo "rc ${r}"; [[ ${r} -le 1 ]] || fehl=1
echo "Befunde je Datei (nur Dateien mit Befund):"
awk -F: '{n[$1]++} END{for (f in n) print n[f] "\t" f}' "${W}/statisch-sc.out" | sort -t$'\t' -k2
echo "Befunde je Code:"
awk '{if (match($0, /\[SC[0-9]+\]$/)) n[substr($0, RSTART + 1, RLENGTH - 2)]++} END{for (c in n) print n[c] "\t" c}' "${W}/statisch-sc.out" | sort -t$'\t' -k2
echo "Alle Befunde:"
cat "${W}/statisch-sc.out"
echo "== Pipes, Ebene 0: bash evidence/raw/e0050f-pipes.sh <Bestand>"
r=0; bash evidence/raw/e0050f-pipes.sh "${B[@]}" >"${W}/statisch-pipes-0.tsv" || r=$?
cat "${W}/statisch-pipes-0.tsv"
echo "rc ${r}"; [[ ${r} -eq 0 ]] || fehl=1
echo "== Code-Texte"
echo "Ebene 1: Texte im Bestand; Ebene n+1: Texte in den Texten der Ebene n. Arten: trap, -c, flock-c aus codetexte"
echo "(codetexte.sh); eval und schritt (raw/schritt.sh) mit dem letzten Argument; -c-weit: jedes Wort -c nach einem Wort"
echo "bash/sh im selben Befehl (z. B. docker run --entrypoint bash <image> -c). Text: wort_lit bzw. wort_form (\$name"
echo "bleibt, andere Expansion -> ?); <dyn> wird nicht weiter zerlegt. Ort: Datei:Zeile im Bestand. Spalten: Ebene, Ort, Art, Text."
wt_jq=$(worttext_jq) || exit 2
ct_jq=$(cat <<'JQ'
[.. | objects | select(.Type == "CallExpr" and (.Args | length) > 1) | .Args as $a | ($a[0].Pos.Line | tostring) as $ln
  | ((($a[0] | wort_literal) // "") as $n | select($n == "eval" or $n == "schritt") | [$ln, $n, ($a[-1] | wort_form)]),
    (([range(0; $a | length) as $i | select((($a[$i] | wort_literal) // "") | test("(^|/)(bash|sh)$")) | $i] | first) as $b
     | select($b != null) | range($b + 1; ($a | length) - 1) as $j | select((($a[$j] | wort_literal) // "") == "-c")
     | [$ln, "-c-weit", ($a[$j + 1] | wort_form)])]
  | .[] | map(if test("[\t\n]") then "<dyn>" else . end) | join("\t")
JQ
) || exit 2
# ct_datei <ebene> <datei> <ziel> [<orte der datei>]: gibt die Code-Texte der Datei aus und haengt jeden Text ohne <dyn> als
# eine Zeile an <ziel> an, dazu Ort, Art und Text als Zeile an <ziel>.ort (Zeile n von <ziel> = Zeile n von <ziel>.ort).
ct_datei() {
  local e=$1 f=$2 z=$3 q=${4:-} ln art text ort
  local -a orte=()
  [[ -n ${q} ]] && { mapfile -t orte <"${q}" || return 2; }
  shfmt -ln bash --to-json <"${f}" >"${W}/statisch-ast.json" || { echo "FEHLER: shfmt ${f}"; return 2; }
  codetexte "${W}/statisch-ast.json" >"${W}/statisch-ct.tsv" || { echo "FEHLER: codetexte ${f}"; return 2; }
  jq -r "${wt_jq}${ct_jq}" "${W}/statisch-ast.json" >>"${W}/statisch-ct.tsv" || { echo "FEHLER: jq ${f}"; return 2; }
  while IFS=$'\t' read -r ln art text; do
    if [[ -n ${q} ]]; then ort=${orte[ln - 1]%%$'\t'*}; else ort="${f##*/}:${ln}"; fi
    printf '%s\t%s\t%s\t%s\n' "${e}" "${ort}" "${art}" "${text}" || return 2
    [[ ${text} == "<dyn>" ]] && continue
    printf '%s\n' "${text}" >>"${z}" || return 2
    printf '%s\t%s\t%s\n' "${ort}" "${art}" "${text}" >>"${z}.ort" || return 2
  done <"${W}/statisch-ct.tsv"
}
e=1
: >"${W}/statisch-texte-1.sh"; : >"${W}/statisch-texte-1.sh.ort"
for f in "${B[@]}"; do ct_datei 1 "${f}" "${W}/statisch-texte-1.sh" || fehl=1; done
while [[ -s "${W}/statisch-texte-${e}.sh" ]]; do
  if [[ ${e} -gt 5 ]]; then echo "FEHLER: mehr als 5 Ebenen"; fehl=1; break; fi
  echo "== Pipes, Ebene ${e}: e0050f-pipes.sh auf den Texten der Ebene ${e} (Zeile n = Text n, Ort siehe oben)"
  r=0; (cd "${W}" && bash /opt/lancache_ng/scratch/setup.sh/evidence/raw/e0050f-pipes.sh "statisch-texte-${e}.sh") >"${W}/statisch-pipes-${e}.tsv" || r=$?
  cat "${W}/statisch-pipes-${e}.tsv"
  echo "rc ${r}"; [[ ${r} -eq 0 ]] || fehl=1
  : >"${W}/statisch-texte-$((e + 1)).sh"; : >"${W}/statisch-texte-$((e + 1)).sh.ort"
  ct_datei $((e + 1)) "${W}/statisch-texte-${e}.sh" "${W}/statisch-texte-$((e + 1)).sh" "${W}/statisch-texte-${e}.sh.ort" || fehl=1
  e=$((e + 1))
done
echo "Ebenen mit Texten: $((e - 1))"
# Einzeltabelle: Verbraucher, die keine Regel abdeckt (Ort|Kopf|Klasse|Grund). Ort einer Code-Text-Pipe ist die Stelle
# des Texts im Bestand. F-008-Originale (e0049-*-probe.sh) sind nicht uebernommen; ihre Kopien sind .arbeit/f008-*.sh.
cat >"${W}/statisch-tabelle.txt" <<'TAB'
cmpclosure.sh:179|shfmt|LIEST|bash ist Argument von -ln (shfmt --help: -ln, --language-dialect str); ohne Datei liest shfmt stdin bis EOF
cmpstate.sh:55|shfmt|LIEST|wie cmpclosure.sh:179
e0049-wort-probe.sh:25|shfmt|LIEST|wie cmpclosure.sh:179
e0049-wort-probe.sh:38|shfmt|LIEST|wie cmpclosure.sh:179
e0047-belege.sh:138|awk|LIEST|f=... ist Argument von -v, danach nur das Programm (ohne exit): liest stdin bis EOF
e0050-gegenprobe.sh:61|awk|LIEST|wie e0047-belege.sh:138 (zweimal -v)
p1check.sh:90|awk|LIEST|Operanden Datei und -: liest die Datei, dann stdin bis EOF; Programm ohne exit
e0047-belege.sh:236|comm|LIEST|comm -23 - Datei: - ist stdin (comm --help); Spalte 1 = Zeilen nur in stdin, braucht stdin bis EOF
e0047-negcontrol.sh:188|WhileClause|LIEST|while read bis EOF; endet frueher nur mit exit 1 bei cp-Fehler, der Fehler wird gemeldet
sicherung.sh:93|gitg|LIEST|gitg = git --git-dir (Zeile 40); cat-file --batch-check liest Objektnamen von stdin (git cat-file -h)
sicherung.sh:96|gitg|LIEST|hash-object --stdin: read the object from stdin (git hash-object -h)
sicherung.sh:201|git|LIEST|update-index -z --stdin: read list of paths from standard input (git update-index -h)
sicherung.sh:206|gitg|LIEST|wie sicherung.sh:96
sicherung.sh:215|gitg|LIEST|wie sicherung.sh:96
sicherung.sh:219|gitg|LIEST|commit-tree ohne -m/-F liest die Nachricht von stdin; Messung: Nachricht des Schnappschusses = Anlass
sicherung.sh:222|gitg|LIEST|wie sicherung.sh:219
sicherung.sh:249|tar|LIEST|tar -x ohne -f liest das Archiv aus der Pipe; 0 von 300 Laeufen rc ungleich 0 (raw/e0050k-tar-probe.out)
e0050h-tar-probe.sh:15|tar|LIEST|Probe derselben Form wie sicherung.sh:249; Ergebnis 0 von 300 (raw/e0050k-tar-probe.out)
sicherung.sh:306|WhileClause|LIEST|while read -d '' bis EOF, kein break
e0050e-buildtools-lauf.sh:80|bash|LIEST-EIN-WERT|printf schreibt S einmal; die fd-Probe liest es (raw/e0049-fd-probe.out Zeile 38: [S]), also vor ihrem Ende
e0050e-buildtools-lauf.sh:81|docker|LIEST-EIN-WERT|docker run -i reicht stdin an die fd-Probe; Ausgabe gleich raw/e0049-fd-probe.out ([S] gelesen)
e0050e-race.sh:8|Block|LIEST-NICHT|gewollt: misst die Race (F-008)
f008-e0049-fd-probe.sh:17|Block|LIEST|cat liest bis EOF
f008-e0049-fd-probe.sh:18|Block|LIEST|cat /dev/stdin liest bis EOF
f008-e0049-fd-probe.sh:19|Block|LIEST-EIN-WERT|read bis Zeilenende; Erzeuger printf schreibt einmal, bevor read endet
f008-e0049-fd-probe.sh:21|Block|LIEST-EIN-WERT|wie f008-e0049-fd-probe.sh:19
f008-e0049-fd-probe.sh:22|Block|LIEST-EIN-WERT|wie f008-e0049-fd-probe.sh:19
f008-e0049-fd-probe.sh:25|Block|LIEST-EIN-WERT|wie f008-e0049-fd-probe.sh:19
f008-e0049-fd-probe.sh:26|Block|LIEST-EIN-WERT|wie f008-e0049-fd-probe.sh:19
f008-e0049-fd-probe.sh:27|Block|LIEST-EIN-WERT|read -d u; wie f008-e0049-fd-probe.sh:19
f008-e0049-fd-probe.sh:28|Block|LIEST|mapfile liest bis EOF
f008-e0049-fd-probe.sh:32|Block|LIEST|cat >/dev/null leert die Pipe
f008-e0049-fd-probe.sh:34|Block|LIEST|cat >/dev/null leert die Pipe
f008-e0049-fd-probe.sh:45|Block|LIEST|cat >/dev/null leert die Pipe
f008-e0049-fd-probe.sh:48|Block|LIEST|$(cat) liest die Pipe (Messung P)
f008-e0049-fd-probe.sh:49|Block|LIEST|Messung P
f008-e0049-fd-probe.sh:50|Block|LIEST|Messung P
f008-e0049-fd-probe.sh:51|Block|LIEST|<(cat) liest die Pipe (Messung P)
f008-e0049-fd-probe.sh:52|Block|LIEST|cat >/dev/null leert die Pipe
f008-e0049-fd-probe.sh:53|Block|LIEST|cat >/dev/null leert die Pipe
f008-e0049-fd-probe.sh:54|Block|LIEST|cat >/dev/null leert die Pipe
f008-e0049-fd-probe.sh:55|Block|LIEST|cat >/dev/null leert die Pipe
f008-e0049-fd-probe.sh:56|Block|LIEST|cat >/dev/null leert die Pipe
f008-e0049-fd-probe.sh:59|Block|LIEST|< <(cat) liest die Pipe (Messung P)
f008-e0049-fd-probe.sh:62|echo|LIEST|echo "$(cat)" liest die Pipe (Messung P)
f008-e0049-fd-probe.sh:68|f_hdoc|LIEST|f_hdoc: $(cat) im Heredoc liest die Pipe (Messung P)
f008-e0049-fd-probe.sh:73|f_hdoc_block|LIEST|f_hdoc_block: Messung HP
f008-e0049-fd-probe.sh:80|f_bg_pipe|LIEST|f_bg_pipe: cat & liest die Pipe (Messung [P])
e0049-fd-probe.sh:12|Block|LIEST|cat liest bis EOF
e0049-fd-probe.sh:13|Block|LIEST|cat /dev/stdin liest bis EOF
e0049-fd-probe.sh:14|Block|LIEST-EIN-WERT|read bis Zeilenende; Erzeuger printf schreibt einmal, bevor read endet
e0049-fd-probe.sh:16|Block|LIEST-EIN-WERT|wie e0049-fd-probe.sh:14
e0049-fd-probe.sh:17|Block|LIEST-EIN-WERT|wie e0049-fd-probe.sh:14
e0049-fd-probe.sh:20|Block|LIEST-EIN-WERT|wie e0049-fd-probe.sh:14
e0049-fd-probe.sh:21|Block|LIEST-EIN-WERT|wie e0049-fd-probe.sh:14
e0049-fd-probe.sh:22|Block|LIEST-EIN-WERT|read -d u; wie e0049-fd-probe.sh:14
e0049-fd-probe.sh:23|Block|LIEST|mapfile liest bis EOF
e0049-fd-probe.sh:27|Block|LIEST-NICHT|[[ -t ]] liest nicht: Race (F-008-Original, nicht uebernommen)
e0049-fd-probe.sh:29|Block|LIEST-NICHT|wie e0049-fd-probe.sh:27
e0049-fd-probe.sh:40|Subshell|LIEST-NICHT|( f_exec ) liest /dev/null, nicht die Pipe (Messung): Race (F-008-Original)
e0049-fd-probe.sh:43|Block|LIEST|$(cat) liest die Pipe (Messung P)
e0049-fd-probe.sh:44|Block|LIEST|Messung P
e0049-fd-probe.sh:45|Block|LIEST|Messung P
e0049-fd-probe.sh:46|Block|LIEST|<(cat) liest die Pipe (Messung P)
e0049-fd-probe.sh:47|Block|LIEST-NICHT|Messung H: Pipe ungelesen, Race (F-008-Original)
e0049-fd-probe.sh:48|Block|LIEST-NICHT|wie e0049-fd-probe.sh:47
e0049-fd-probe.sh:49|Block|LIEST-NICHT|wie e0049-fd-probe.sh:47
e0049-fd-probe.sh:50|Block|LIEST-NICHT|wie e0049-fd-probe.sh:47
e0049-fd-probe.sh:51|Block|LIEST-NICHT|wie e0049-fd-probe.sh:47
e0049-fd-probe.sh:54|Block|LIEST|< <(cat) liest die Pipe (Messung P)
e0049-fd-probe.sh:57|echo|LIEST|echo "$(cat)" liest die Pipe (Messung P)
e0049-fd-probe.sh:63|f_hdoc|LIEST|f_hdoc: $(cat) im Heredoc liest die Pipe (Messung P)
e0049-fd-probe.sh:68|f_hdoc_block|LIEST|f_hdoc_block: Messung HP
e0049-fd-probe.sh:75|f_bg_pipe|LIEST|f_bg_pipe: cat & liest die Pipe (Messung [P])
TAB
echo "== Einordnung jedes Verbraucher-Glieds (Glied >= 2), Ebene 0 und alle Code-Text-Ebenen"
echo "Regeln: head; grep mit -q/-m/-l/-L bzw. --quiet/--silent/--max-count/--files-with-matches/--files-without-match;"
echo "sed mit Befehl q/Q; awk mit exit -> ENDET-VOR-EOF. Filterkopf (sort uniq cut tr wc paste tail comm jq shfmt awk gawk"
echo "sed grep egrep fgrep cat tee) mit stdin pipe und Rest 0 (kein moeglicher Datei-Operand, e0050f-pipes.sh) -> LIEST."
echo "Sonst Einzeltabelle (Ort und Kopf); ohne Eintrag UNKLASSIFIZIERT. pipefail: Datei bzw. bei eval/schritt/trap die"
echo "Datei des Texts (gleiche Shell), bei -c/-c-weit/flock-c der Text selbst (eigene Shell)."
awk -F'\t' '$2 == "PIPEFAIL" {f = $1; sub(/.*\//, "", f); print f "\t" $3}' "${W}/statisch-pipes-0.tsv" >"${W}/statisch-pf.tsv"
# Verbraucher je Ebene: Ort, Kopf, stdin, Rest, pipefail, Text, Ebene
awk -F'\t' -v OFS='\t' '$2 == "PIPEFAIL" {f = $1; sub(/.*\//, "", f); pf[f] = $3; next}
  {split($3, g, " "); split(g[2], n, "/"); if (n[1] + 0 < 2) next
   f = $1; sub(/.*\//, "", f); z = $4; sub(/^Zeile /, "", z)
   print f ":" z, $5, substr($6, 7), substr($7, 6), pf[f], $9, 0}' "${W}/statisch-pipes-0.tsv" >"${W}/statisch-verbraucher.tsv"
for ((i = 1; i < e; i++)); do
  awk -F'\t' -v OFS='\t' -v e="${i}" 'FILENAME == ARGV[1] {pf[$1] = $2; next}
    FILENAME == ARGV[2] {o[FNR] = $1; a[FNR] = $2; t[FNR] = $3; next}
    $2 == "PIPEFAIL" {next}
    {split($3, g, " "); split(g[2], n, "/"); if (n[1] + 0 < 2) next
     z = $4; sub(/^Zeile /, "", z); f = o[z]; sub(/:.*/, "", f)
     p = (a[z] ~ /^(schritt|eval|trap)$/) ? pf[f] : ((t[z] ~ /pipefail/) ? "ja" : "nein")
     print o[z], $5, substr($6, 7), substr($7, 6), p, $9, e}' \
    "${W}/statisch-pf.tsv" "${W}/statisch-texte-${i}.sh.ort" "${W}/statisch-pipes-${i}.tsv" >>"${W}/statisch-verbraucher.tsv"
done
echo "Ergebnis je Verbraucher (Klasse, Ort, Kopf, stdin, Rest, pipefail, Ebene, Text; Grund aus der Einzeltabelle):"
awk -F'\t' -v OFS='\t' 'FILENAME == ARGV[1] {split($0, x, "|"); k[x[1] "\t" x[2]] = x[3]; g[x[1] "\t" x[2]] = x[4]; next}
  {ort = $1; kopf = $2; q = $3; rn = $4; t = $6; c = ""; grund = ""
   if (kopf == "head") c = "ENDET-VOR-EOF"
   else if (kopf ~ /^(grep|egrep|fgrep)$/ && t ~ /[[:space:]](-[a-zA-Z]*[qmlL]|--(quiet|silent|max-count|files-with-matches|files-without-match))/) c = "ENDET-VOR-EOF"
   else if (kopf == "sed" && t ~ /(^|[;'"'"'[:space:]])[0-9]*[qQ]([;'"'"'[:space:]]|$)/) c = "ENDET-VOR-EOF"
   else if (kopf ~ /^(awk|gawk)$/ && t ~ /exit/) c = "ENDET-VOR-EOF"
   else if (kopf ~ /^(sort|uniq|cut|tr|wc|paste|tail|comm|jq|shfmt|awk|gawk|sed|grep|egrep|fgrep|cat|tee)$/ && q == "pipe" && rn == "0") c = "LIEST"
   else if ((ort "\t" kopf) in k) {c = k[ort "\t" kopf]; grund = g[ort "\t" kopf]; benutzt[ort "\t" kopf] = 1}
   else c = "UNKLASSIFIZIERT"
   z = c OFS ort OFS kopf OFS q OFS $4 OFS $5 OFS $7 OFS t; if (grund != "") z = z OFS grund; print z}
  END {for (y in k) if (!(y in benutzt)) print "TABELLE-OHNE-VERBRAUCHER", y > "/dev/stderr"}' \
  "${W}/statisch-tabelle.txt" "${W}/statisch-verbraucher.tsv" >"${W}/statisch-einordnung.tsv" 2>"${W}/statisch-tabelle-rest.txt" || fehl=1
sort -t$'\t' -k2,2V -k3,3 -k7,7 "${W}/statisch-einordnung.tsv"
echo "Zusammenfassung:"
cut -f1 "${W}/statisch-einordnung.tsv" | sort | uniq -c
echo "Nicht LIEST/LIEST-EIN-WERT:"
awk -F'\t' '$1 != "LIEST" && $1 != "LIEST-EIN-WERT" {print $1 "\t" $2 "\t" $3}' "${W}/statisch-einordnung.tsv" | sort -t$'\t' -k2,2V
echo "Tabelleneintraege ohne Verbraucher (muss leer sein):"
sort "${W}/statisch-tabelle-rest.txt"
n=$(awk -F'\t' '$1 == "UNKLASSIFIZIERT"' "${W}/statisch-einordnung.tsv" | wc -l) || fehl=1
[[ ${n} -eq 0 && ! -s "${W}/statisch-tabelle-rest.txt" ]] || { echo "FEHLER: ${n} unklassifiziert bzw. Tabellenrest"; fehl=1; }
rm -- "${W}/statisch-sc.out" "${W}/statisch-pipes-"*.tsv "${W}/statisch-texte-"* "${W}/statisch-ast.json" "${W}/statisch-ct.tsv" \
  "${W}/statisch-tabelle.txt" "${W}/statisch-pf.tsv" "${W}/statisch-verbraucher.tsv" "${W}/statisch-einordnung.tsv" \
  "${W}/statisch-tabelle-rest.txt"
exit "${fehl}"
