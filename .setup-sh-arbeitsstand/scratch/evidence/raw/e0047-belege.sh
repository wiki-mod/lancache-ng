#!/usr/bin/env bash
# Belege zu E-0047, nur lesend. Jeder Abschnitt nennt die Behauptung, die er belegt.
# Aufruf: bash e0047-belege.sh <scratch-dir> <arbeitsdir> <hauptcheckout>
set -u
D=$1; W=$2; M=$3
SRC=${D}/baseline/setup.sh; INV=${D}/inventory.tsv
mkdir -p "${W}"
# shellcheck source=SCRIPTDIR/pruef-stderr.sh
source "$(dirname "${BASH_SOURCE[0]}")/pruef-stderr.sh" "${W}/stderr.log"
# shellcheck source=SCRIPTDIR/codetexte.sh
source "$(dirname "${BASH_SOURCE[0]}")/codetexte.sh"
wt_jq=$(worttext_jq)
shfmt -ln bash --to-json <"${SRC}" >"${W}/ast.json" || { echo "FEHLER: shfmt"; exit 2; }
sha_b=$(sha256sum "${SRC}" | cut -d' ' -f1); blob_b=$(git hash-object "${SRC}"); sha_i=$(sha256sum "${INV}" | cut -d' ' -f1)
echo "baseline sha256: ${sha_b}  git-blob: ${blob_b}"
echo "inventory sha256: ${sha_i}"

src(){ # Zeilen a..z mit Nummer [Datei, Vorgabe $SRC]; leere Zeile ohne Leerraum am Ende
  awk -v a="$1" -v z="$2" 'NR>=a && NR<=z{printf "%6d%s\n", NR, ($0=="" ? "" : "  " $0)} NR>z{exit}' "${3:-${SRC}}"
}
body(){ # Funktionskoerper nach Inventar (FUNC/NFUNC)
  local r f; r=$(awk -F'\t' -v n="$1" '($2=="FUNC"||$2=="NFUNC") && $5==n{print $1" "$3" "$4}' "${INV}")
  [[ -n "${r}" ]] || { echo "FEHLER: Funktion $1 nicht im Inventar"; return 1; }
  read -r -a f <<<"${r}"
  set -- "$1" "${f[@]}"
  echo "-- $2 $1 ($3-$4)"; src "$3" "$4"
}

echo
echo "== B1 AST-Vorfahren je zitierter Zeile (D1-D4: oberste Ebene, Bedingung, Zweig, Reihenfolge)"
echo "   Zeilen: alle 3- bis 5-stelligen Zahlen in Spalte 3 von a3b-decisions.tsv ohne I-Kennungen und build-manifest.yml-Verweise; a-b ausgeschrieben"
echo "   START = Anweisung beginnt in der Zeile; IN = Zeile ohne eigenen Anweisungsbeginn, innerste umschliessende Anweisung"
echo "   Kette von aussen nach innen; .Feld = Teil des Elternknotens (Cond/Then/Else, X/Y, Do, Stmts)"
belege_fehlt=0
tail -n +2 "${D}/evidence/raw/a3b-decisions.tsv" | cut -f3 | sed -E 's/build-manifest\.yml [0-9]+(-[0-9]+)?//g; s/I-[0-9]+//g' >"${W}/b1text"
grep -o -P '(?<![\w-])\d{3,5}(?:-\d{3,5})?(?![\w-])' "${W}/b1text" >"${W}/b1roh" || { echo "FEHLT: keine Zeilen in Spalte 3"; belege_fehlt=1; }
awk -F- '{ a=$1+0; z=(NF>1 ? $2+0 : a); for(i=a;i<=z;i++) print i }' "${W}/b1roh" | sort -n -u >"${W}/b1zeilen"
n_b1=$(wc -l <"${W}/b1zeilen"); z_b1=$(paste -sd' ' "${W}/b1zeilen")
echo "zitierte Zeilen (${n_b1}): ${z_b1}"
jq -r '
 def anc(st):
   if type=="object" then
     (if has("Cmd") then "\(.Pos.Line)\t\(.End.Line)\t\(if (st|length)==0 then "(oberste Ebene)" else (st|join(" > ")) end)" else empty end),
     ( (if .Type then "\(.Type)@\(.Pos.Line)-\(.End.Line)" elif has("Then") then "ElifElse@\(.Pos.Line)" elif has("Patterns") then "CaseItem@\(.Pos.Line)" elif has("Cmd") then "Stmt@\(.Pos.Line)" else null end) as $me
       | to_entries[] | select(.value|type=="object" or type=="array") | .key as $k | .value
       | anc(if $me == null then st elif ($me|startswith("Stmt@")) or ($me|startswith("File@")) then st else st+["\($me).\($k)"] end) )
   elif type=="array" then .[] | anc(st) else empty end;
 anc([])' "${W}/ast.json" | LC_ALL=C sort -u | sort -t$'\t' -k1,1n -s >"${W}/anc_alle"
awk -F'\t' 'FILENAME==ARGV[1]{ n++; p[n]=$1+0; e[n]=$2+0; k[n]=$3; next }
 { l=$1+0; t=0; for(i=1;i<=n;i++) if(p[i]==l){ print l"\tSTART\t"k[i]; t=1 }
   if(!t){ b=0; bw=1e9; for(i=1;i<=n;i++) if(p[i]<l && l<=e[i] && e[i]-p[i]<bw){ b=i; bw=e[i]-p[i] }
     if(b) print l"\tIN Stmt@"p[b]"-"e[b]"\t"k[b]; else print l"\tFEHLT" } }' "${W}/anc_alle" "${W}/b1zeilen" >"${W}/anc"
cat "${W}/anc"
grep -q -P '\tFEHLT$' "${W}/anc" && { echo "FEHLT Anweisung zu mindestens einer zitierten Zeile"; belege_fehlt=1; }
echo "-- Quelltext der Zeilen"
while read -r l; do src "${l}" "${l}"; done <"${W}/b1zeilen"
echo "-- IfClause, die 10981 beginnt"
jq -r '.. | objects | select(.Type=="IfClause" and .Pos.Line==10981) | "IfClause \(.Pos.Line)-\(.End.Line)"' "${W}/ast.json"
src 10981 10981

echo
echo "== B2 Transitive Aufrufmengen (Spalte calls, & = Rueckruf-Argument) mit vars_read je Mitglied"
for f in load_script_dir_sot choose_lancache_channel lancache_repo_file_text; do
  awk -F'\t' -v S="${f}" -v O="${W}/b2_${f}" 'NR>1 && ($2=="FUNC"||$2=="NFUNC"){ ID[$5]=$1; C[$5]=$10; V[$5]=$11; A[$5]=$3; Z[$5]=$4 }
   END{ if(!(S in ID)){ print "FEHLT Funktion "S" im Inventar"; exit 1 }
        q[1]=S; n=1; seen[S]=1
        for(i=1;i<=n;i++){ m=split(C[q[i]],a,";"); for(j=1;j<=m;j++){ x=a[j]; sub(/@.*/,"",x); sub(/^[&?]/,"",x); if((x in ID) && !(x in seen)){ seen[x]=1; q[++n]=x } } }
        printf "%s:", S; for(i=2;i<=n;i++) printf " %s(%s)", q[i], ID[q[i]]; print ""
        for(i=1;i<=n;i++){ print "  vars_read "q[i]"("ID[q[i]]"): "(V[q[i]]==""?"(leer)":V[q[i]]); print ID[q[i]]"\t"q[i]"\t"A[q[i]]"\t"Z[q[i]] > O }
        for(i=1;i<=n;i++){ m=split(C[q[i]],a,";"); d=""; for(j=1;j<=m;j++) if(a[j] ~ /^\?/) d=d" "a[j]; if(d!="") print "  ?-Eintraege in "q[i]"("ID[q[i]]"):"d } }' "${INV}" || belege_fehlt=1
done
echo "-- Soll zu a3b-decisions Zeile 3 und 48: load_script_dir_sot-Menge ohne ?-Eintrag und ohne DEFAULT_INSTALL_DIR in vars_read; lancache_repo_file_text-Menge ohne runtime_defaults_list"
b2_soll=$(awk -F'\t' 'FILENAME==ARGV[1]{ m[$1]=1; next }
 FNR>1 && ($1 in m){ if(";"$11";" ~ /;DEFAULT_INSTALL_DIR;/) print "ABWEICHUNG: "$1" "$5" liest DEFAULT_INSTALL_DIR"
   n=split($10,a,";"); for(i=1;i<=n;i++) if(a[i] ~ /^\?/) print "ABWEICHUNG: "$1" "$5" hat dynamischen Aufruf "a[i] }' "${W}/b2_load_script_dir_sot" "${INV}")
grep -q -P '\truntime_defaults_list\t' "${W}/b2_lancache_repo_file_text" && b2_soll+=$'\n'"ABWEICHUNG: lancache_repo_file_text erreicht runtime_defaults_list"
if [[ -n "${b2_soll}" ]]; then printf '%s\n' "${b2_soll}"; belege_fehlt=1; else echo "Soll erfuellt"; fi
echo "-- Element-Listen im Text von a3b-decisions.tsv gegen die berechneten Mengen (jede Abweichung rc 1)"
DEC=${D}/evidence/raw/a3b-decisions.tsv
vergleich(){ # Bezeichnung ist soll
  local ist soll
  ist=$(paste -sd' ' <<<"$2"); soll=$(paste -sd' ' <<<"$3")
  if [[ -z "$2" ]]; then echo "FEHLT $1: keine Liste im Text gefunden"; belege_fehlt=1
  elif [[ "$2" == "$3" ]]; then echo "GLEICH $1: ${ist}"
  else echo "ABWEICHUNG $1: Text: ${ist} | berechnet: ${soll}"; belege_fehlt=1; fi
}
t48=$(awk -F'\t' '$1=="*" && $2=="DEFAULT_INSTALL_DIR"{print $3}' "${DEC}")
v_text=$(grep -o -P 'transitive Aufrufe \(\K[^;)]*' <<<"${t48}" | grep -o -P 'I-\d+' | sort)
v_ber=$(awk -F'\t' 'NR>1{print $1}' "${W}/b2_load_script_dir_sot" | sort)
vergleich "Zeile * DEFAULT_INSTALL_DIR, transitive Aufrufe von load_script_dir_sot" "${v_text}" "${v_ber}"
t3=$(awk -F'\t' '$1=="I-0206" && $2=="RUNTIME_DEFAULTS_ROWS"{print $3}' "${DEC}")
v_text=$(grep -o -P 'transitive Aufrufmenge: \K[^;)]*' <<<"${t3}" | tr ',' '\n' | sed 's/^ *//; s/ *$//' | sort)
v_ber=$(awk -F'\t' 'NR>1{print $2}' "${W}/b2_lancache_repo_file_text" | sort)
vergleich "Zeile I-0206 RUNTIME_DEFAULTS_ROWS, transitive Aufrufmenge von lancache_repo_file_text" "${v_text}" "${v_ber}"
wurzel=$(head -1 "${W}/b2_load_script_dir_sot" | cut -f1)
v_text=$(grep -o -P 'weitere Aufrufer von runtime_defaults_list \(\K[^)]*' <<<"${t3}" | grep -o -P 'I-\d+' | sort)
v_ber=$(awk -F'\t' -v R="${wurzel}" 'NR>1 && $1!=R{ n=split($10,a,";"); for(i=1;i<=n;i++) if(a[i] ~ /^[&?]?runtime_defaults_list@/){ print $1; break } }' "${INV}" | sort)
vergleich "Zeile I-0206 RUNTIME_DEFAULTS_ROWS, weitere Aufrufer von runtime_defaults_list (ohne ${wurzel})" "${v_text}" "${v_ber}"

echo "-- Aufrufstelle von ask_checked in choose_lancache_channel (Rueckrufe check=\$4, normalize=\$7)"; src 1197 1198
echo
echo "== B3 SOT managed_secrets stack (build-manifest.yml 2265-2269 im Stand 37921576)"
git -C "${M}" rev-parse --verify "37921576^{commit}"
git -C "${M}" show 37921576:.github/yaml/build-manifest.yml >"${W}/build-manifest.yml" || { echo "FEHLT: git show build-manifest rc $?"; belege_fehlt=1; }
src 2263 2270 "${W}/build-manifest.yml"

echo
echo "== B4 Laeufe: realpath -m liest Symlinks, -m -s nicht; jq -n liest stdin nicht"
t=$(mktemp -d) || { echo "FEHLER: mktemp"; exit 2; }
mkdir "${t}/ziel"; ln -s ziel "${t}/link"
r=$(realpath -m "${t}/link/x" | sed "s|^${t}|<t>|"); echo "realpath -m    link/x -> ${r}"
r=$(realpath -m -s "${t}/link/x" | sed "s|^${t}|<t>|"); echo "realpath -m -s link/x -> ${r}"
r=$(realpath -m "${t}/fehlt/../x" | sed "s|^${t}|<t>|"); echo "realpath -m    fehlt/../x -> ${r}"
echo '{"a":1}' >"${t}/in.json"
r=$(jq -c -n '.' <"${t}/in.json"); echo "jq -n '.' <in.json -> ${r}"
r=$(jq -c '.' <"${t}/in.json"); echo "jq '.' <in.json    -> ${r}"
rm -rf "${t}"

echo
echo "== B5 Knotentypen des AST: Anzahl und Felder (ohne Pos/End/...Pos)"
jq -r '[.. | objects | select(.Type) ] | group_by(.Type)[] | "\(.[0].Type)\t\(length)\t\([.[] | keys[]] | unique | map(select(test("Pos$|^End$|^Type$")|not)) | join(","))"' "${W}/ast.json"
echo "-- typlose Formen (Schluesselmenge ohne Positionen, Anzahl)"
jq -r '[.. | objects | select(has("Type")|not) | keys | map(select(test("Pos$|^End$|^Line$|^Col$|^Offset$")|not)) | join(",") | select(.!="")] | group_by(.)[] | "\(length)\t\(.[0])"' "${W}/ast.json"

echo
echo "== B6 realpath-Aufrufe mit innerstem Element und dessen R:fs-Eintraegen"
jq -r "${wt_jq}"'.. | objects | select(.Type=="CallExpr" and (.Args|length)>0) | select((.Args[0]|wort_literal)=="realpath") | .Args[0].Pos.Line' "${W}/ast.json" | sort -n >"${W}/rp"
n_rp=$(wc -l <"${W}/rp"); echo "Anzahl: ${n_rp}"
awk -F'\t' 'FILENAME==ARGV[1]{ if(FNR>1 && ($2=="FUNC"||$2=="NFUNC"||$2=="TOP")){ n++; id[n]=$1; a[n]=$3; z[n]=$4; e[$1]=$14 } next }
 { l=$1+0; b=""; bw=1e9; for(i=1;i<=n;i++) if(a[i]<=l && l<=z[i] && z[i]-a[i]<bw){ b=id[i]; bw=z[i]-a[i] }
   m=split(e[b],x,";"); r=""; o=""; for(j=1;j<=m;j++) if(x[j] ~ /^R:fs:/){ if(x[j] ~ /realpath/) r=r" "x[j]; else o=o" "x[j] }
   print l"\t"b"\t"(r!="" ? r : (o!="" ? "R:fs ohne Vermerk:"o : "KEIN R:fs")) }' "${INV}" "${W}/rp"

echo
echo "== B7 Aufrufstellen (Wort an Befehlsposition oder als Argument)"
for f in json_value compose_config_value choose_bind_ip secondary_https_bind; do
  echo "-- ${f}"
  grep -n -P "(^|[^A-Za-z0-9_-])${f}([^A-Za-z0-9_-]|$)" "${SRC}" | awk -v f="${f}" '$0 !~ ("^[0-9]+:[[:space:]]*(#|" f "\\(\\))") { print "   " $0 }'
done

echo
echo "== B8 Funktionskoerper und TOP-Ausschnitt"
for f in ask_checked choose_lancache_channel lancache_expected_image_pins update_resume_handoff export_update_resume_state ensure_default_install_dir with_env_lock; do body "${f}"; done
echo "-- TOP 4348-4357"; src 4348 4357
echo "-- Umleitung der WhileClause 11015 (Zeile 11018 ist keine eigene Anweisung)"
jq -r "${wt_jq}"'.. | objects | select(has("Cmd") and .Pos.Line==11015 and .Cmd.Type=="WhileClause") | .Redirs[]? | "Op=\(.Op) Zeile=\(.Pos.Line) Wort=\(.Word | wort_form)"' "${W}/ast.json"

echo
echo "== Laeufe der Pruefskripte, deren Arbeitsdateien B9 bis B11 nutzen (cmpclosure: z1, z5arith.ctx; cmpcalls: ppos.tsv)"
cc_rc=0; bash "$(dirname "${BASH_SOURCE[0]}")/cmpclosure.sh" "${D}" "${W}/cc" >"${W}/cc.out" || cc_rc=$?
cl_rc=0; bash "$(dirname "${BASH_SOURCE[0]}")/cmpcalls.sh" "${D}" "${W}/cl" >"${W}/cl.out" || cl_rc=$?
echo "cmpclosure rc=${cc_rc}  cmpcalls rc=${cl_rc}"
[[ ${cc_rc} -eq 0 && ${cl_rc} -eq 0 ]] || belege_fehlt=1
for f in "${W}/cc/z1" "${W}/cc/z5arith.ctx" "${W}/cl/ppos.tsv"; do [[ -s "${f}" ]] || { echo "FEHLT Arbeitsdatei ${f}"; belege_fehlt=1; }; done

echo
echo "== B9 Oberste Ebene vor 10346 (Aufruf ensure_default_install_dir): alle Anweisungen ausser FuncDecl, und Funktionsaufrufe darin"
awk -F'\t' 'NR>1 && ($2=="FUNC"||$2=="NFUNC"){print $5}' "${INV}" | sort -u >"${W}/fnames"
jq -r --rawfile F "${W}/fnames" "${wt_jq}"'
 ($F | split("\n") | map(select(.!=""))) as $fn
 | .Stmts[] | select(.Pos.Line < 10346 and .Cmd.Type != "FuncDecl")
 | [.. | objects | select(.Type=="CallExpr" and (.Args|length)>0) | .Args[0] | wort_literal | select(.!=null)] as $heads
 | "\(.Pos.Line)\t\(.Cmd.Type)\t\($heads | unique | join(","))\t\([$heads[] | select(. as $v | any($fn[]; .==$v))] | unique | join(",") | if .=="" then "keine Funktion" else "FUNKTION: " + . end)"' "${W}/ast.json"
echo "-- Funktionsnamen als Wort (Lit/SglQuoted, auch in trap-Texten und Argumenten) in diesen Anweisungen; erwartet genau 10341 load_script_dir_sot"
jq -r --rawfile F "${W}/fnames" '
 ($F | split("\n") | map(select(.!=""))) as $fn
 | .Stmts[] | select(.Pos.Line < 10346 and .Cmd.Type != "FuncDecl")
 | .. | objects | select(.Type=="Lit" or .Type=="SglQuoted") | .Pos.Line as $l
 | (.Value // "") | [scan("[A-Za-z_][A-Za-z0-9_]*")] | unique[] | select(. as $v | any($fn[]; .==$v)) | "\($l)\t\(.)"' "${W}/ast.json" | sort -u >"${W}/b9fn"
cat "${W}/b9fn"
b9fn=$(<"${W}/b9fn")
[[ "${b9fn}" == $'10341\tload_script_dir_sot' ]] || { echo "ABWEICHUNG: Funktionsnamen vor 10346 weichen von 10341 load_script_dir_sot ab"; belege_fehlt=1; }
echo "-- dynamische Befehlspositionen in diesen Anweisungen (<dyn> aus cmpcalls ppos.tsv, auch hinter env/exec/command/...; erwartet 0)"
jq -r '.Stmts[] | select(.Pos.Line < 10346 and .Cmd.Type != "FuncDecl") | "\(.Pos.Line)\t\(.End.Line)"' "${W}/ast.json" >"${W}/b9bereiche"
awk -F'\t' 'FILENAME==ARGV[1]{ n++; a[n]=$1+0; z[n]=$2+0; next } $2=="<dyn>"{ for(i=1;i<=n;i++) if(a[i]<=$1+0 && $1+0<=z[i]) print "DYNAMISCH\t"$1"\t"$3 }' "${W}/b9bereiche" "${W}/cl/ppos.tsv" >"${W}/b9dyn"
n_b9=$(wc -l <"${W}/b9dyn"); echo "Anzahl: ${n_b9}"; cat "${W}/b9dyn"
[[ -s "${W}/b9dyn" ]] && belege_fehlt=1

echo
echo "== B10 Lesungen zu E-0047 (Ziele der Schreibwirkungen, exec-Grenze, Aufrufer)"
echo "-- tar-Ziele: I-0306 schreibt \$volume_root/<Volume>.tar und liest \$dir, I-0307 entpackt nach \$dir"
body backup_compose_volumes || belege_fehlt=1
body restore_compose_volumes || belege_fehlt=1
echo "-- I-0320 cmd_restore: tmp=\$(mktemp -d) und tar -x nach \$tmp"; src 6317 6317; src 6360 6360
echo "-- Schreibende Formen in Z1 (cmpclosure, Arbeitsdatei z1); Soll: genau diese drei Faelle (Status, Element, Zeile, Form)"
grep -P '\tschreibend=' "${W}/cc/z1" >"${W}/b10schreib"; cat "${W}/b10schreib"
b10_soll=$(printf '%s\t%s\t%s\t%s\n' OK I-0306 5994 'schreibend= tar-c' OK I-0307 6028 'schreibend= tar-x' OK I-0320 6360 'schreibend= tar-x')
b10_ist=$(awk -F'\t' '{ s=""; for(i=5;i<=NF;i++) if($i ~ /^schreibend=/) s=$i; print $1"\t"$2"\t"$3"\t"s }' "${W}/b10schreib")
[[ "${b10_ist}" == "${b10_soll}" ]] || { echo "ABWEICHUNG: schreibende Formen in Z1, soll:"; printf '%s\n' "${b10_soll}"; belege_fehlt=1; }
echo "-- exec_setup_sh und seine Aufrufstellen (CONVERGENCE-Verdacht: exec-Ziel ist eine setup.sh im Repo- bzw. Link-Verzeichnis)"
body exec_setup_sh || belege_fehlt=1
grep -n -P '(^|[^A-Za-z0-9_-])exec_setup_sh([^A-Za-z0-9_-]|$)' "${SRC}" | awk '$0 !~ /^[0-9]+:[[:space:]]*(#|exec_setup_sh\(\))/ { print "   " $0 }'
echo "-- I-0174 und I-0311 (Pfadauflösung)"
body resolve_stack_dir || belege_fehlt=1
body guard_project_is_own || belege_fehlt=1
echo "-- Aufrufer von runtime_defaults_list laut Spalte calls"
awk -F'\t' 'NR>1{ n=split($10,a,";"); for(i=1;i<=n;i++) if(a[i] ~ /^[&?]?runtime_defaults_list@/) print "   "$1"\t"$5"\t"a[i] }' "${INV}"
echo "-- confirm (I-0074) ruft ask_checked mit Rueckrufen"
awk -F'\t' '$1=="I-0074"{print "   calls: "$10}' "${INV}"; src 1111 1111

echo
echo "== B11 Indirekte Leseformen in der load_script_dir_sot-Menge (B2); erwartet 0"
echo "   Formen nach bash-Handbuch 5.3 (evidence/raw/gnu-bash-manual-5.3.txt), Fundstellen unten:"
echo "   3.4 nameref (local/declare -n); 3.5.3 indirekte Expansion \${!..} und \${x@P}; 3.5.5/6.5/6.7 arithmetische Kontexte (z5arith.ctx aus cmpclosure);"
echo "   6.4 -v/-R in [[ ]]; 4.1 eval, ., trap, test und [; 4.2 source, let, declare/typeset/local/export/readonly -p; 4.3.1 set; 8.7 compgen"
echo "   dazu: dynamische Befehlspositionen (<dyn> aus cmpcalls ppos.tsv), env/printenv und ENVIRON (Programme, die die Umgebung auflisten bzw. lesen)"
MAN=${D}/evidence/raw/gnu-bash-manual-5.3.txt
lq=$'\u2018'; rq=$'\u2019'  # Anfuehrungszeichen des Handbuchs
handbuch(){ # Modus (x = ganze Zeile, f = Teilzeichenfolge) Text
  local h
  if [[ "$1" == x ]]; then h=$(grep -n -x -F -m1 -- "$2" "${MAN}"); else h=$(grep -n -F -m1 -- "$2" "${MAN}"); fi
  [[ -n "${h}" ]] || { echo "FEHLT Handbuchstelle: $2"; belege_fehlt=1; return; }
  echo "   Handbuch ${h}"
}
for k in '3.4 Shell Parameters' '3.5.3 Shell Parameter Expansion' '3.5.5 Arithmetic Expansion' '4.1 Bourne Shell Builtins' '4.2 Bash Builtin Commands' \
  '4.3.1 The Set Builtin' '6.4 Bash Conditional Expressions' '6.5 Shell Arithmetic' '6.7 Arrays' '8.7 Programmable Completion Builtins'; do handbuch x "${k}"; done
for k in "${lq}. (a period)${rq}" "${lq}eval${rq}" "${lq}trap${rq}" "${lq}test${rq}" "${lq}[${rq}" "${lq}source${rq}" "${lq}let${rq}" "${lq}declare${rq}" "${lq}set${rq}" "${lq}compgen${rq}"; do handbuch x "${k}"; done
for k in 'nameref attribute' "This is known as ${lq}indirect expansion${rq}" 'as if it were a prompt string' 'The SUBSCRIPT is treated as an arithmetic expression' \
  'True if the shell variable VARNAME is set (has been assigned a' 'True if the shell variable VARNAME is set and is a name reference.'; do handbuch f "${k}"; done
# ENVIRON (letzte Zeile) sucht den Namen als Zeichenfolge in jedem literalen Quelltext-Stueck (auch in awk-Programmen),
# also nicht den Text eines ganzen Worts; ebenso B9 oben die Funktionsnamen in Lit/SglQuoted.
jq -r "${wt_jq}"'
 (.. | objects | select(.Type=="ParamExp" and .Excl==true) | "\(.Pos.Line)\tParamExp-Excl"),
 (.. | objects | select(.Type=="ParamExp" and .Exp.Op=="@" and ((.Exp.Word|wort_literal)=="P")) | "\(.Pos.Line)\tParamExp-@P"),
 (.. | objects | select(.Type=="DeclClause") | select([.Args[]? | select(.Naked==true) | .Value | wort_literal // "" | select(test("^[-+][A-Za-z]*n"))] | length>0) | "\(.Pos.Line)\tnameref"),
 (.. | objects | select(.Type=="DeclClause") | select([.Args[]? | select(.Naked==true) | .Value | wort_literal // "" | select(test("^-[A-Za-z]*p"))] | length>0) | "\(.Pos.Line)\tauflisten(-p)"),
 (.. | objects | select(.Type=="UnaryTest" and (.Op=="-v" or .Op=="-R")) | "\(.Pos.Line)\tUnaryTest\(.Op)"),
 (.. | objects | select(.Type=="CallExpr" and (.Args|length)>0) | select((.Args[0]|wort_literal) as $c | $c=="test" or $c=="[") | select(any(.Args[]; wort_literal as $o | $o=="-v" or $o=="-R")) | "\(.Pos.Line)\ttest-v/-R"),
 (.. | objects | select(.Type=="CallExpr" and (.Args|length)>0) | .Args[0] | wort_literal as $c | select($c!=null) | select(["eval","source",".","trap","let","set","env","printenv","compgen"] | index($c)) | "\(.Pos.Line)\tBefehl-\($c)"),
 (.. | objects | select(.Type=="LetClause") | "\(.Pos.Line)\tBefehl-let"),
 (.. | objects | select(.Type=="Lit" or .Type=="SglQuoted") | select((.Value // "")|test("ENVIRON")) | "\(.Pos.Line)\tENVIRON")' "${W}/ast.json" >"${W}/b11ast"
awk -F'\t' '{ print $1"\tArithmetik-"$2 }' "${W}/cc/z5arith.ctx" >"${W}/b11arith"
awk -F'\t' '$2=="<dyn>"{ print $1"\tdynamisch-"$3 }' "${W}/cl/ppos.tsv" >"${W}/b11dyn"
LC_ALL=C sort -u "${W}/b11ast" "${W}/b11arith" "${W}/b11dyn" | sort -t$'\t' -k1,1n -s >"${W}/b11alle"
LC_ALL=C sort -u "${W}/b11alle" >"${W}/b11alle.c"
b11_verloren=$(LC_ALL=C sort -u "${W}/b11ast" "${W}/b11arith" "${W}/b11dyn" | LC_ALL=C comm -23 - "${W}/b11alle.c")
[[ -z "${b11_verloren}" ]] || { echo "FEHLER: Eintraege beim Zusammenfuehren verloren:"; printf '%s\n' "${b11_verloren}"; belege_fehlt=1; }
n_dyn=$(wc -l <"${W}/b11dyn"); n_dyn11=$(awk 'index($0, "\tdynamisch-"){n++} END{print n+0}' "${W}/b11alle"); n_alle=$(wc -l <"${W}/b11alle")
echo "dynamische Positionen: ${n_dyn} aus cmpcalls, ${n_dyn11} in B11"
echo "Fundstellen in setup.sh gesamt: ${n_alle}"
cut -f2 "${W}/b11alle" | sed 's/^\(Arithmetik\|dynamisch\)-.*/\1/' | sort | uniq -c
awk -F'\t' 'FILENAME==ARGV[1]{ n++; id[n]=$1; nm[n]=$2; a[n]=$3+0; z[n]=$4+0; next }
 { l=$1+0; for(i=1;i<=n;i++) if(a[i]<=l && l<=z[i]) print id[i]"\t"nm[i]"\t"$0 }' "${W}/b2_load_script_dir_sot" "${W}/b11alle" >"${W}/b11treffer"
mitgl=$(cut -f1,2 "${W}/b2_load_script_dir_sot" | tr '\t' ' ' | paste -sd' '); n_b11=$(wc -l <"${W}/b11treffer")
echo "Mitglieder: ${mitgl}"
echo "Treffer in den Mitgliedern: ${n_b11}"; cat "${W}/b11treffer"
[[ -s "${W}/b11treffer" ]] && belege_fehlt=1
exit "${belege_fehlt}"
