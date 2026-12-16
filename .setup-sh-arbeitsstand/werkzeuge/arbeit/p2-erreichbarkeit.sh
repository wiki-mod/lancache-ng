#!/usr/bin/env bash
# Entwurf: Erreichbarkeit je setup.sh-Befehl aus Spalte 17 (callers) und den Fällen des Dispatchers (AST). Nur lesend.
# Aufruf: bash .arbeit/p2-erreichbarkeit.sh <D> <W> <NEUSTART.tsv>
#   schreibt <W>/erreichbarkeit.tsv (je Einheit: Befehle) und <W>/befehle.tsv (je Befehl: Zahlen, Neustarts, externe Starter)
# rc 1: Neustart-Tabelle passt nicht zum Code; rc 2: Eingabe- oder Werkzeugfehler; rc >= 1 auch bei unausgewertetem
# rc != 0 eines Befehls oder stderr-Zeile (pruef-stderr.sh, Log in <W>, am Ende geloescht).
set -u
D=$1 W=$2 NT=$3
INV=${D}/inventory.tsv SRC=${D}/baseline/setup.sh
export TMPDIR=/opt/lancache_ng/scratch/setup.sh/.arbeit/tmp
mkdir -p "${W:?}" || exit 2
PRUEF_AUFRAEUMEN="${W}/lauf-stderr.log"
# shellcheck source=SCRIPTDIR/../evidence/raw/pruef-stderr.sh
source /opt/lancache_ng/scratch/setup.sh/evidence/raw/pruef-stderr.sh "${W}/lauf-stderr.log" || exit 2
[[ -f "${NT}" ]] || { echo "FEHLER: Neustart-Tabelle fehlt: ${NT}"; exit 2; }
shfmt -ln bash --to-json <"${SRC}" >"${W}/ast.json" || { echo "FEHLER: shfmt"; exit 2; }
# Dispatcher-Fälle: der einzige case mit mehr als drei Fällen im Bereich von I-0444
bereich=$(awk -F'\t' '$1=="I-0444"{print $3, $4}' "${INV}") || { echo "FEHLER: awk I-0444"; exit 2; }
read -r dfrom dto <<<"${bereich}"
[[ -n "${dfrom:-}" && -n "${dto:-}" ]] || { echo "FEHLER: I-0444 fehlt"; exit 2; }
jq -r --argjson a "${dfrom}" --argjson b "${dto}" '
  [.. | objects | select(.Type=="CaseClause" and .Pos.Line>=$a and .Pos.Line<=$b and (.Items|length)>3)] as $c
  | if ($c|length)!=1 then error("Dispatcher-case nicht eindeutig: \($c|length)") else $c[0] end
  | .Items[]
  | [ ([.Patterns[] | [.Parts[]? | .Value // ("<"+.Type+">")] | join("")] | join("|")),
      (.Pos.Line|tostring), (.End.Line|tostring),
      ( (.Stmts|last|.Cmd.Args[0].Parts[0].Value? // "-") ),
      ( [.. | objects | select(.Type=="CallExpr") | .Args[0].Parts[0].Value?] | map(select(.=="exit")) | length | tostring ) ]
  | join("\t")' "${W}/ast.json" >"${W}/faelle.tsv" || { echo "FEHLER: jq Fälle"; exit 2; }
caseline=$(jq -r --argjson a "${dfrom}" --argjson b "${dto}" '[.. | objects | select(.Type=="CaseClause" and .Pos.Line>=$a and .Pos.Line<=$b and (.Items|length)>3) | .Pos.Line, .End.Line] | map(tostring) | join(" ")' "${W}/ast.json")
read -r cfrom cto <<<"${caseline}"
# Vor dem case: genau zwei if-Blöcke (ohne Argument → print_usage; "<befehl> --help" → print_command_help)
jq -r --argjson a "${dfrom}" --argjson b "${cfrom}" '[.. | objects | select(.Type=="IfClause" and .Pos.Line>=$a and .Pos.Line<$b) | "\(.Pos.Line)\t\(.End.Line)"] | if length!=2 then error("if-Bloecke vor dem case: \(length)") else .[] end' "${W}/ast.json" >"${W}/vorher.tsv" || { echo "FEHLER: jq if-Bloecke"; exit 2; }
{ read -r i1a i1b; read -r i2a i2b; } <"${W}/vorher.tsv"
# Neustart-Tabelle gegen den Code: Unterbefehl als Wort in der Textzeile ("weitergereicht": "$@" dort);
# Vollständigkeit: jede Aufrufstelle der Kettenglieder und jeder ?-Eintrag von I-0444 kommt in der Tabelle vor
awk -F'\t' '
 FNR==1 { datei++ }
 datei==1 { txt[FNR]=$0; next }
 datei==2 && FNR>1 { c17[$1]=$17; next }
 datei==3 && FNR>1 {
   nz++; if ($3=="weitergereicht") { if (index(txt[$4], "\"$@\"")==0) { print "NEUSTART-FEHLER\t\"$@\" nicht in Zeile " $4 " (" $1 ")"; f=1 } }
   else if (txt[$4] !~ ("(^|[ (\"])" $3 "([ )\"]|$)")) { print "NEUSTART-FEHLER\t" $3 " nicht als Wort in Zeile " $4 " (" $1 ")"; f=1 }
   st[$1]=1; n=split($2, k, ">"); for (i=1;i<=n;i++) if (k[i]!="-") { glied[k[i]]=1; split(k[i], b, "@"); gid[b[1]]=1 }
   split($1, b, "@"); if ($2=="-") ziel[$1]=1; else ziel[k[n]]=1
   next }
 END {
   # jede Aufrufstelle eines Kettenglieds ist Tabellenzeile oder selbst Kettenglied
   for (g in gid) { n=split(c17[g], e, ";"); for (i=1;i<=n;i++) if (!(e[i] in st) && !(e[i] in glied)) { print "NEUSTART-FEHLER\tAufrufstelle " e[i] " von " g " fehlt"; f=1 } }
   # jeder ?-Eintrag von I-0444 ist Ende einer Kette oder direkte Stelle
   n=split(c17["I-0444"], e, ";"); for (i=1;i<=n;i++) if (e[i] ~ /^\?/ && !(substr(e[i],2) in ziel)) { print "NEUSTART-FEHLER\t" e[i] " an I-0444 ohne Tabellenzeile"; f=1 }
   print "Neustart-Tabelle: " nz " Zeilen geprüft"
   exit f }' "${SRC}" "${INV}" "${NT}" || exit $?
awk -F'\t' -v OFS='\t' -v W="${W}" -v CFROM="${cfrom}" -v CTO="${cto}" -v DFROM="${dfrom}" -v DTO="${dto}" \
    -v I1A="${i1a}" -v I1B="${i1b}" -v I2A="${i2a}" -v I2B="${i2b}" '
 FNR==1 { datei++ }
 # 1: inventory.tsv
 datei==1 && FNR>1 {
   kind[$1]=$2; von[$1]=$3+0; bis[$1]=$4+0; sym[$1]=$5; ids[++nid]=$1
   if ($2=="TOP" && $4+0 < DFROM) gem[$1]=1
   if ($2=="TOP" && $3+0 > DTO) nach[$1]=1
   n=split($17, e, ";")
   for (i=1;i<=n;i++) {
     x=e[i]; f=""
     if (x ~ /^[&?]I-[0-9]+@[0-9]+$/) { f=substr(x,1,1); x=substr(x,2) }
     if (x ~ /^I-[0-9]+@[0-9]+$/) {
       split(x, b, "@")
       if ($1=="I-0444") { neu_ein[b[1] "@" b[2]]=1; continue }   # Neustart von setup.sh: über die Neustart-Tabelle
       ne++; ev[ne]=b[1]; el[ne]=b[2]+0; ez[ne]=$1; ef[ne]=f
     } else if (x ~ /^proz:I-[0-9]+@[0-9]+:[a-z][a-z-]*$/) {
       # Form 8 (E-0050 §16): Stelle und Unterbefehl stehen in Spalte 17 selbst, nicht in der Neustart-Tabelle
       split(x, t, ":"); split(t[2], b, "@"); nn++; ns[nn]=t[2]; nu[nn]=t[3]; nsu[nn]=b[1]; nsl[nn]=b[2]+0; nproz++
     } else if (x ~ /^(unit|ext):/ || x=="cli") extern[++nex]=x
     else if (x!="start" && x!="-" && x!="") { print "FEHLER: unbekannter callers-Eintrag " $1 " " x; fehler=1 }
   }
   next }
 # 2: Fälle
 datei==2 { nf++; fp[nf]=$1; fv[nf]=$2+0; fb[nf]=$3+0; fl[nf]=$4; fx[nf]=$5+0; next }
 # 3: Neustart-Tabelle: stelle (I-NNNN@L) kette unterbefehl textzeile
 datei==3 && FNR>1 { nn++; ns[nn]=$1; nu[nn]=$3; split($1,b,"@"); nsu[nn]=b[1]; nsl[nn]=b[2]+0; next }
 function reset(  k){ split("", R); split("", Q); qh=1; qt=0 }
 function push(u){ if (!(u in R)) { R[u]=1; Q[++qt]=u } }
 function lauf(  u, i){ while (qh<=qt) { u=Q[qh++]; for (i=1;i<=ne;i++) if (ev[i]==u && u!="I-0444") push(ez[i]) } }
 function aus_dispatcher(a, b,  i){ for (i=1;i<=ne;i++) if (ev[i]=="I-0444" && el[i]>=a && el[i]<=b) push(ez[i]) }
 function befehl(name, a, b, durch,   u, n, j, s, m, t, k, nt, sep){
   reset(); for (u in gem) push(u); push("I-0444"); aus_dispatcher(a, b)
   if (durch) for (u in nach) push(u)
   lauf()
   # Befehlsnamen mit mehreren Mustern sind mit | verbunden; Trennzeichen der Liste ist das Komma
   n=0; for (u in R) { n++; sep=((u in wer) ? "," : ""); wer[u]=wer[u] sep name }
   s=""; for (j=1;j<=nn;j++) if ((nsu[j] in R)) s=s (s==""?"":",") nu[j] "@" ns[j]
   m=""; for (j=1;j<=nex;j++) { if (extern[j]=="cli") continue; nt=split(extern[j], t, ":"); k=t[nt]; if (index("|" name "|", "|" k "|")) m=m (m==""?"":",") extern[j] }
   cnt[name]=n; neu[name]=(s==""?"-":s); ext[name]=(m==""?"-":m); order[++no]=name
 }
 END {
   if (nf<3) { print "FEHLER: zu wenige Fälle"; exit 2 }
   # Vor dem case, aus dem AST: erster if-Block (ohne Argument), zweiter ("<befehl> --help")
   befehl("(ohne Argument)", I1A, I1B, 0)
   befehl("(<befehl> --help)", I2A, I2B, 0)
   for (i=1;i<=nf;i++) {
     durch = (fx[i]==0 && fl[i]!="die")
     befehl(fp[i], fv[i], fb[i], durch)
     if (durch) durchfall=durchfall (durchfall==""?"":" ") fp[i]
   }
   # Nur-hier: Einheit von genau einem Befehl erreicht
   for (u in wer) if (wer[u] !~ /,/) nur[wer[u]]++
   for (j=1;j<=no;j++) print order[j], cnt[order[j]], nur[order[j]]+0, neu[order[j]], ext[order[j]] > (W "/befehle.tsv")
   for (j=1;j<=nid;j++) { u=ids[j]; print u, kind[u], sym[u], (u in wer ? wer[u] : "-") > (W "/erreichbarkeit.tsv") }
   print "Fälle " nf ", durchfallend: " durchfall ", Kanten " ne ", externe Einträge " nex ", Neustart-Stellen " nn " (davon proz aus Spalte 17: " nproz+0 ")"
   exit fehler
 }' "${INV}" "${W}/faelle.tsv" "${NT}"
