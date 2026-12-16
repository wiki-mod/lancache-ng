#!/usr/bin/env bash
# Abgleich calls (inventory.tsv) gegen echte Befehlspositionen aus dem shfmt-AST. Nur lesend.
# Aufruf: bash cmpcalls.sh <scratch-dir> <arbeitsdir>
set -u
D=$1; W=$2
mkdir -p "${W}"
# shellcheck source=SCRIPTDIR/pruef-stderr.sh
source "$(dirname "${BASH_SOURCE[0]}")/pruef-stderr.sh" "${W}/stderr.log"
# shellcheck source=SCRIPTDIR/codetexte.sh
source "$(dirname "${BASH_SOURCE[0]}")/codetexte.sh"
wt_jq=$(worttext_jq)
INV=${D}/inventory.tsv; SRC=${D}/baseline/setup.sh
shfmt -ln bash --to-json <"${SRC}" >"${W}/ast.json" || { echo "FEHLER: shfmt"; exit 2; }
# Jede CallExpr: Zeile des ersten Worts, Argumente (wort_literal oder <dyn>), getrennt durch \037
jq -r "${wt_jq}"'
 .. | objects | select(.Type=="CallExpr" and (.Args|length)>0)
 | [ (.Args[0].Pos.Line|tostring), (.Args | map(wort_lit | gsub("[\n\t]"; " ")) | join("\u001f")) ] | join("\t")' "${W}/ast.json" >"${W}/callexpr.tsv" || exit 2
# Funktionsdefinitionen laut AST (Name, Zeile), zur Kontrolle gegen die Inventur
jq -r '.. | objects | select(.Type=="FuncDecl") | [(.Name.Value), (.Pos.Line|tostring)] | join("\t")' "${W}/ast.json" >"${W}/funcdecl.tsv"
compgen -b | sort -u >"${W}/builtins"; printf '%s\n' '[' ':' '.' >>"${W}/builtins"
awk -F'\t' 'NR>1 && ($2=="FUNC"||$2=="NFUNC"){print $5}' "${INV}" | sort -u >"${W}/syms"
# Element je Zeile (FUNC/TOP; NFUNC-Bereiche gehören zur NFUNC-Zeile)
awk -F'\t' 'NR>1 && ($2=="FUNC"||$2=="TOP"||$2=="NFUNC"){print $1"\t"$2"\t"$3"\t"$4}' "${INV}" >"${W}/elems"
# Parser-Positionen: Befehlsname + durch Wrapper ausgeführter Befehl (Wrapper: Builtins exec/command laut Handbuch 4.1/4.2;
# externe Befehle von setup.sh, die laut --help ein Argument als Befehl ausführen: env, timeout, flock; dazu nohup, sudo, xargs)
# wrapziel(a, n, p): einziger Owner der Wrapper-Regeln (ppos und Form 8, E-0050 §16). a[1..n] literale Wörter (wort_lit),
# a[p] ist der Wrapper; Rückgabe: Index des ausgeführten Worts, 0 ohne (kein Wrapper, command -v/-V, flock -c).
WRAPZIEL_AWK='
 function opt(x){ return substr(x,1,1)=="-" }
 function wrapziel(a, n, p,   nm, i){ nm=a[p]; i=0
   if(nm=="exec"){ i=p+1; while(i<=n && opt(a[i])){ if(a[i]=="-a") i++; i++ } }
   else if(nm=="command"){ if(n>=p+1 && (a[p+1]=="-v"||a[p+1]=="-V")) i=0; else { i=p+1; while(i<=n && opt(a[i])) i++ } }
   else if(nm=="nohup"||nm=="sudo"){ i=p+1; while(i<=n && opt(a[i])) i++ }
   else if(nm=="env"){ i=p+1; while(i<=n && (opt(a[i]) || a[i] ~ /^[A-Za-z_][A-Za-z0-9_]*=/)){ if(a[i]=="-u"||a[i]=="-C"||a[i]=="-S") i++; i++ } }
   else if(nm=="timeout"){ i=p+1; while(i<=n && opt(a[i])){ if(a[i]=="-s"||a[i]=="-k") i++; i++ } i++ }
   else if(nm=="xargs"){ i=p+1; while(i<=n && opt(a[i])){ if(a[i] ~ /^-[IndPLsaE]$/) i++; i++ } }
   else if(nm=="flock"){ i=p+1; while(i<=n && opt(a[i])){ if(a[i]=="-w"||a[i]=="-E"||a[i]=="--timeout"||a[i]=="--wait"||a[i]=="--conflict-exit-code"||a[i]=="--start"||a[i]=="--length") i++; i++ } i++; if(i<=n && (a[i]=="-c"||a[i]=="--command")) i=0 }
   return i }'
awk -F'\t' "${WRAPZIEL_AWK}"'
 { n=split($2,a,"\037"); ln=$1; nm=a[1]; print ln"\t"nm"\tP"
   i=wrapziel(a, n, 1)
   if(i>0 && i<=n) print ln"\t"a[i]"\tW("nm")"
 }' "${W}/callexpr.tsv" >"${W}/ppos.tsv"
# calls-Einträge: id art name zeile
awk -F'\t' 'NR>1 && $10!=""{n=split($10,a,";"); for(i=1;i<=n;i++){e=a[i]; art="D"; if(substr(e,1,1)=="&"){art="R"; e=substr(e,2)} else if(substr(e,1,1)=="?"){art="Q"; e=substr(e,2)}
  p=match(e,/@[0-9]+$/); print $1"\t"art"\t"substr(e,1,p-1)"\t"substr(e,p+1)}}' "${INV}" >"${W}/calls.tsv"
# Abgleich nach Multimenge (name,zeile)
awk -F'\t' -v W="${W}" '
 FILENAME==W"/builtins"{B[$1]=1; next}
 FILENAME==W"/syms"{S[$1]=1; next}
 FILENAME==W"/ppos.tsv"{ k=$2"@"$1; if($2=="<dyn>") {dyn++; next}
    if($2 in S) cls="proj"; else if($2 in B) cls="builtin"; else cls="ext"
    P[k]++; PC[k]=cls; PV[k]=$3; next }
 FILENAME==W"/calls.tsv"{ if($2=="D"){ k=$3"@"$4; C[k]++; CID[k]=$1 } else if($2=="R"){ R[$3"@"$4]++ } next }
 END{
   for(k in P){ c=(k in C)?C[k]:0
     if(PC[k]=="builtin"){ if(c>0) bi_rec++; continue }
     if(c<P[k]) print "FEHLT\t"PC[k]"\t"k"\tparser="P[k]"\tcalls="c"\t"PV[k]
     if(c>P[k]) print "ZUVIEL\t"PC[k]"\t"k"\tparser="P[k]"\tcalls="c }
   for(k in C) if(!(k in P)) print "OHNE_POSITION\t"CID[k]"\t"k"\tcalls="C[k]"\tref="((k in R)?"ja":"nein")
   print "INFO\tdynamische Befehlsnamen im AST: "dyn+0 > "/dev/stderr"
   print "INFO\tBuiltin-Positionen mit calls-Eintrag: "bi_rec+0 > "/dev/stderr"
 }' "${W}/builtins" "${W}/syms" "${W}/ppos.tsv" "${W}/calls.tsv" | sort -t$'\t' -k1,1 -k3,3 >"${W}/cmp.tsv"
# Element-ID zu jeder Zeile anhängen
awk -F'\t' -v W="${W}" 'FILENAME==W"/elems"{id[NR]=$1; k[NR]=$2; a[NR]=$3; z[NR]=$4; m=NR; next}
 { split($3,v,"@"); ln=v[length(v)]+0; e="";
   for(i=1;i<=m;i++) if(ln>=a[i] && ln<=z[i]){ if(k[i]=="NFUNC"){e=id[i]; break} if(e=="") e=id[i] }
   print $0"\t"e }' "${W}/elems" "${W}/cmp.tsv" >"${W}/cmp_el.tsv"
n_ppos=$(wc -l <"${W}/ppos.tsv"); n_calls=$(wc -l <"${W}/calls.tsv"); n_fd=$(wc -l <"${W}/funcdecl.tsv")
echo "Parser-Positionen: ${n_ppos}  calls-Einträge: ${n_calls}  FuncDecl: ${n_fd}"
cut -f1,2 "${W}/cmp_el.tsv" | sort | uniq -c
echo "== Summe (Exitcode 1 bei FEHLT/ZUVIEL oder abweichenden Handfaellen)"
[[ -f "${W}/cmp_el.tsv" ]] || { echo "FEHLT Ausgabedatei ${W}/cmp_el.tsv"; exit 1; }
cat "${W}/cmp_el.tsv"
offen=$(awk '/^(FEHLT|ZUVIEL)/{n++} END{print n+0}' "${W}/cmp_el.tsv")
# Dynamische Befehlspositionen (<dyn>) zeilengenau gegen ?-Eintraege in calls
awk -F'\t' -v W="${W}" 'FILENAME==W"/ppos.tsv"{ if($2=="<dyn>"){ P[$1]++; PV[$1]=$3 } next }
 $2=="Q"{ Q[$4]++; QI[$4]=$1 }
 END{ for(l in P){ q=(l in Q)?Q[l]:0; if(q<P[l]) print "DYN-OHNE-Q\t"l"\t"PV[l]"\tparser="P[l]"\tcalls="q; else print "DYN-OK\t"l"\t"PV[l]"\t"QI[l] }
      for(l in Q) if(!(l in P) || Q[l]>P[l]) print "Q-OHNE-DYN\t"l"\t"QI[l]"\tcalls="Q[l] }' "${W}/ppos.tsv" "${W}/calls.tsv" | LC_ALL=C sort -t$'\t' -k2n >"${W}/dyn.tsv"
cut -f1 "${W}/dyn.tsv" | sort | uniq -c; awk '!/^DYN-OK/' "${W}/dyn.tsv"
n_q=$(awk '/^Q-OHNE-DYN/{n++} END{print n+0}' "${W}/dyn.tsv"); offen=$((offen + n_q))
# Builtins auf Befehlsposition duerfen keinen calls-Eintrag haben (E-0044)
bi_calls=$(awk -F'\t' 'FILENAME==ARGV[1]{B[$1]=1; next} $2=="D" && ($3 in B){print $1"\t"$3"@"$4}' "${W}/builtins" "${W}/calls.tsv")
[[ -z "${bi_calls}" ]] || { echo "FEHLT-Bedingung Builtin mit calls-Eintrag:"; printf '%s\n' "${bi_calls}"; offen=$((offen+1)); }
# Handfaelle: docker@2644 ueber env in I-0159 und die dynamische Wrapper-Position 2643 davor (E-0044); jede Abweichung ist offen.
hand_soll=$(printf '%s\t%s\t%s\n' DYN-OHNE-Q 2643 'W(env)' OHNE_POSITION I-0159 docker@2644 | LC_ALL=C sort)
hand_ist=$( { awk -F'\t' '$1=="OHNE_POSITION"{print $1"\t"$2"\t"$3}' "${W}/cmp_el.tsv"; awk -F'\t' '$1=="DYN-OHNE-Q"{print $1"\t"$2"\t"$3}' "${W}/dyn.tsv"; } | LC_ALL=C sort)
# Builtin-Aufrufstellen (Auftrag 5.3: jede Aufrufstelle einzeln, auch Builtins): aus dem AST abgeleitet und dem Element
# zugeordnet, nicht im Inventar gepflegt. Quellen: Befehls- und Wrapper-Positionen (ppos) mit Builtin-Namen,
# DeclClause (declare/local/export/readonly/typeset, Handbuch 4.2) und LetClause (let). [[ ]] ist ein Schluesselwort (3.2.5.2).
{ awk -F'\t' 'FILENAME==ARGV[1]{B[$1]=1; next} ($2 in B){print $1"\t"$2"\t"$3}' "${W}/builtins" "${W}/ppos.tsv"
  jq -r '.. | objects | select(.Type=="DeclClause") | "\(.Variant.Pos.Line)\t\(.Variant.Value)\tDecl"' "${W}/ast.json"
  jq -r '.. | objects | select(.Type=="LetClause") | "\(.Pos.Line)\tlet\tLet"' "${W}/ast.json"
} >"${W}/bsites0" || { echo "FEHLER: Builtin-Aufrufstellen"; exit 2; }
awk -F'\t' -v W="${W}" 'FILENAME==W"/elems"{id[NR]=$1; k[NR]=$2; a[NR]=$3; z[NR]=$4; m=NR; next}
 { ln=$1+0; e=""; for(i=1;i<=m;i++) if(ln>=a[i] && ln<=z[i]){ if(k[i]=="NFUNC"){e=id[i]; break} if(e=="") e=id[i] }
   print (e==""?"OHNE-ELEMENT":e)"\t"$1"\t"$2"\t"$3 }' "${W}/elems" "${W}/bsites0" | LC_ALL=C sort -t$'\t' -k2,2n -k3,3 -s >"${W}/builtin_sites.tsv"
echo "== Builtin-Aufrufstellen (abgeleitet aus dem AST, je Stelle: Element, Zeile, Builtin, Art P|W(wrapper)|Decl|Let)"
n_bs=$(wc -l <"${W}/builtin_sites.tsv"); n_bs0=$(wc -l <"${W}/bsites0")
echo "Anzahl: ${n_bs} (Zeilen in bsites0: ${n_bs0})"
cut -f3 "${W}/builtin_sites.tsv" | sort | uniq -c | sort -rn | paste -sd' '
cat "${W}/builtin_sites.tsv"
[[ ${n_bs} -eq ${n_bs0} ]] || { echo "FEHLER: Builtin-Aufrufstellen verloren"; offen=$((offen+1)); }
grep -q '^OHNE-ELEMENT' "${W}/builtin_sites.tsv" && { echo "FEHLER: Builtin-Aufrufstelle ohne Element"; offen=$((offen+1)); }
# == callers (Pass 2, E-0050): Soll je Zeile aus calls, Kandidaten- und Einstiegstabelle; Pruefung von Spalte 17
DYNT=${D}/evidence/raw/p2-dyn-kandidaten.tsv; EINT=${D}/evidence/raw/p2-einstiege.tsv; EXTS=${D}/evidence/raw/p2-extern-stellen.txt
for f in "${DYNT}" "${EINT}" "${EXTS}"; do [[ -s ${f} ]] || { echo "FEHLER: fehlt oder leer: ${f}"; exit 2; }; done
# Argumente je Aufruf: Aufrufzeile, Index, Zeile des Worts, Befehlsname, Wort (wort_lit)
jq -r "${wt_jq}"'
 .. | objects | select(.Type=="CallExpr" and (.Args|length)>0)
 | (.Args[0].Pos.Line|tostring) as $l | (.Args[0]|wort_lit) as $k | (.Args|to_entries[])
 | [ $l, (.key|tostring), (.value.Pos.Line|tostring), $k, (.value | wort_lit | gsub("[\n\t]"; " ")) ] | join("\t")' "${W}/ast.json" >"${W}/callargs.tsv" || exit 2
# Form 8 (E-0050 §16): setup.sh als neuer Prozess über einen Interpreter. Je Wort jeder CallExpr: Kennung (Offset des
# Befehlsworts), Zeile, Index, Form (wort_form), Literal (wort_lit); je Zuweisung (Assign ohne Naked): Name, Zeile, Form.
jq -r "${wt_jq}"'
 .. | objects | select(.Type=="CallExpr" and (.Args|length)>0)
 | (.Args[0].Pos.Offset|tostring) as $o | (.Args[0].Pos.Line|tostring) as $l | (.Args|to_entries[])
 | [ $o, $l, (.key|tostring), (.value | wort_form | gsub("[\n\t]"; " ")), (.value | wort_lit | gsub("[\n\t]"; " ")) ] | join("\t")' "${W}/ast.json" >"${W}/callform.tsv" || exit 2
jq -r "${wt_jq}"'
 .. | objects | select(has("Name") and (has("Type")|not) and (has("Body")|not) and ((.Naked // false)|not))
 | [ .Name.Value, (.Pos.Line|tostring), (if .Value then (.Value | wort_form | gsub("[\n\t]"; " ")) else "" end) ] | join("\t")' "${W}/ast.json" >"${W}/assigns.tsv" || exit 2
# Ausgaben: proz.tsv (Element, Zeile, Interpreter, Unterbefehl, Pfadform) je erkannter Stelle; setupsh-stellen.tsv (Beleg
# ohne Prüfwirkung): jedes Wort mit setup.sh in der Form und jede Interpreter-Stelle, je mit Einordnung.
awk -F'\t' -v OFS='\t' -v W="${W}" "${WRAPZIEL_AWK}"'
 function einheit(z,   i, e){ e=""; for(i=1;i<=m;i++) if(z>=ea[i] && z<=ez[i]){ if(ek[i]=="NFUNC") return eid[i]; if(e=="") e=eid[i] } return (e==""?"OHNE-ELEMENT":e) }
 function var_setup(x,   v){ if(x !~ /^\$[A-Za-z_][A-Za-z0-9_]*$/) return 0; v=substr(x,2); return (na[v]>0 && ns[v]==na[v]) }
 function stelle(   p, q, j, s, cls, w){
   p=1; while((q=wrapziel(a, n, p))>0 && q<=n) p=q
   s=0
   if(a[p]=="bash" || a[p]=="sh"){ j=p+1
     while(j<=n && (substr(f[j],1,1)=="-" || substr(f[j],1,1)=="+")){ if(a[j]=="-c"){ j=0; break } if(a[j] ~ /^([-+][oO]|--rcfile|--init-file)$/) j++; j++ }
     if(j>0 && j<=n){ s=j; w=(index(f[j],"setup.sh") || var_setup(f[j])) ? "erkannt" : "nicht-erkannt"
       print einheit(L), L, a[1], a[p], f[j], (j<n ? a[j+1] : "-"), w > (W "/interp.tsv")
       if(w=="erkannt") print einheit(L), L, a[p], (j<n ? a[j+1] : "<fehlt>"), f[j] > (W "/proz.tsv") }
     else print einheit(L), L, a[1], a[p], "-c oder ohne Skript", "-", "nicht-erkannt" > (W "/interp.tsv") }
   for(j=1;j<=n;j++) if(index(f[j],"setup.sh") || var_setup(f[j])){
     if(j==p) cls="befehlswort (Form 3)"; else if(j==s) cls="interpreter-skript (Form 8)"; else if(a[1]=="exec_setup_sh" && j==2) cls="argument exec_setup_sh (Form 3)"; else cls="sonst"
     print einheit(L), L, j-1, a[1], f[j], cls > (W "/setupsh-stellen.tsv") }
   # Interpreter-Wort an beliebiger Stelle (auch hinter Wrappern, die wrapziel nicht kennt)
   for(j=1;j<=n;j++) if((a[j]=="bash" || a[j]=="sh") && j!=p) print einheit(L), L, a[1], a[j], "wort " (j-1) " (nicht ausgeführte Position)", "-", "nicht-erkannt" > (W "/interp.tsv") }
 FILENAME==W"/assigns.tsv" { na[$1]++; if(index($3,"setup.sh")) ns[$1]++; next }
 FILENAME==W"/elems" { m++; eid[m]=$1; ek[m]=$2; ea[m]=$3+0; ez[m]=$4+0; next }
 { if($1!=o){ if(o!="") stelle(); o=$1; n=0; L=$2+0 } n++; f[n]=$4; a[n]=$5 }
 END { if(o!="") stelle() }' "${W}/assigns.tsv" "${W}/elems" "${W}/callform.tsv" || { echo "FEHLER: Form-8-Erkennung"; exit 2; }
touch "${W}/proz.tsv" "${W}/interp.tsv" "${W}/setupsh-stellen.tsv"
awk -F'\t' -v OFS='\t' -v W="${W}" -v DYNT="${DYNT}" -v EINT="${EINT}" -v EXTS="${EXTS}" -v SRC="${SRC}" -v INV="${INV}" '
 function feh(t){ print "CALLERS-FEHLER\t" t; nf++ }
 function add(z, key, e){ if(!((z SUBSEP e) in seen)){ seen[z SUBSEP e]=1; ent[z]=ent[z] key "\034" e "\035" } }
 function argi(r, z, nm,   i){ if(r=="nach--"){ for(i=1;i<cnt[z SUBSEP nm];i++) if(A[z SUBSEP nm SUBSEP i]=="--") return i+1; return -1 }
   if(r=="opt+4"){ i=1; while(substr(A[z SUBSEP nm SUBSEP i],1,2)=="--") i+=(A[z SUBSEP nm SUBSEP i]=="--none")?2:1; return i+4 }
   return r+0 }
 FILENAME==SRC { txt[FNR]=$0; next }
 FILENAME==INV { if(FNR==1) next
   kind[$1]=$2; sym[$1]=$5; von[$1]=$3; bis[$1]=$4; ids[++ni]=$1; ist[$1]=$17
   if($2=="FUNC"||$2=="NFUNC") fid[$5]=$1
   n=split($10,a,";"); for(i=1;i<=n;i++){ e=a[i]; p=match(e,/@[0-9]+$/); nm=substr(e,1,p-1); ln=substr(e,p+1)
     if(substr(e,1,1)=="?"){ Q[$1 SUBSEP ln]=1; nq++; qid[nq]=$1; qln[nq]=ln }
     else if(substr(e,1,1)=="&"){ R[$1 SUBSEP substr(nm,2) SUBSEP ln]=1; re[++nr]=$1 SUBSEP substr(nm,2) SUBSEP ln }
     else { Dk[$1 SUBSEP nm SUBSEP ln]=1; de[++nd]=$1 SUBSEP nm SUBSEP ln; ds[nm]=ds[nm] $1 "@" ln " " } }
   next }
 FILENAME==W"/callargs.tsv" { k=$1 SUBSEP $4; if($2==0) n0[k]++; A[k SUBSEP $2]=$5; WL[k SUBSEP $2]=$3; if($2+1>cnt[k]) cnt[k]=$2+1; next }
 FILENAME==EXTS { if($0 ~ /^#/) next; p=index($0,":"); q=index(substr($0,p+1),":"); ex[substr($0,1,p-1) SUBSEP substr($0,p+1,q-1)]=substr($0,p+q+1); next }
 FILENAME==DYNT { if(FNR==1){ if($0!="stelle_id\tstelle_zeile\tart\taufruf\tbeleg_id\taufrufzeile\targ\tkandidat\ttextzeile") feh("Kopf " DYNT); next }
   m++; if(NF!=9) feh("Spaltenzahl Zeile " FNR)
   for(i=1;i<=9;i++) r[m,i]=$i
   if(!(($1 SUBSEP $2) in Q)) feh("Stelle ohne ?-Eintrag in calls: " $1 "@" $2)
   if($3!~/^(direkt|kette|quelle|weiter|selbst)$/) feh("art " $3 " Zeile " FNR)
   if($8!~/^(I-[0-9]{4}|extern:[^ ]+|ohne:(leer|stdin|standard|weitergereicht))$/) feh("kandidat " $8 " Zeile " FNR)
   cov[$1 SUBSEP $2 SUBSEP $5 SUBSEP $6]=1; rows[$1 SUBSEP $2]++
   z=$6; nm=$4; k=z SUBSEP nm
   if($3=="selbst"){ if($4!="-" || $5!=$1) feh("selbst ohne Bezug auf die Stelle, Zeile " FNR) }
   else { if(!(($5 SUBSEP nm SUBSEP z) in Dk)) feh("kein Aufruf " nm "@" z " in " $5 ", Zeile " FNR)
     if(n0[k]!=1) feh("Aufruf " nm "@" z " im AST " (n0[k]+0) "-mal, Zeile " FNR)
     if($3=="direkt" && nm!=sym[$1]) feh("direkt, aber Aufruf " nm " ist nicht " sym[$1] ", Zeile " FNR) }
   i=($7=="-")?-1:argi($7, z, nm)
   if($8 ~ /^I-/){ if(!($8 in kind)) feh("unbekannter Kandidat " $8)
     if($8=="I-0444"){ t=($3=="selbst")?txt[$9]:txt[WL[k SUBSEP i]]; if(t !~ /setup\.sh/) feh("I-0444 ohne setup.sh im Beleg, Zeile " FNR) }
     else if($3=="selbst"){ if(!(($5 SUBSEP sym[$8] SUBSEP z) in R)) feh("kein &" sym[$8] "@" z " in " $5 ", Zeile " FNR) }
     else { if(i<0 || A[k SUBSEP i]!=sym[$8]) feh("Argument " $7 " an " nm "@" z " ist nicht " sym[$8] ", Zeile " FNR)
       else if(!(($5 SUBSEP sym[$8] SUBSEP WL[k SUBSEP i]) in R)) feh("kein &" sym[$8] "@" WL[k SUBSEP i] " in " $5 ", Zeile " FNR) }
     add($8, sprintf("%08d3%s", $2, $1), "?" $1 "@" $2) }
   else if($8 ~ /^extern:/){ w=substr($8,8)
     if($7!="-"){ if(A[k SUBSEP i]!=w) feh("Argument " $7 " an " nm "@" z " ist nicht " w ", Zeile " FNR) }
     else if($9=="-" || index(txt[$9], w)==0) feh("extern " w " nicht in Zeile " $9 ", Zeile " FNR) }
   else if($8=="ohne:leer" || $8=="ohne:standard"){ if(i>=0 && i<cnt[k] && ($8=="ohne:standard" || A[k SUBSEP i]!="")) feh($8 ", aber Argument " $7 " belegt an " nm "@" z ", Zeile " FNR) }
   else if($8=="ohne:stdin"){ if(argi("nach--", z, nm)>=0) feh("ohne:stdin, aber -- an " nm "@" z ", Zeile " FNR) }
   else if($8=="ohne:weitergereicht"){ if($3!="weiter") feh("ohne:weitergereicht nur bei art weiter, Zeile " FNR) }
   next }
 FILENAME==W"/proz.tsv" { PZ[$1 SUBSEP $2]++; PZI[$1 SUBSEP $2]=$3; PZU[$1 SUBSEP $2]=$4; next }
 FILENAME==EINT { if(FNR==1){ if($0!="form\tbeleg\tunterbefehl") feh("Kopf " EINT); next }
   if(NF!=3) feh("Spaltenzahl Einstieg Zeile " FNR)
   if($1=="unit"){ split($2,b,"@"); l=b[2]+0
     if(!(b[1] in kind) || l<von[b[1]]+0 || l>bis[b[1]]+0) feh("unit-Zeile nicht im Element: " $2)
     if(index(txt[l], $3)==0 || (txt[l] txt[l-1]) !~ /setup[._]sh/) feh("unit-Beleg stimmt nicht: " $2 " " $3)
     add("I-0444", sprintf("4%08d%s", l, b[1]), "unit:" $2 ":" $3) }
   else if($1=="ext"){ p=match($2,/@[0-9]+$/); pf=substr($2,1,p-1); l=substr($2,p+1)+0
     if(!((pf SUBSEP l) in ex) || index(ex[pf SUBSEP l], $3)==0 || (ex[pf SUBSEP l] ex[pf SUBSEP (l-1)]) !~ /_ci_setup_run|setup\.sh/) feh("ext-Beleg stimmt nicht: " $2 " " $3)
     add("I-0444", sprintf("5%s%08d", pf, l), "ext:" $2 ":" $3) }
   else if($1=="proz"){ split($2,b,"@"); l=b[2]+0; s=b[1] SUBSEP l; prow[s]++
     if(!(s in PZ)) feh("proz ohne erkannte Interpreter-Stelle im Element: " $2)
     else { u=PZU[s]; nl=(u=="<dyn>" || u=="<fehlt>")
       # Form 7 (§16): nicht literaler oder fehlender Unterbefehl nur als UNKNOWN, ein literaler nur als er selbst
       if(nl ? ($3!="UNKNOWN") : (u!=$3)) feh("proz-Unterbefehl stimmt nicht: " $2 " " $3 ", AST: " u)
       if(!((b[1] SUBSEP PZI[s] SUBSEP l) in Dk)) feh("kein " PZI[s] "@" l " in calls von " b[1]) }
     if($3=="UNKNOWN") add("I-0444", sprintf("7%08d%s", l, b[1]), "UNKNOWN:proz " $2 " Unterbefehl nicht literal")
     else add("I-0444", sprintf("3%08d%s", l, b[1]), "proz:" $2 ":" $3) }
   else if($1=="cli"){ if($2!="-" || $3!="-") feh("cli-Zeile mit Beleg"); add("I-0444", "6", "cli") }
   else feh("unbekannte form " $1)
   next }
 END {
   # Formen 1 und 2 aus calls
   for(j=1;j<=nd;j++){ split(de[j],v,SUBSEP); if(v[2] in fid) add(fid[v[2]], sprintf("%08d1%s", v[3], v[1]), v[1] "@" v[3]) }
   for(j=1;j<=nr;j++){ split(re[j],v,SUBSEP); if(v[2] in fid) add(fid[v[2]], sprintf("%08d2%s", v[3], v[1]), "&" v[1] "@" v[3]) }
   # kette und weiter gegen die anderen Zeilen
   for(j=1;j<=m;j++){
     if(r[j,3]=="kette"){ ok=0; for(x=1;x<=m;x++) if(sym[r[x,1]]==r[j,4] && r[x,5]==r[j,5] && r[x,6]==r[j,6] && r[x,8]==r[j,1]) ok=1
       if(!ok) feh("kette ohne passende Zeile des Wrappers: " r[j,1] "@" r[j,2] " an " r[j,5] "@" r[j,6]) }
     if(r[j,3]=="weiter"){ ok=0; for(x=1;x<=m;x++) if(r[x,1]==r[j,1] && r[x,2]==r[j,2] && r[x,3]=="quelle" && r[x,4]==sym[r[j,5]]) ok=1
       if(!ok) feh("weiter ohne quelle-Zeile fuer " sym[r[j,5]]) } }
   # Vollstaendigkeit je Stelle
   for(j=1;j<=nq;j++){ s=qid[j] SUBSEP qln[j]
     if(!(s in rows)){ feh("Stelle ohne Zeile in der Kandidatentabelle: " qid[j] "@" qln[j]); continue }
     nurselbst=1; split("",need)
     for(x=1;x<=m;x++) if(r[x,1]==qid[j] && r[x,2]==qln[j]){ if(r[x,3]!="selbst") nurselbst=0
       if(r[x,3]=="quelle"){ n=split(ds[r[x,4]],a," "); for(i=1;i<=n;i++){ split(a[i],b,"@"); need[b[1] SUBSEP b[2]]=1 } } }
     if(nurselbst) continue
     n=split(ds[sym[qid[j]]],a," "); for(i=1;i<=n;i++){ split(a[i],b,"@"); need[b[1] SUBSEP b[2]]=1 }
     for(x=1;x<=m;x++) if(r[x,8]==qid[j] && r[x,3]!="selbst") need[r[x,5] SUBSEP r[x,6]]=1
     for(t in need){ split(t,b,SUBSEP); if(!((qid[j] SUBSEP qln[j] SUBSEP b[1] SUBSEP b[2]) in cov)) feh("Aufrufstelle ohne Zeile: " qid[j] "@" qln[j] " an " b[1] "@" b[2]) } }
   for(t in rows){ split(t,b,SUBSEP); if(!((b[1] SUBSEP b[2]) in Q)) feh("Tabellenzeile ohne Stelle: " b[1] "@" b[2]) }
   # Form 8: jede im AST erkannte Interpreter-Stelle hat genau eine proz-Zeile
   for(t in PZ){ split(t,b,SUBSEP); if(PZ[t]!=1 || prow[t]!=1) feh("Interpreter-Stelle " b[1] "@" b[2] ": im AST " PZ[t] "-mal, proz-Zeilen " (prow[t]+0)) }
   # Soll je Zeile, Grammatik und Vergleich mit Spalte 17
   belegt=0
   for(j=1;j<=ni;j++){ id=ids[j]
     if(kind[id]=="K") soll="-"
     else { n=split(ent[id],a,"\035"); n--; split("",srt)
       for(i=1;i<=n;i++){ x=a[i]; y=i-1; while(y>0 && srt[y]>x){ srt[y+1]=srt[y]; y-- } srt[y+1]=x }
       soll=""
       for(i=1;i<=n;i++){ split(srt[i],v,"\034"); soll=soll (soll==""?"":";") v[2] }
       if(kind[id]=="TOP") soll="start" (soll==""?"":";" soll); else if(soll=="") soll="-" }
     print id, soll > (W "/callers-soll.tsv")
     if(ist[id]!="") belegt++
     iv[id]=ist[id]; sv[id]=soll }
   for(j=1;j<=ni;j++){ id=ids[j]
     if(belegt==0) continue
     n=split(iv[id],a,";")
     for(i=1;i<=n;i++){ e=a[i]
       if(e !~ /^(start|-|cli|I-[0-9]{4}@[0-9]+|&I-[0-9]{4}@[0-9]+|\?I-[0-9]{4}@[0-9]+|proz:I-[0-9]{4}@[0-9]+:[a-z][a-z-]*|unit:I-[0-9]{4}@[0-9]+:[a-z][a-z-]*|ext:[^@;]+@[0-9]+:[a-z][a-z-]*|UNKNOWN:[^;]+)$/) feh("Grammatik " id ": " e)
       if(e=="start" && kind[id]!="TOP") feh("start ausserhalb TOP: " id)
       if(e ~ /^(unit:|ext:|proz:|cli$)/ && id!="I-0444") feh("Einstieg ausserhalb I-0444: " id)
       if(e=="-" && n>1) feh("- nicht allein: " id) }
     if(iv[id]=="") feh("Spalte 17 leer: " id)
     else if(iv[id]!=sv[id]) feh("Spalte 17 ungleich Soll: " id " ist=" iv[id] " soll=" sv[id]) }
   print "callers: Tabellenzeilen " m ", Stellen " nq ", Zeilen mit Spalte 17 " belegt " von " ni (belegt==0 ? " (noch nicht uebernommen)" : "")
   print "callers-fehler: " nf+0
 }' "${SRC}" "${INV}" "${W}/callargs.tsv" "${EXTS}" "${DYNT}" "${W}/proz.tsv" "${EINT}" >"${W}/callers.out" || { echo "FEHLER: callers-Abschnitt"; exit 2; }
echo "== callers (E-0050)"
cat "${W}/callers.out"
echo "== Form 8, Interpreter-Stellen (E-0050 §16; Element, Zeile, Befehlswort, Interpreter, Pfadform, Unterbefehl, Einordnung)"
LC_ALL=C sort -t$'\t' -k2,2n -k4,4 "${W}/interp.tsv"
echo "== setup.sh in Wörtern von CallExpr (Beleg ohne Prüfwirkung; Element, Zeile, Index, Befehlswort, Form, Einordnung)"
LC_ALL=C sort -t$'\t' -k2,2n -k3,3n "${W}/setupsh-stellen.tsv"
n_cf=$(awk '/^CALLERS-FEHLER/{n++} END{print n+0}' "${W}/callers.out"); offen=$((offen + n_cf))
echo "offen: ${offen}"
hand_ok=1; [[ "${hand_ist}" == "${hand_soll}" ]] || { hand_ok=0; echo "ABWEICHUNG Handfaelle, ist:"; printf '%s\n' "${hand_ist}"; }
[[ "${offen}" -eq 0 && "${hand_ok}" -eq 1 ]] || exit 1
