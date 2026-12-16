#!/usr/bin/env bash
# Abgleich von Wirkungen ohne externen Befehl gegen inventory.tsv: Umleitungen, export, umask/cd, Code-Texte (trap, -c). Nur lesend.
# Aufruf: bash cmpstate.sh <scratch-dir> <arbeitsdir>
set -u
D=$1; W=$2
INV=${D}/inventory.tsv; SRC=${D}/baseline/setup.sh
mkdir -p "${W}"
# shellcheck source=SCRIPTDIR/pruef-stderr.sh
source "$(dirname "${BASH_SOURCE[0]}")/pruef-stderr.sh" "${W}/stderr.log"
# shellcheck source=SCRIPTDIR/codetexte.sh
source "$(dirname "${BASH_SOURCE[0]}")/codetexte.sh"
wt_jq=$(worttext_jq)
shfmt -ln bash --to-json <"${SRC}" >"${W}/ast.json" || { echo "FEHLER: shfmt"; exit 2; }
awk -F'\t' 'NR>1 && ($2=="FUNC"||$2=="TOP"||$2=="NFUNC"){print $1"\t"$2"\t"$3"\t"$4}' "${INV}" >"${W}/elems"
awk -F'\t' 'NR>1{print $1"\t"$10"\t"$14}' "${INV}" >"${W}/fields"
# Element zu Zeile (NFUNC vor umgebender FUNC)
elem_awk='BEGIN{while((getline l < EL)>0){split(l,v,"\t"); m++; id[m]=v[1]; k[m]=v[2]; a[m]=v[3]; z[m]=v[4]} while((getline l < FD)>0){split(l,v,"\t"); C[v[1]]=v[2]; E[v[1]]=v[3]}}
 function elem(ln,   i,e){ e=""; for(i=1;i<=m;i++) if(ln>=a[i]&&ln<=z[i]){ if(k[i]=="NFUNC") return id[i]; if(e=="") e=id[i] } return e }
 function haseff(e,re,   n,x,j){ n=split(E[e],x,";"); for(j=1;j<=n;j++) if(x[j] ~ re) return 1; return 0 }
 function hascall(e,key,   n,x,j){ n=split(C[e],x,";"); for(j=1;j<=n;j++) if(x[j]==key) return 1; return 0 }'

echo "== 1 Umleitungen (ohne Heredoc/Here-String, ohne fd-Duplikat, ohne /dev/null)"
jq -r '.. | objects | select(.Redirs? and (.Redirs|length)>0) | .Redirs[] | select(.Op!="<<" and .Op!="<<<" and .Op!="<<-")
 | [(.OpPos.Line|tostring), .Op, (.N.Value // "-"), (.Word.Pos.Offset|tostring), (.Word.End.Offset|tostring)] | join("|")' "${W}/ast.json" >"${W}/redirs_raw"
export LC_ALL=C
src=$(cat "${SRC}"; printf x)
while IFS='|' read -r ln op n a b; do w=${src:a:b-a}; w=${w//$'\n'/ }; printf '%s\t%s\t%s\t%s\n' "${ln}" "${op}" "${n}" "${w}"; done <"${W}/redirs_raw" >"${W}/redirs"
awk -F'\t' -v EL="${W}/elems" -v FD="${W}/fields" "${elem_awk}"'
 { if(($2==">&"||$2=="<&") && $4 !~ /\//) next; if($4=="/dev/null"||$4=="/dev/stderr"||$4=="/dev/stdout") next
   e=elem($1+0)
   if($4 ~ /^\/dev\/tty$/) re="^R:tty"; else if($4 ~ /^<\(/) re="."; else if($2 ~ /^</) re="^(R:file|R:fd|R:tty|T:tmp)"; else re="^(P:file|P:dotenv|T:tmp|B:file)"
   st=haseff(e,re)?"OK":"FEHLT"; print st"\t"e"\t"$1"\t"$2($3=="-"?"":"("$3")")" "$4 }' "${W}/redirs" | sort -t$'\t' -k3n >"${W}/r1"
cat "${W}/r1"

echo "== 2 export / declare -x -> P:env:<NAME>"
jq -r "${wt_jq}"'.. | objects | select(.Type=="DeclClause") | select(.Variant.Value=="export" or ((.Variant.Value=="declare" or .Variant.Value=="local" or .Variant.Value=="typeset" or .Variant.Value=="readonly") and any(.Args[]; (.Value | wort_literal // "") | test("^-[a-zA-Z]*x"))))
 | . as $d | .Args[] | select(.Name) | [($d.Pos.Line|tostring), .Name.Value] | join("\t")' "${W}/ast.json" >"${W}/exports"
awk -F'\t' -v EL="${W}/elems" -v FD="${W}/fields" "${elem_awk}"'
 { e=elem($1+0); st=haseff(e,"^P:env:" $2 "($|[^A-Za-z0-9_])")?"OK":"FEHLT"; print st"\t"e"\t"$1"\texport "$2 }' "${W}/exports" | sort -t$'\t' -k3n >"${W}/r2"; cat "${W}/r2"

echo "== 3 umask/cd ausserhalb von \$( ) und <( ) -> P:proc:umask/cwd (main = Skriptprozess, subshell = bis Ende der Subshell, z. B. Funktionskörper ( ))"
jq -r "${wt_jq}"'[paths(objects and .Type=="CallExpr")] as $ps | . as $root | $ps[] | . as $p | ($root|getpath($p)) as $c
 | select(($c.Args|length)>0) | ($c.Args[0] | wort_literal // "") as $n | select($n=="cd" or $n=="umask")
 | [range(0; $p|length) as $i | ($root|getpath($p[0:$i]))? | objects | .Type? // empty] as $anc
 | select(($c.Args|length)>1 or $n=="cd")
 | [($c.Args[0].Pos.Line|tostring), $n, (if any($anc[]; .=="CmdSubst" or .=="ProcSubst") then "cmdsubst" elif any($anc[]; .=="Subshell") then "subshell" else "main" end)] | join("\t")' "${W}/ast.json" | sort -u >"${W}/procstate"
awk -F'\t' -v EL="${W}/elems" -v FD="${W}/fields" "${elem_awk}"'
 { e=elem($1+0); if($3=="cmdsubst"){ print "CMDSUBST\t"e"\t"$1"\t"$2; next }
   re=($2=="umask")?"^P:proc:umask":"^P:proc:cwd"; st=haseff(e,re)?"OK":"FEHLT"; print st"\t"e"\t"$1"\t"$2" ("$3")" }' "${W}/procstate" | sort -t$'\t' -k3n >"${W}/r3"; cat "${W}/r3"

echo "== 4 Code-Texte (trap-Argumente, bash/sh -c; codetexte.sh), einzeln mit shfmt geparst -> &name@zeile in calls"
codetexte "${W}/ast.json" >"${W}/traps"
while IFS=$'\t' read -r ln art h; do
  [[ "${h}" = "<dyn>" ]] && { printf 'DYN\t%s\t%s\n' "${ln}" "${art}"; continue; }
  names=$(printf '%s\n' "${h}" | shfmt -ln bash --to-json | jq -r "${wt_jq}"'.. | objects | select(.Type=="CallExpr" and (.Args|length)>0) | .Args[0] | wort_lit')
  [[ -z "${names}" ]] && { printf 'NURZUWEISUNG\t%s\t%s\n' "${ln}" "${h}"; continue; }
  for nm in ${names}; do printf 'HANDLER\t%s\t%s\n' "${ln}" "${nm}"; done
done <"${W}/traps" >"${W}/trapnames"
compgen -b | sort -u >"${W}/builtins"
awk -F'\t' -v EL="${W}/elems" -v FD="${W}/fields" -v BI="${W}/builtins" "${elem_awk}"'
 BEGIN{while((getline l < BI)>0) B[l]=1}
 $1=="NURZUWEISUNG"{ print "INFO\t"elem($2+0)"\t"$2"\ttrap nur Zuweisung: "$3; next }
 $1=="DYN"{ print "DYN\t"elem($2+0)"\t"$2"\tCode-Text nicht literal ("$3")"; next }
 { e=elem($2+0); if($3 in B){ print "BUILTIN\t"e"\t"$2"\t"$3; next } st=hascall(e,"&"$3"@"$2)?"OK":"FEHLT"; print st"\t"e"\t"$2"\t&"$3"@"$2 }' "${W}/trapnames" | sort -t$'\t' -k3n >"${W}/r4"; cat "${W}/r4"

echo "== Summe (Exitcode 1 bei FEHLT, fehlender Ausgabe oder abweichenden Handfaellen)"
for f in r1 r2 r3 r4; do [[ -s "${W}/${f}" ]] || { echo "FEHLT Ausgabedatei ${W}/${f}"; exit 1; }; done
alle=$(cat "${W}/r1" "${W}/r2" "${W}/r3" "${W}/r4")
cut -f1 <<<"${alle}" | sort | uniq -c
offen=$(awk '/^FEHLT/{n++} END{print n+0}' <<<"${alle}")
# Handfaelle: CMDSUBST (cd nur in $( ), E-0045), trap nur Zuweisung (E-0045) und exec im -c-Text 6914 (Builtin, Wirkung O:net:tcp; E-0047 Nachtrag 5); jede Abweichung ist offen.
hand_soll=$(printf '%s\t%s\t%s\n' CMDSUBST I-0003 31 CMDSUBST I-0435 9702 CMDSUBST I-0437 9794 INFO I-0372 8108 BUILTIN I-0329 6914 | sort)
hand_ist=$(awk -F'\t' '$1!="OK" && $1!="FEHLT"{print $1"\t"$2"\t"$3}' <<<"${alle}" | sort)
echo "offen: ${offen}"
hand_ok=1; [[ "${hand_ist}" == "${hand_soll}" ]] || { hand_ok=0; echo "ABWEICHUNG Handfaelle, ist:"; printf '%s\n' "${hand_ist}"; }
[[ "${offen}" -eq 0 && "${hand_ok}" -eq 1 ]] || exit 1
