#!/usr/bin/env bash
# Gegenprobe Spalte 17 (direkt und &) auf einem zweiten Weg: shfmt-AST der Baseline, Funktionsnamen und Zeilenbereiche
# aus den Pass-1-Spalten 1-5. Liest weder Spalte 10 noch cmpcalls oder dessen Tabellen. Nur lesend.
# Aufruf: bash evidence/raw/e0050-gegenprobe.sh <D> <W>   (E-0050 §13; schreibt <W>/ast-kanten.tsv, <W>/spalte17-kanten.tsv, Unterschiede nach stdout)
set -u -o pipefail  # pipefail: Fehler von grep in der Pipeline der Textsuche (Teil 2) wird sichtbar
D=$1 W=$2
INV=${D}/inventory.tsv SRC=${D}/baseline/setup.sh
export TMPDIR=/opt/lancache_ng/scratch/setup.sh/.arbeit/tmp LC_ALL=C
mkdir -p "${W:?}" || exit 2
shfmt -ln bash --to-json <"${SRC}" >"${W}/ast.json" || { echo "FEHLER: shfmt"; exit 2; }
# Jedes Wort jedes CallExpr: Zeile des Befehlsworts, Index, Zeile des Worts, Literalwert (leer, wenn nicht rein literal)
jq -r '
  def lit: if .Type=="Lit" then .Value
           elif .Type=="SglQuoted" then .Value
           elif .Type=="DblQuoted" then ([.Parts[]? | lit] | if all(.!=null) then join("") else null end)
           else null end;
  def wort: [.Parts[]? | lit] | if length>0 and all(.!=null) then join("") else null end;
  ( .. | objects | select(.Type=="CallExpr" and (.Args|length)>0)
    | (.Args[0].Pos.Line) as $l
    | .Args | to_entries[]
    | [ ($l|tostring), (.key|tostring), (.value.Pos.Line|tostring), ((.value|wort) // "") ] ),
  # declare/local/export usw.: nackte Namen und Werte sind Wörter, kein Befehlswort (Index 1)
  ( .. | objects | select(.Type=="DeclClause") | .Args[]? | select(.Naked==true)
    | [ (.Pos.Line|tostring), "1", (.Pos.Line|tostring), (.Name.Value // ((.Value|wort) // "")) ] ),
  # Elemente von Array-Zuweisungen (x=(...)) sind Wörter (Index 1)
  ( .. | objects | select(.Array? != null) | .Array.Elems[]? | select(.Value != null)
    | [ (.Value.Pos.Line|tostring), "1", (.Value.Pos.Line|tostring), ((.Value|wort) // "") ] )
  | join("\t")' "${W}/ast.json" >"${W}/woerter.tsv" || { echo "FEHLER: jq"; exit 2; }
awk -F'\t' -v OFS='\t' -v A="${W}/ast-kanten.tsv" -v S="${W}/spalte17-kanten.tsv" '
 FNR==1 { datei++ }
 datei==1 && FNR>1 {
   nu++; uid[nu]=$1; uv[nu]=$3+0; ub[nu]=$4+0
   if ($2=="FUNC" || $2=="NFUNC") fid[$5]=$1
   # Spalte 17: nur direkte und &-Einträge, ? und Einstiege bleiben außen vor
   n=split($17, e, ";")
   for (i=1;i<=n;i++) if (e[i] ~ /^&?I-[0-9]+@[0-9]+$/) print $1, e[i] > S
   next }
 # innerste Einheit: verschachtelte Funktionen (NFUNC) liegen im Bereich ihrer äußeren
 function einheit(z,   i, r, w){ r="KEINE"; w=-1; for (i=1;i<=nu;i++) if (z>=uv[i] && z<=ub[i] && (w<0 || ub[i]-uv[i]<w)) { r=uid[i]; w=ub[i]-uv[i] } return r }
 datei==2 {
   if ($4=="" || !($4 in fid)) next
   if ($2==0) print fid[$4], einheit($1+0) "@" $1 > A
   else       print fid[$4], "&" einheit($3+0) "@" $3 > A
 }' "${INV}" "${W}/woerter.tsv" || exit 2
sort -u "${W}/ast-kanten.tsv" -o "${W}/ast-kanten.tsv" || exit 2
sort -u "${W}/spalte17-kanten.tsv" -o "${W}/spalte17-kanten.tsv" || exit 2
n_ast=$(wc -l <"${W}/ast-kanten.tsv") || exit 2; n_17=$(wc -l <"${W}/spalte17-kanten.tsv") || exit 2
printf 'AST-Kanten: %s  Spalte-17-Kanten (direkt und &): %s\n' "${n_ast}" "${n_17}" || exit 2
comm -23 "${W}/ast-kanten.tsv" "${W}/spalte17-kanten.tsv" >"${W}/nur-ast.tsv" || exit 2
comm -13 "${W}/ast-kanten.tsv" "${W}/spalte17-kanten.tsv" >"${W}/nur-17.tsv" || exit 2
n=$(wc -l <"${W}/nur-ast.tsv") || exit 2; printf 'nur im AST: %s\n' "${n}" || exit 2; cat "${W}/nur-ast.tsv" || exit 2
n=$(wc -l <"${W}/nur-17.tsv") || exit 2; printf 'nur in Spalte 17: %s\n' "${n}" || exit 2; cat "${W}/nur-17.tsv" || exit 2
# Teil 2, Textsuche je FUNC/NFUNC-Name (grep -nw): sieht Namen auch in Strings, Heredocs und Trap-Texten,
# die das AST nicht als Wort liefert. Abgezogen werden Definition, Kommentarzeilen, Zeilen mit einer AST-Kante
# zu diesem Ziel und Zeilen der Kandidatentabelle; jeder Rest muss in der Klassentabelle stehen und seine Klasse
# am Code erfüllen. Jede unerklärte Zeile kann ein Aufruf sein, den beide Wege übersehen.
KL=${D}/evidence/raw/p2-grep-rest-klassen.tsv DYN=${D}/evidence/raw/p2-dyn-kandidaten.tsv
[[ -f "${KL}" && -f "${DYN}" ]] || { echo "FEHLER: Klassen- oder Kandidatentabelle fehlt"; exit 2; }
awk -F'\t' 'NR>1 && ($2=="FUNC"||$2=="NFUNC"){print $1"\t"$5}' "${INV}" >"${W}/funcs.tsv" || exit 2
while IFS=$'\t' read -r id f; do
  grep -nw -- "${f}" "${SRC}" | awk -v id="${id}" -v f="${f}" '{ l=$0; sub(/:.*/, "", l); t=$0; sub(/^[0-9]+:/, "", t); print id "\t" f "\t" l "\t" t }' \
    || { echo "FEHLER: Textsuche ${f}" >&2; exit 2; }  # stdout der Schleife ist treffer.tsv
done <"${W}/funcs.tsv" >"${W}/treffer.tsv"
jq -r '.. | objects | select(.Hdoc? != null and .Hdoc != null) | "\(.Hdoc.Pos.Line)\t\(.Hdoc.End.Line)"' "${W}/ast.json" >"${W}/hdoc.tsv" || exit 2
awk -F'\t' -v OFS='\t' -v R="${W}/rest.tsv" '
 FILENAME==ARGV[1] { z=$2; sub(/^&/, "", z); split(z, b, "@"); ok[$1 SUBSEP b[2]]=1; next }
 FILENAME==ARGV[2] { if (FNR>1 && $8 ~ /^I-/) { ok[$8 SUBSEP $6]=1; if ($9!="-") ok[$8 SUBSEP $9]=1 } next }
 FILENAME==ARGV[3] { hv[++nh]=$1+0; hb[nh]=$2+0; next }
 FILENAME==ARGV[4] { if (FNR>1) { kl[$1 SUBSEP $2]=$3; nk++ } next }
 function im_hdoc(z,  i){ for (i=1;i<=nh;i++) if (z>hv[i] && z<hb[i]) return 1; return 0 }
 { nt++; t=$4
   if (t ~ /^[ \t]*#/) next
   if (t ~ ("^[ \t]*(function[ \t]+)?" $2 "[ \t]*\\(\\)")) next
   if (($1 SUBSEP $3) in ok) next
   nr++; k=$1 SUBSEP $3; print $1, $3, (k in kl ? kl[k] : "-") > R
   if (!(k in kl)) { print "UNERKLAERT", $1, $2, $3, t; f=1; next }
   gesehen[k]=1; c=kl[k]
   if (c=="ausgabetext" && t !~ ("(die|print_[a-z_]+)[ \t]+\"[^\"]*" $2)) { print "KLASSE-FALSCH", $1, $3, c; f=1 }
   else if (c=="hilfetext" && !im_hdoc($3+0)) { print "KLASSE-FALSCH", $1, $3, c; f=1 }
   else if (c=="suchmuster" && t !~ ("grep[^\x27]*\x27[^\x27]*" $2 "[^\x27]*\x27")) { print "KLASSE-FALSCH", $1, $3, c; f=1 }
   else if (c!="ausgabetext" && c!="hilfetext" && c!="suchmuster") { print "KLASSE-UNBEKANNT", $1, $3, c; f=1 } }
 END { for (k in kl) if (!(k in gesehen)) { split(k, b, SUBSEP); print "UEBERZAEHLIG", b[1], b[2]; f=1 }
   print "Textsuche: Treffer " nt+0 ", Rest nach Abzug " nr+0 ", Klassentabelle " nk+0
   exit f }' "${W}/ast-kanten.tsv" "${DYN}" "${W}/hdoc.tsv" "${KL}" "${W}/treffer.tsv"
rc2=$?
# awk endet mit 0 oder 1 (exit f); rc 2 ist ein Werkzeugfehler (z. B. Eingabedatei fehlt), kein Unterschied
[[ ${rc2} -le 1 ]] || { echo "FEHLER: awk Teil 2 rc ${rc2}"; exit 2; }
# rc 1 bei jedem Unterschied oder unerklärten Rest, sonst 0
[[ ! -s "${W}/nur-ast.tsv" && ! -s "${W}/nur-17.tsv" && "${rc2}" -eq 0 ]] || { echo "Ende: UNTERSCHIEDE"; exit 1; }
echo "Ende: gleich" || exit 2
