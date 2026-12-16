#!/usr/bin/env bash
# Gesamtprüfung Pass 1 über inventory.tsv. Nur lesend. Aufruf: bash p1check.sh <scratch-dir> <maincheckout>
set -u
D=$1; M=$2
ERRLOG=$(mktemp) || exit 2
PT=$(mktemp -d) || exit 2
PRUEF_AUFRAEUMEN="${ERRLOG} ${PT}"
# shellcheck source=SCRIPTDIR/pruef-stderr.sh
source "$(dirname "${BASH_SOURCE[0]}")/pruef-stderr.sh" "${ERRLOG}"
# shellcheck source=SCRIPTDIR/stdinquelle.sh
source "$(dirname "${BASH_SOURCE[0]}")/stdinquelle.sh"
wt_jq=$(worttext_jq)
sq_jq=$(stdin_quelle_jq)
INV=${D}/inventory.tsv; SRC=${D}/baseline/setup.sh
fail=0
note(){ local s="$*"; printf '%s\n' "${s%"${s##*[![:space:]]}"}"; } # Notiz ohne Leerraum am Zeilenende (Listen enden mit ' ')
bad(){ printf 'FEHLER: %s\n' "$*"; fail=1; }

note "== Baseline"
n=$(wc -l <"${SRC}"); note "wc -l baseline: ${n}"
[[ "${n}" = 11438 ]] || bad "Zeilenzahl ${n}"
b=$(git hash-object "${SRC}"); note "blob baseline: ${b}"
o=$(git -C "${M}" rev-parse origin/current_dev); ob=$(git -C "${M}" rev-parse origin/current_dev:setup.sh)
note "origin/current_dev: ${o}  setup.sh-blob: ${ob}"
[[ "${b}" = 42d7557843df1c7caa97d4917dd9741d6a77536d ]] || bad "baseline-Blob abweichend"
[[ "${ob}" = "${b}" ]] || bad "origin/current_dev:setup.sh weicht von baseline ab"

note "== Format"
awk -F'\t' 'NF!=26{print "FEHLER: Spaltenzahl Zeile "NR": "NF; e=1} END{print "Zeilen gesamt (inkl. Kopf): "NR; exit e}' "${INV}" || fail=1
# Ein Tab am Zeilenende ist das leere Feld notes; Leerraum am Rand eines Felds ist ein Fehler (E-0050, .gitattributes)
awk -F'\t' '{for(i=1;i<=NF;i++) if($i ~ /^[ \r]|[ \r]$/){print "FEHLER: Leerzeichen am Feldrand Zeile "NR" Spalte "i; e=1}} END{exit e}' "${INV}" || fail=1
awk 'index($0, "\r"){n++} END{print "CR-Zeichen: " n+0}' "${INV}"

note "== Abdeckung FUNC/TOP"
awk -F'\t' 'NR>1 && ($2=="FUNC"||$2=="TOP"){ if($3>$4){print "FEHLER: from>to "$1; x=1} if($3!=e+1){print "FEHLER: Luecke/Ueberlappung vor "$1": erwartet "e+1", ist "$3; x=1} e=$4 } END{print "abgedeckt bis "e; if(e!=11438)x=1; exit x}' "${INV}" || fail=1

note "== NFUNC innerhalb Eltern-FUNC"
awk -F'\t' 'NR>1{k[$1]=$2; f[$1]=$3; t[$1]=$4} NR>1 && $2=="NFUNC"{n[$1]=$6; nf[$1]=$3; nt[$1]=$4}
 END{for(i in n){p=n[i]; if(k[p]!="FUNC"||nf[i]<=f[p]||nt[i]>=t[p]){print "FEHLER: "i" nicht in "p; x=1} else print "ok "i" ("nf[i]"-"nt[i]") in "p" ("f[p]"-"t[p]")"} exit x}' "${INV}" || fail=1
note "NFUNC gegen alle FUNC/TOP-Bereiche (umschliessendes Element):"
awk -F'\t' 'NR>1 && ($2=="FUNC"||$2=="TOP"){id[++m]=$1; a[m]=$3; z[m]=$4} NR>1 && $2=="NFUNC"{q[$1]=$3" "$4" "$6}
 END{for(i in q){split(q[i],v," "); for(j=1;j<=m;j++) if(v[1]>=a[j]&&v[1]<=z[j]){ if(v[2]>z[j]||id[j]!=v[3]){print "FEHLER: "i" Element "id[j]; x=1} else print "ok "i" umschlossen von "id[j]} } exit x}' "${INV}" || fail=1

note "== IDs"
awk -F'\t' 'NR>1{c[$1]++} END{for(i in c) if(c[i]>1){print "FEHLER: doppelt "i; x=1} exit x}' "${INV}" || fail=1
awk -F'\t' 'NR>1 && $1 ~ /^I-/{n++; want=sprintf("I-%04d",n); if($1!=want){print "FEHLER: erwartet "want", ist "$1; x=1}} END{print "I-IDs: "n; exit x}' "${INV}" || fail=1
awk -F'\t' 'NR>1 && $1 ~ /^K-/{print "K-ID: "$1" kind="$2}' "${INV}"
awk -F'\t' 'NR>1 && $1 !~ /^(I|K)-/{print "FEHLER: unbekannte ID "$1; x=1} END{exit x}' "${INV}" || fail=1

note "== Verteilungen"
awk -F'\t' 'NR>1{print "kind="$2}' "${INV}" | sort | uniq -c
awk -F'\t' 'NR>1{print "kind="$2" p1_status="($16==""?"(leer)":$16)}' "${INV}" | sort | uniq -c
awk -F'\t' 'NR>1 && $2!="K" && $16!="READ"{print "FEHLER: p1_status "$1" = "$16; x=1} END{exit x}' "${INV}" || fail=1
# Spalte 17 (callers) prueft cmpcalls (E-0050); die uebrigen Pass-2-Felder bleiben leer, bis ihr Owner sie prueft.
note "Pass-2-Felder ohne Owner belegt (effect_transitive 18, capability 19, equiv_group 20, owner_candidate 21, disposition 24):"
awk -F'\t' 'NR>1{if($18!=""||$19!=""||$20!=""||$21!=""||$24!=""){print "FEHLER: Pass-2-Feld belegt in "$1; x=1}} END{print "geprueft"; exit x}' "${INV}" || fail=1

note "== Evidenz"
awk -F'\t' 'NR>1 && $15==""{print "FEHLER: leeres evidence "$1; x=1} END{exit x}' "${INV}" || fail=1
refs=$(awk -F'\t' 'NR>1{n=split($15,a,";"); for(i=1;i<=n;i++) print a[i]}' "${INV}" | sort -u)
while IFS= read -r r; do
  case ${r} in
    E-[0-9][0-9][0-9][0-9]) [[ -f "${D}/evidence/${r}.md" ]] || bad "Evidenzdatei fehlt: ${r}" ;;
    raw/*) [[ -f "${D}/evidence/${r}" ]] || bad "Rohquelle fehlt: ${r}" ;;
    *) bad "unbekannte Evidenzreferenz: ${r}" ;;
  esac
done <<<"${refs}"
refs_zeile=$(tr '\n' ' ' <<<"${refs}")
note "referenzierte Evidenzen: ${refs_zeile}"
for f in "${D}"/evidence/E-*.md; do e=$(basename "${f}" .md)
  grep -qx -- "${e}" <<<"${refs}" || note "nicht von Inventarzeilen referenziert: ${e}"
done

note "== calls global"
# Symbole = FUNC/NFUNC-Namen; Ausgabe je calls-Eintrag: id art name zeile from to
awk -F'\t' 'NR>1 && ($2=="FUNC"||$2=="NFUNC"){print $5}' "${INV}" | sort -u >"${PT}/p1_syms"
awk -F'\t' 'NR>1 && $10!=""{n=split($10,a,";"); for(i=1;i<=n;i++){e=a[i]; art="D"; if(substr(e,1,1)=="&"){art="R"; e=substr(e,2)} else if(substr(e,1,1)=="?"){art="Q"; e=substr(e,2)}
  p=match(e,/@[0-9]+$/); if(!p){print "FORMAT "$1" "a[i]; continue} print $1"\t"art"\t"substr(e,1,p-1)"\t"substr(e,p+1)"\t"$3"\t"$4}}' "${INV}" >"${PT}/p1_calls"
n=$(wc -l <"${PT}/p1_calls"); note "calls-Eintraege gesamt: ${n}"
grep '^FORMAT' "${PT}/p1_calls" && fail=1
awk -F'\t' '$2=="D"{d++} $2=="R"{r++} $2=="Q"{q++} END{print "direkt="d" referenz(&)="r" dynamisch(?)="q}' "${PT}/p1_calls"
# Zeile im Element und Name als Wort in der Zeile (fuer ? nur Zeile im Element)
awk -F'\t' 'NR==FNR{L[FNR]=$0; next}
 { ln=$4+0; if(ln<$5||ln>$6){print "FEHLER: ausserhalb Element "$1" "$3"@"$4; x=1; next}
   if($2=="Q") next
   s=L[ln]; nm=$3; gsub(/[][\\.^$*+?(){}|]/,"\\\\&",nm)
   if(s !~ ("(^|[^A-Za-z0-9_])" nm "([^A-Za-z0-9_]|$)")){print "FEHLER: nicht in Zeile "$1" "$3"@"$4; x=1} }
 END{exit x}' "${SRC}" "${PT}/p1_calls" || fail=1
note "Ziele ausserhalb der Inventarsymbole (extern), Anzahl Aufrufstellen:"
awk -F'\t' '$2!="Q"{print $3}' "${PT}/p1_calls" | sort | uniq -c | sort -k2 | awk 'NR==FNR{s[$1]=1; next} !($2 in s){printf "%s%s:%s", (n++ ? " " : ""), $2, $1} END{print ""}' "${PT}/p1_syms" -
note "dynamische Eintraege (?):"
awk -F'\t' '$2=="Q"{print "  "$1" ?"$3"@"$4}' "${PT}/p1_calls"

note "== Funktions-Regex"
grep -nE '^\s*(function\s+)?[A-Za-z_][A-Za-z0-9_]*\s*\(\)' "${SRC}" | sed -E 's/^([0-9]+):\s*(function\s+)?([A-Za-z_][A-Za-z0-9_]*).*/\1 \3/' >"${PT}/p1_rx"
n=$(wc -l <"${PT}/p1_rx"); note "Treffer: ${n}"
awk -F'\t' 'NR>1 && ($2=="FUNC"||$2=="NFUNC"){print $5}' "${INV}" | sort >"${PT}/p1_inv_names"
n=$(wc -l <"${PT}/p1_inv_names"); note "FUNC/NFUNC-Zeilen: ${n}"
# Definitionszeile je Inventarfunktion: Treffer im Bereich [from,to] mit gleichem Namen
awk -F'\t' 'NR==FNR{rx[NR]=$0; n=NR; next} FNR>1 && ($2=="FUNC"||$2=="NFUNC"){c=0; for(i=1;i<=n;i++){split(rx[i],v," "); if(v[2]==$5 && v[1]>=$3 && v[1]<=$4) c++} if(c!=1){print "FEHLER: "$1" "$5" Definitionstreffer im Bereich: "c; x=1}} END{exit x}' "${PT}/p1_rx" FS='\t' "${INV}" || fail=1
note "Regex-Treffer ohne Inventarfunktion:"
awk -F'\t' 'NR==FNR{if(FNR>1 && ($2=="FUNC"||$2=="NFUNC")) {nm[++k]=$5; a[k]=$3; z[k]=$4}; next}
 {split($0,v," "); hit=0; for(i=1;i<=k;i++) if(nm[i]==v[2] && v[1]>=a[i] && v[1]<=z[i]) hit=1; if(!hit) print "  "v[2]"@"v[1]}' "${INV}" "${PT}/p1_rx"
note "Rest-Treffer liegen in Element:"
awk -F'\t' 'NR==FNR{if(FNR>1 && ($2=="FUNC"||$2=="NFUNC")) {nm[++k]=$5; a[k]=$3; z[k]=$4}; if(FNR>1&&($2=="FUNC"||$2=="TOP")){id[++m]=$1; s[m]=$5; aa[m]=$3; zz[m]=$4}; next}
 {split($0,v," "); hit=0; for(i=1;i<=k;i++) if(nm[i]==v[2] && v[1]>=a[i] && v[1]<=z[i]) hit=1; if(!hit) for(j=1;j<=m;j++) if(v[1]>=aa[j]&&v[1]<=zz[j]) print "  "v[2]"@"v[1]" -> "id[j]" "s[j]" ("aa[j]"-"zz[j]")"}' "${INV}" "${PT}/p1_rx"

note "== Referenzen (&) vollstaendig: Funktionsname als Wort ausserhalb der Befehlsposition (shfmt-AST)"
# Wort = jedes Wort mit literalem Text (wort_literal, codetexte.sh); dazu Namen in declare -f/-F und jeder Name, den ein
# Feldwort mit Brace- oder Pfadexpansion ergeben kann (wort_muster, Handbuch 3.5.1/3.5.8). Soll: jedes solche Wort hat &name@zeile.
shfmt -ln bash --to-json <"${SRC}" >"${PT}/ast.json" || bad "shfmt rc $?"
awk -F'\t' '$2=="R"{print $3"@"$4}' "${PT}/p1_calls" | LC_ALL=C sort -u >"${PT}/p1_ref"
jq -r --rawfile n "${PT}/p1_syms" "${wt_jq}"'($n|split("\n")|map(select(.!=""))) as $N
 | [.. | objects | select(.Type=="CallExpr") | .Args[0]? | select(.) | "\(.Pos.Line):\(.Pos.Col)"] as $heads
 | ( (.. | objects | select(ist_wort) | select(wort_literal as $x | $x != null and ($N|index($x)))
     | select(("\(.Pos.Line):\(.Pos.Col)") as $p | ($heads|index($p))|not) | "\(wort_literal)@\(.Pos.Line)"),
   (feldwoerter | select((wort_expansion|length)>0) | select(("\(.Pos.Line):\(.Pos.Col)") as $p | ($heads|index($p))|not)
     | wort_muster as $mu | .Pos.Line as $l | $N[] | select(test($mu)) | "\(.)@\($l)"),
   (.. | objects | select(.Type=="DeclClause") | .Args[]? | select(.Naked==true and .Name) | .Name
     | select(.Value as $x | $N|index($x)) | "\(.Value)@\(.ValuePos.Line)") )' "${PT}/ast.json" | LC_ALL=C sort -u >"${PT}/p1_fnword" || bad "jq rc $?"
n=$(wc -l <"${PT}/p1_fnword"); n_ref=$(wc -l <"${PT}/p1_ref"); note "Woerter: ${n}, &-Eintraege: ${n_ref}"
wort_ohne=$(LC_ALL=C comm -23 "${PT}/p1_fnword" "${PT}/p1_ref")
if [[ -n "${wort_ohne}" ]]; then mapfile -t wo <<<"${wort_ohne}"; printf 'FEHLER: Wort ohne &-Eintrag: %s\n' "${wo[@]}"; fail=1; fi
# &-Eintraege ohne solches Wort: Befehl nach dem Wrapper write_file_atomically -- (3640) und Aufruf im trap-Text (4029, codetexte.sh)
ref_soll=$(printf '%s\n' gzip@3640 rm@4029)
ref_ist=$(LC_ALL=C comm -13 "${PT}/p1_fnword" "${PT}/p1_ref")
ref_ist_zeile=$(tr '\n' ' ' <<<"${ref_ist}"); ref_soll_zeile=$(tr '\n' ' ' <<<"${ref_soll}")
note "&-Eintraege ohne Wort: ${ref_ist_zeile}"
[[ "${ref_ist}" = "${ref_soll}" ]] || bad "&-Eintraege ohne Wort weichen ab (Soll: ${ref_soll_zeile})"
# Tilde-Expansion (Handbuch 3.5.2) liest HOME, PWD, OLDPWD, den Verzeichnisstapel oder die Benutzerdatenbank; inputs und
# effects bilden das nicht ab, daher fail-closed je Wort mit wort_expansion tilde (kontextfrei, codetexte.sh).
jq -r "${wt_jq}"'.. | objects | select(ist_wort) | select(wort_expansion | index("tilde")) | "\(.Pos.Line)\t\(wort_form)"' "${PT}/ast.json" >"${PT}/p1_tilde" || bad "jq rc $?"
n=$(wc -l <"${PT}/p1_tilde"); note "Woerter mit Tilde-Expansion: ${n}"
awk -F'\t' '{ print "FEHLER: Tilde-Expansion (3.5.2) nicht abgebildet: "$2"@"$1; x=1 } END{exit x}' "${PT}/p1_tilde" || fail=1

note "== Externe Befehle mit einem Befehlsnamen als Argument (Wrapper-Kandidaten)"
# Befehlsnamen = Inventarfunktionen, Builtins und alle externen calls-Ziele. Soll = geprueftes Paar Befehl/Argument mit Klasse.
{ cat "${PT}/p1_syms"; compgen -b; awk -F'\t' '$2!="Q"{print $3}' "${PT}/p1_calls"; } | LC_ALL=C sort -u >"${PT}/p1_cmdnames"
jq -r --rawfile n "${PT}/p1_cmdnames" "${wt_jq}"'($n|split("\n")|map(select(.!=""))) as $N
 | .. | objects | select(.Type=="CallExpr" and (.Args|length)>1) | .Args as $a
 | ($a[0] | wort_literal // "") as $c
 | select($c != "" and ($N|index($c)))
 | range(1; $a|length) as $i | ($a[$i] | wort_literal // "") as $v
 | select($v != "" and ($N|index($v))) | "\($c)\t\($v)"' "${PT}/ast.json" | LC_ALL=C sort -u >"${PT}/p1_wrap_alle" || bad "jq rc $?"
# nur externe Befehle (keine Inventarfunktion, kein Builtin) als Wrapper-Kandidaten
compgen -b | LC_ALL=C sort -u >"${PT}/p1_builtins"
cat "${PT}/p1_syms" "${PT}/p1_builtins" >"${PT}/p1_intern"
awk -F'\t' 'NR==FNR{x[$1]=1; next} !($1 in x)' "${PT}/p1_intern" "${PT}/p1_wrap_alle" >"${PT}/p1_wrap"
wrap_soll=$(printf '%s\t%s\t%s\n' \
  apt-get install Unterbefehl dnf install Unterbefehl yum install Unterbefehl \
  docker ls Unterbefehl docker ps Unterbefehl docker rm Unterbefehl \
  docker exec Container-Befehl docker curl Container-Befehl docker grep Container-Befehl \
  env docker Host-Wrapper env bash Host-Wrapper timeout systemctl Host-Wrapper timeout rc-service Host-Wrapper timeout bash Host-Wrapper \
  find . Pfad git . Pfad jq . Filter tar . Pfad | LC_ALL=C sort)
wrap_txt=$(awk -F'\t' 'NR==FNR{k[$1"\t"$2]=$3; next} {print "  "$1" "$2" -> "(($1"\t"$2) in k ? k[$1"\t"$2] : "UNGEPRUEFT")}' - "${PT}/p1_wrap" <<<"${wrap_soll}")
note "${wrap_txt}"
wrap_soll_paare=$(cut -f1,2 <<<"${wrap_soll}" | LC_ALL=C sort); wrap_ist=$(LC_ALL=C sort "${PT}/p1_wrap")
[[ "${wrap_soll_paare}" = "${wrap_ist}" ]] || bad "Wrapper-Kandidaten weichen vom geprueften Stand ab"

note "== Pflichtfelder Pass 1 und Leerwerte (Konvention 01-work-status)"
# FUNC/TOP/NFUNC: symbol, behavior, inputs, outputs, effects_direct, evidence, p1_status nie leer ('-' = keine);
# calls, vars_read, vars_written, locals nie '-' (leer = keine; Vollstaendigkeit pruefen cmpcalls/cmpclosure).
awk -F'\t' 'NR>1 && ($2=="FUNC"||$2=="TOP"||$2=="NFUNC"){
   split("5 7 8 9 14 15 16", P, " "); for(i in P) if($(P[i])=="") { print "FEHLER: Pflichtfeld leer: "$1" Spalte "P[i]; x=1 }
   split("10 11 12 13", L, " "); for(i in L) if($(L[i])=="-") { print "FEHLER: Strich statt leer: "$1" Spalte "L[i]; x=1 }
   if($2!="NFUNC" && $6!="-") { print "FEHLER: parent nicht - bei "$2": "$1; x=1 } }
 END{exit x}' "${INV}" || fail=1

note "== Positionsparameter (Handbuch 3.4.1, 3.4.2: \$1.. \$# \$@ \$*; 4.1 shift) gegen inputs"
# Verwendung je Element aus dem AST (NFUNC-Bereiche zaehlen fuer die NFUNC-Zeile); inputs '-' bei Verwendung ist FEHLER,
# ein Positionsparameter in inputs ohne Verwendung ebenso.
jq -r "${wt_jq}"'(.. | objects | select(.Type=="ParamExp") | select(.Param.Value|test("^([1-9][0-9]*|@|\\*|#)$")) | "\(.Param.Pos.Line)\t$\(.Param.Value)"),
  (.. | objects | select(.Type=="CallExpr") | .Args[0] | select(.) | select(wort_literal=="shift") | "\(.Pos.Line)\tshift")' \
  "${PT}/ast.json" >"${PT}/p1_pos" || bad "jq rc $?"
n=$(wc -l <"${PT}/p1_pos"); note "Verwendungen: ${n}"
awk -F'\t' -v I="${INV}" 'BEGIN{ while((getline r < I)>0){ split(r,f,"\t"); if(f[2]=="FUNC"||f[2]=="TOP"||f[2]=="NFUNC"){ m++; id[m]=f[1]; k[m]=f[2]; a[m]=f[3]+0; z[m]=f[4]+0; inp[f[1]]=f[8] } } }
 function deckt(s, n,   t, r, p, q){ if(s ~ /\$@|\$\*/) return 1; if(index(s,"$"n)>0 || index(s,"${"n)>0) return 1
   t=s; while(match(t,/\$[0-9]+-\$[0-9]+/)){ r=substr(t,RSTART,RLENGTH); split(r,p,"-"); q=substr(p[2],2)+0
     if(n>=substr(p[1],2)+0 && n<=q) return 1; t=substr(t,RSTART+RLENGTH) } return 0 }
 { ln=$1+0; e=""; for(i=1;i<=m;i++) if(ln>=a[i] && ln<=z[i]){ if(k[i]=="NFUNC"){e=id[i]; break} if(e=="") e=id[i] } U[e]=U[e]" "$2"@"$1
   if($2 ~ /^\$[1-9][0-9]*$/ && !deckt(inp[e], substr($2,2)+0)) N[e]=N[e]" "$2"@"$1 }
 END{ for(e in inp){ hat=(e in U); ann=(inp[e] ~ /\$([1-9]|@|\*|#|\{[1-9])/)
        if(hat && !ann){ print "FEHLER: Positionsparameter, aber keiner in inputs: "e" inputs="inp[e]" verw:"U[e]; x=1 }
        if(e in N){ print "FEHLER: verwendeter Positionsparameter fehlt in inputs: "e N[e]" inputs="inp[e]; x=1 }
        if(!hat && ann){ print "FEHLER: inputs nennt Positionsparameter ohne Verwendung: "e" inputs="inp[e]; x=1 } }
      exit x }' "${PT}/p1_pos" || fail=1

el_awk='BEGIN{ while((getline r < I)>0){ split(r,f,"\t"); if(f[2]=="FUNC"||f[2]=="TOP"||f[2]=="NFUNC"){ m++; id[m]=f[1]; k[m]=f[2]; a[m]=f[3]+0; z[m]=f[4]+0; inp[f[1]]=f[8]; eff[f[1]]=f[14] } } }
 function elem(ln,   i,e){ e=""; for(i=1;i<=m;i++) if(ln>=a[i] && ln<=z[i]){ if(k[i]=="NFUNC") return id[i]; if(e=="") e=id[i] } return e }'
note "== fd-0-Lesestellen (stdinquelle.sh fd0_stellen: read/mapfile/readarray ohne -u oder mit -u 0, Wort /dev/stdin oder /dev/fd/0, -t 0): Quelle aus stdin_quelle; GEERBT -> inputs:stdin"
# fd 0 ist stdin (Handbuch 3.6): jede Form, die fd 0 liest, geht ueber denselben Owner; fd 0 erscheint nie als 'fd 0' in inputs.
jq -r "${sq_jq}"'. as $root | fd0_stellen
 | . as [$p, $ln, $form] | stdin_quelle($root; $p) as $q
 | [($ln|tostring), $form, (if $q=="GEERBT" then "stdin" elif $q=="pipe" then "pipeline" elif $q=="async" then "async" else "umleitung" end)] | @tsv' \
  "${PT}/ast.json" >"${PT}/p1_stdin" || bad "jq rc $?"
n=$(wc -l <"${PT}/p1_stdin"); arten=$(awk -F'\t' '{ f=($2 ~ /^(read|mapfile|readarray)/) ? "read/mapfile" : $2; c[f":"$3]++ } END{ for(k in c) print c[k]" "k }' "${PT}/p1_stdin" | sort -k2 | paste -sd' ')
note "Stellen: ${n} (${arten})"
andere=$(awk -F'\t' '$2 !~ /^(read|mapfile|readarray)$/{printf "%s@%s(%s) ", $2, $1, $3}' "${PT}/p1_stdin")
note "Stellen ausser read/mapfile: ${andere}"
awk -F'\t' -v I="${INV}" "${el_awk}"'
 $3=="stdin"{ e=elem($1+0); if(inp[e] !~ /(^|;)stdin( |;|$)/){ print "FEHLER: "$2"@"$1" liest geerbtes stdin, inputs ohne stdin: "e; x=1 } }
 $3=="async"{ print "FEHLER: stdin-Modell bildet die Form nicht ab: "$2"@"$1" (asynchron ohne Quelle, haengt vom Aufrufer ab)"; x=1 }
 END{exit x}' "${PT}/p1_stdin" || fail=1
note "-- fail-closed: Formen, die stdin_quelle nicht abbildet (stdinquelle.sh stdin_nicht_abgebildet: exec ohne Befehl auf fd 0, coproc, N<&0/N>&0, mehrere stdin-Umleitungen an einem Befehl)"
jq -r "${sq_jq}"'stdin_nicht_abgebildet' "${PT}/ast.json" >"${PT}/p1_stdinform" || bad "jq rc $?"
n=$(wc -l <"${PT}/p1_stdinform"); note "nicht abgebildete stdin-Formen: ${n}"
awk -F'\t' '{ print "FEHLER: stdin-Modell bildet die Form nicht ab: "$2"@"$1; x=1 } END{exit x}' "${PT}/p1_stdinform" || fail=1

note "== Indirekte Wertlesung \${!name} (Handbuch 3.5.3, ohne \${!a[@]} und \${!prefix*}) -> inputs nennt 'indirekt'"
jq -r '.. | objects | select(.Type=="ParamExp" and .Excl==true and .Index==null and .Names==null) | "\(.Param.Pos.Line)\t${!\(.Param.Value)}"' "${PT}/ast.json" >"${PT}/p1_indir" || bad "jq rc $?"
n=$(wc -l <"${PT}/p1_indir"); note "Stellen: ${n}"
awk -F'\t' -v I="${INV}" 'BEGIN{ while((getline r < I)>0){ split(r,f,"\t"); if(f[2]=="FUNC"||f[2]=="TOP"||f[2]=="NFUNC"){ m++; id[m]=f[1]; k[m]=f[2]; a[m]=f[3]+0; z[m]=f[4]+0; inp[f[1]]=f[8] } } }
 { ln=$1+0; e=""; for(i=1;i<=m;i++) if(ln>=a[i] && ln<=z[i]){ if(k[i]=="NFUNC"){e=id[i]; break} if(e=="") e=id[i] } H[e]=1
   if(inp[e] !~ /indirekt/){ print "FEHLER: "$2"@"$1" in "e", inputs ohne indirekt: "inp[e]; x=1 } }
 END{ for(e in inp) if(inp[e] ~ /indirekt/ && !(e in H)){ print "FEHLER: inputs nennt indirekt ohne Stelle: "e; x=1 } exit x }' "${PT}/p1_indir" || fail=1

note "== Terminal: inputs nennt Terminal oder /dev/tty genau dann, wenn effects_direct R:tty enthaelt (nur direkte Lesung)"
awk -F'\t' 'NR>1 && ($2=="FUNC"||$2=="TOP"||$2=="NFUNC"){ i=($8 ~ /Terminal|\/dev\/tty/); e=($14 ~ /(^|;)R:tty/)
   if(i!=e){ print "FEHLER: "$1" inputs="$8" effects_direct R:tty="(e?"ja":"nein"); x=1 } else if(i) n++ }
 END{ print "Elemente mit direkter Terminal-Lesung: "n+0; exit x }' "${INV}" || fail=1

note "== inputs geschlossen (E-0049): Eintrag = Positionsparameter | \$? beim Eintritt | stdin | /dev/tty | fd <ziel> | indirekt: ..., sonst '-'"
# Globale Namen stehen nur in vars_read, Umgebung/Dateien/SOT nur in effects_direct, transitive Eingaben in Pass 2 (E-0049).
awk -F'\t' 'NR>1 && ($2=="FUNC"||$2=="TOP"||$2=="NFUNC") && $8!="-"{ n=split($8,v,";"); for(j=1;j<=n;j++){ s=v[j]
   if(s ~ /^\$([1-9][0-9]*|@|\*|#)( |$)/ || s ~ /^\$\{@:[1-9][0-9]*\}( |$)/ || s ~ /^\$[1-9][0-9]*-\$[1-9][0-9]*( |$)/) continue
   if(s=="fd 0"){ print "FEHLER: inputs-Eintrag fd 0 ist stdin (Handbuch 3.6), Eintrag heisst stdin: "$1; x=1; continue }
   if(s=="$? beim Eintritt" || s ~ /^stdin( |$)/ || s=="/dev/tty" || s ~ /^fd [^ ]+$/ || s ~ /^indirekt: /) continue
   print "FEHLER: inputs-Eintrag ausserhalb der Grammatik: "$1": "s; x=1 } }
 END{exit x}' "${INV}" || fail=1

note "-- \$? beim Eintritt genau dann, wenn vor dem ersten \$? der ersten Anweisung des Funktionskoerpers kein statussetzender Knoten endet (Handbuch 3.4.2)"
# Statussetzend: Stmt, CallExpr mit Argumenten, CmdSubst, ProcSubst, [[ ]], (( )), declare/local/export; Arithmetik-Expansion setzt keinen Status
# (belegt durch Ausfuehrung: raw/e0049-dollarq-probe.out). Heredoc und Umleitungswort werden vor dem Befehl expandiert: unten fail-closed.
jq -r '.. | objects | select(.Type=="FuncDecl") | . as $f | ($f.Body.Cmd.Stmts[0]? // empty) as $s
 | ([$s | .. | objects | select(.Type=="ParamExp" and .Param.Value=="?") | .Pos.Offset] | min) as $o | select($o!=null)
 | select([$s | .. | objects | select((has("Cmd") and has("Pos")) or (.Type=="CallExpr" and ((.Args // [])|length)>0) or .Type=="CmdSubst" or .Type=="ProcSubst" or .Type=="TestClause" or .Type=="ArithmCmd" or .Type=="DeclClause") | select(.End.Offset <= $o)] | length == 0)
 | "\($f.Pos.Line)\t\($f.Name.Value)"' "${PT}/ast.json" >"${PT}/p1_status" || bad "jq rc $?"
n=$(wc -l <"${PT}/p1_status"); note "Funktionen: ${n}"
# Formen, die die Offset-Reihenfolge nicht abbildet, muessen fehlen: Koerper weder { } noch ( ), $? in Umleitungswort/Heredoc der ersten Anweisung.
jq -r '.. | objects | select(.Type=="FuncDecl") | . as $f
 | (if ($f.Body.Cmd.Type!="Block" and $f.Body.Cmd.Type!="Subshell") then "\($f.Pos.Line)\t\($f.Name.Value)\tKoerper \($f.Body.Cmd.Type)" else empty end),
   (($f.Body.Cmd.Stmts[0]? // empty) | [.. | objects | select(has("Redirs")) | .Redirs[]? | [.Word, .Hdoc] | map(select(.!=null)) | .[]
      | .. | objects | select(.Type=="ParamExp" and .Param.Value=="?")] | select(length>0) | "\($f.Pos.Line)\t\($f.Name.Value)\t$? in Umleitungswort/Heredoc")' \
  "${PT}/ast.json" >"${PT}/p1_statusform" || bad "jq rc $?"
n=$(wc -l <"${PT}/p1_statusform"); note "nicht abgebildete Formen: ${n}"
awk -F'\t' '{ print "FEHLER: $?-Kriterium bildet die Form nicht ab: "$2"@"$1" ("$3")"; x=1 } END{exit x}' "${PT}/p1_statusform" || fail=1
awk -F'\t' -v I="${INV}" "${el_awk}"'
 { e=elem($1+0); H[e]=1; if(index(";"inp[e]";", ";$? beim Eintritt;")==0){ print "FEHLER: "e" ("$2"@"$1") liest $? beim Eintritt, inputs ohne: "inp[e]; x=1 } }
 END{ for(e in inp) if(index(";"inp[e]";", ";$? beim Eintritt;") && !(e in H)){ print "FEHLER: "e" inputs nennt $? beim Eintritt ohne Lesung"; x=1 } exit x }' "${PT}/p1_status" || fail=1

note "-- fd <ziel> genau dann, wenn effects_direct R:fd:<ziel>; ausgenommen ein im Element selbst geoeffneter Deskriptor: exec N..., oder {VAR}... auch ohne exec (Handbuch 3.6); N<&- und N>&- schliessen und zaehlen nicht"
jq -r "${sq_jq}"'.. | objects | select(has("Cmd") and has("Redirs")) | . as $st
 | ($st|exec_ohne_befehl) as $ex
 | .Redirs[] | select(.N!=null) | select(((.Op=="<&" or .Op==">&") and ((.Word|wort_form) == "-")) | not)
 | select($ex or (.N.Value|test("^\\{[A-Za-z_][A-Za-z0-9_]*\\}$"))) | "\(.OpPos.Line)\t\(.N.Value)"' "${PT}/ast.json" >"${PT}/p1_execfd" || bad "jq rc $?"
eigene=$(tr '\t' '@' <"${PT}/p1_execfd" | tr '\n' ' '); note "selbst geoeffnete Deskriptoren: ${eigene}"
awk -F'\t' -v I="${INV}" "${el_awk}"'
 { t=$2; if(t ~ /^\{.*\}$/) t="$" substr(t,2,length(t)-2); OWN[elem($1+0)";"t]=1 }
 END{ for(e in inp){ delete F; delete R
        n=split(inp[e],v,";"); for(j=1;j<=n;j++) if(v[j] ~ /^fd /) F[substr(v[j],4)]=1
        n=split(eff[e],v,";"); for(j=1;j<=n;j++) if(v[j] ~ /^R:fd:/){ t=substr(v[j],6); sub(/\(.*$/,"",t); R[t]=1 }
        for(t in F) if(!(t in R)){ print "FEHLER: "e" inputs nennt fd "t" ohne R:fd:"t; x=1 }
        for(t in R) if(!(t in F) && !((e";"t) in OWN)){ print "FEHLER: "e" effects_direct R:fd:"t" ohne fd-Eintrag in inputs"; x=1 } }
      exit x }' "${PT}/p1_execfd" || fail=1
note "-- fd-Lesestellen (stdinquelle.sh fd_lesestellen: Umleitung <&W mit W ungleich -, [[ -t W ]], [ -t W ], test -t W, read/mapfile -u W, Wort /dev/fd/W) brauchen fd W in inputs, ausser W ist im Element per exec geoeffnet; W=0 ist stdin (Abschnitt fd-0-Lesestellen)"
jq -r "${sq_jq}"'fd_lesestellen | select(.w != "0") | "\(.ln)\t\(.w)\t\(.f)"' \
  "${PT}/ast.json" >"${PT}/p1_fdread" || bad "jq rc $?"
stellen=$(awk -F'\t' '{printf "%s@%s(%s) ", $2, $1, $3}' "${PT}/p1_fdread"); note "Stellen: ${stellen}"
awk -F'\t' -v I="${INV}" "${el_awk}"'
 FILENAME==ARGV[1]{ t=$2; if(t ~ /^\{.*\}$/) t="$" substr(t,2,length(t)-2); OWN[elem($1+0)";"t]=1; next }
 { e=elem($1+0); if((e";"$2) in OWN) next
   if(index(";"inp[e]";", ";fd "$2";")==0){ print "FEHLER: fd-Lesestelle "$2"@"$1" in "e" ohne fd-Eintrag in inputs"; x=1 } }
 END{exit x}' "${PT}/p1_execfd" "${PT}/p1_fdread" || fail=1

note "-- stdin in inputs nur mit Lesung: fd-0-Lesestelle mit geerbtem stdin (oben) oder geerbtes stdin eines externen Befehls (cmpclosure z3b GEERBT)"
geerbt=$(awk -F'\t' '$1=="z3b" && $2=="GEERBT"{print $3}' "$(dirname "${BASH_SOURCE[0]}")/cmpclosure.sh" | sort -u)
[[ -n "${geerbt}" ]] || bad "keine z3b-GEERBT-Zeilen in cmpclosure.sh"
geerbt_zeile=$(tr '\n' ' ' <<<"${geerbt}"); note "GEERBT laut cmpclosure: ${geerbt_zeile}"
awk -F'\t' -v I="${INV}" -v G="${geerbt}" "${el_awk}"'
 $3=="stdin"{ S[elem($1+0)]=1 }
 END{ n=split(G,g,"\n"); for(j=1;j<=n;j++) S[g[j]]=1
      for(e in inp) if(inp[e] ~ /(^|;)stdin( |;|$)/ && !(e in S)){ print "FEHLER: "e" inputs nennt stdin ohne Lesung"; x=1 }
      exit x }' "${PT}/p1_stdin" || fail=1

note "== Ergebnis: fail=${fail}"
exit "${fail}"
