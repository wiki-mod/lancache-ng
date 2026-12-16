#!/usr/bin/env bash
# Schliessende Pruefung der Klasse "direkte Wirkung fehlt in effects_direct" nach bash-Handbuch 3.1.1/3.7.1/3.7.4. Nur lesend.
# Aufruf: bash cmpclosure.sh <scratch-dir> <arbeitsdir>
set -u
D=$1; W=$2
mkdir -p "${W}"
# shellcheck source=SCRIPTDIR/pruef-stderr.sh
source "$(dirname "${BASH_SOURCE[0]}")/pruef-stderr.sh" "${W}/stderr.log"
# shellcheck source=SCRIPTDIR/codetexte.sh
source "$(dirname "${BASH_SOURCE[0]}")/codetexte.sh"
# shellcheck source=SCRIPTDIR/stdinquelle.sh
source "$(dirname "${BASH_SOURCE[0]}")/stdinquelle.sh"
wt_jq=$(worttext_jq)
sq_jq=$(stdin_quelle_jq)
INV=${D}/inventory.tsv; SRC=${D}/baseline/setup.sh
shfmt -ln bash --to-json <"${SRC}" >"${W}/ast.json" || { echo "FEHLER: shfmt"; exit 2; }
awk -F'\t' 'NR>1 && ($2=="FUNC"||$2=="TOP"||$2=="NFUNC"){print $1"\t"$2"\t"$3"\t"$4}' "${INV}" >"${W}/elems"
awk -F'\t' 'NR>1{print $1"\t"$10"\t"$14"\t"$8"\t"$12}' "${INV}" >"${W}/fields"
compgen -b | sort -u >"${W}/builtins"; printf '%s\n' '[' ':' '.' >>"${W}/builtins"
elem_awk='BEGIN{while((getline l < EL)>0){split(l,v,"\t"); m++; id[m]=v[1]; k[m]=v[2]; a[m]=v[3]; z[m]=v[4]} while((getline l < FD)>0){split(l,v,"\t"); C[v[1]]=v[2]; E[v[1]]=v[3]; IN[v[1]]=v[4]; VW[v[1]]=v[5]}}
 function elem(ln,   i,e){ e=""; for(i=1;i<=m;i++) if(ln>=a[i]&&ln<=z[i]){ if(k[i]=="NFUNC") return id[i]; if(e=="") e=id[i] } return e }
 function haseff(e,re,   n,x,j){ n=split(E[e],x,";"); for(j=1;j<=n;j++) if(x[j] ~ re) return 1; return 0 }'
# Alle CallExpr: Zeile, Argumente (wort_literal oder <dyn>, ohne Zeilenumbruch)
jq -r "${wt_jq}"'
 .. | objects | select(.Type=="CallExpr" and (.Args|length)>0)
 | [ (.Args[0].Pos.Line|tostring), (.Args | map(wort_lit | gsub("[\n\t]"; " ")) | join("\u001f")) ] | join("\t")' "${W}/ast.json" >"${W}/callexpr.tsv"

echo "== Z1 Externe Werkzeuge mit Datei-Operanden bzw. schreibender Form"
awk -F'\t' -v EL="${W}/elems" -v FD="${W}/fields" "${elem_awk}"'
 BEGIN{ split("awk sed grep jq",P1," "); for(i in P1) PROG[P1[i]]=1
        split("cat sort cut sha256sum stat cmp du readlink realpath tail head base64 find ls tar gzip",F1," "); for(i in F1) FILES[F1[i]]=1
        # Optionen mit eigenem Argument je Werkzeug
        OA["awk"]="-F -v -f"; OA["sed"]="-e -f"; OA["grep"]="-e -f -m -A -B -C"; OA["jq"]="--arg --argjson -f --slurpfile --rawfile"
        OA["sort"]="-t -k -o -S -T"; OA["cut"]="-d -f -c -b"; OA["tail"]="-n -c"; OA["head"]="-n -c"; OA["stat"]="-c --format --printf"
        OA["base64"]="-w"; OA["du"]="--max-depth -d"; OA["tar"]="-C -f --exclude"; OA["find"]=""; OA["readlink"]=""; OA["realpath"]="--relative-to"
 }
 { n=split($2,ar,"\037"); t=ar[1]; if(!(t in PROG) && !(t in FILES)) next
   e=elem($1+0); nf=0; wr=""; prog=(t in PROG)?1:0; split(OA[t],oa," "); delete OPT; for(j in oa) OPT[oa[j]]=1
   if(t=="jq") { OPT["--arg"]=2; OPT["--argjson"]=2; OPT["--slurpfile"]=2; OPT["--rawfile"]=2 }
   tstd=0; unb=0
   for(i=2;i<=n;i++){ x=ar[i]
     if(prog && x=="<dyn>" && (t=="jq"||t=="awk"||t=="sed"||t=="grep")){ unb=1; prog=0; continue }
     if(t=="sed" && x ~ /^-i/) wr=wr" sed-i"; if(t=="sort" && (x=="-o"||x ~ /^-o./)) wr=wr" sort-o"
     if(t=="find" && (x=="-delete"||x=="-exec"||x=="-execdir")) wr=wr" find"x
     if(t=="tar" && x ~ /^-?[a-zA-Z]*x/ && x !~ /^--/) wr=wr" tar-x"; if(t=="tar" && x ~ /^-?[a-zA-Z]*c/ && x !~ /^--/) wrc=1
     if(t=="tar" && x !~ /^--/ && x ~ /^-?[a-zA-Z]*f$/){ if(ar[i+1]=="-") tstd=1; else nf++; i++; continue }
     if(t=="gzip" && x ~ /^-[a-z]*c/) gzc=1
     if(x ~ /^-/ && x!="-" && x!="--"){ if(x in OPT){ i+=(OPT[x]==2?2:1); if((t=="awk"||t=="sed"||t=="grep") && (x=="-e"||x=="-f")) prog=0 } continue }
     if(x=="--") continue
     if(t=="find"){ if(x ~ /^[(!)]$/ || x ~ /^-/) continue; if(nf==0 || x !~ /^-/) { nf++; } break }
     if(prog){ prog=0; continue }
     nf++ }
   if(t=="gzip" && !gzc) wr=wr" gzip-inplace"; gzc=0
   if(t=="tar" && wrc && !tstd) wr=wr" tar-c"; wrc=0
   if(t=="find" && nf==0) nf=1
   need=""; if(nf>0 && !haseff(e,"^(via:[^:]+:)?(R:file|R:fs|R:sys|R:dotenv|R:fd|T:tmp|P:file|P:fs|D:file|D:fs|B:file|R:git)")) need=need" lesen"
   if(wr!="" && !haseff(e,"^(via:[^:]+:)?(P:file|P:fs|D:file|D:fs|T:tmp|B:file)")) need=need" schreiben("wr")"
   print (need==""?"OK":(unb?"UNBESTIMMT(dynamisches Argument vor dem Programm)"need:"FEHLT"need))"\t"e"\t"$1"\t"t"\tdateioperanden="nf (wr==""?"":"\tschreibend="wr) }' "${W}/callexpr.tsv" | sort -t$'\t' -k3n >"${W}/z1"
awk -F'\t' '{print $1}' "${W}/z1" | sort | uniq -c
awk '!/^OK\t/' "${W}/z1"

echo "== Z2 Dateitests ([[ ]] und test/[) -> R:fs bzw. R:tty"
jq -r '.. | objects | select(.Type=="UnaryTest" and (.Op|test("^-[LbcdefghkprsSuwxGNO]$|^-t$"))) | [(.OpPos.Line|tostring), .Op] | join("\t")' "${W}/ast.json" >"${W}/utests"
jq -r '.. | objects | select(.Type=="BinaryTest" and (.Op=="-ef" or .Op=="-nt" or .Op=="-ot")) | [(.OpPos.Line|tostring), .Op] | join("\t")' "${W}/ast.json" >>"${W}/utests"
awk -F'\t' '{n=split($2,a,"\037"); if(a[1]=="test"||a[1]=="["){ for(i=2;i<=n;i++) if(a[i] ~ /^-[LbcdefghkprsSuwxGNO]$|^-t$|^-ef$|^-nt$|^-ot$/) print $1"\t"a[i] }}' "${W}/callexpr.tsv" >>"${W}/utests"
awk -F'\t' -v EL="${W}/elems" -v FD="${W}/fields" "${elem_awk}"'
 { e=elem($1+0); re=($2=="-t")?"^(R:tty|R:fd)":"^(via:[^:]+:)?(R:fs|R:file|R:dotenv|R:sys|R:git|T:tmp|P:fs|P:file|D:fs|D:file|B:file)"
   print (haseff(e,re)?"OK":"FEHLT")"\t"e"\t"$1"\t"$2 }' "${W}/utests" | sort -t$'\t' -k3n | sort -u >"${W}/z2"
awk -F'\t' '{print $1}' "${W}/z2" | sort | uniq -c
awk '!/^OK\t/' "${W}/z2"

echo "== Z2b Pfadnamen-Expansion (3.5.8, wort_expansion pfad in feldwoertern: Befehlswoerter, for-Listen, Umleitungswoerter, Array-Elemente) -> R:fs"
jq -r "${wt_jq}"'feldwoerter | select(wort_expansion | index("pfad")) | [(.Pos.Line|tostring), wort_form] | join("\t")' "${W}/ast.json" | sort -u >"${W}/globs"
awk -F'\t' -v EL="${W}/elems" -v FD="${W}/fields" "${elem_awk}"'
 { e=elem($1+0); print (haseff(e,"^(via:[^:]+:)?(R:fs|R:file|T:tmp|P:fs|P:file|D:fs|D:file)")?"OK":"PRUEFEN")"\t"e"\t"$1"\t"$2 }' "${W}/globs" | sort -t$'\t' -k3n >"${W}/z2b"
cat "${W}/z2b"

echo "== Z3 Builtins auf Befehlsposition (geschlossene Liste mit Anzahl)"
awk -F'\t' -v BI="${W}/builtins" 'BEGIN{while((getline l < BI)>0) B[l]=1} {split($2,a,"\037"); if(a[1] in B) c[a[1]]++} END{for(k in c) print k"\t"c[k]}' "${W}/callexpr.tsv" | sort >"${W}/z3"
cat "${W}/z3"
echo "-- exec mit Befehl (nicht nur Umleitung)"
awk -F'\t' '{n=split($2,a,"\037"); if(a[1]=="exec" && n>1) print $1"\t"$2}' "${W}/callexpr.tsv" | tr '\037' ' '
echo "-- unset / export -n"
awk -F'\t' '{n=split($2,a,"\037"); if(a[1]=="unset" || (a[1]=="export" && a[2]=="-n")) print $1"\t"$2}' "${W}/callexpr.tsv" | tr '\037' ' '
jq -r "${wt_jq}"'.. | objects | select(.Type=="DeclClause" and (.Variant.Value=="unset" or .Variant.Value=="export")) | select(any(.Args[]; (.Value|wort_literal)=="-n")) | (.Pos.Line|tostring)' "${W}/ast.json"
echo "-- eval / source / . / coproc"
awk -F'\t' '{split($2,a,"\037"); if(a[1]=="eval"||a[1]=="source"||a[1]=="."||a[1]=="coproc") print $1"\t"a[1]}' "${W}/callexpr.tsv"
jq -r '[.. | objects | select(.Type=="CoprocClause")] | "CoprocClause: \(length)"' "${W}/ast.json"
echo "-- fd-0-Lesestellen der Builtins (read/mapfile/readarray, -t 0, /dev/stdin, /dev/fd/0): p1check ueber stdinquelle.sh fd0_stellen; cat ohne Datei-Operand: Z3b"

echo "== Z4 Umgebung ueber Zuweisung (3.7.4): vars_written ∩ (R:env ∪ P:env) inventarweit"
awk -F'\t' 'NR>1{ n=split($14,x,";"); for(j=1;j<=n;j++) if(x[j] ~ /^(R|P):env:/){ k=x[j]; sub(/^(R|P):env:/,"",k); sub(/[^A-Za-z0-9_].*$/,"",k); if(k!="" && k!="unset") print k } }' "${INV}" >"${W}/envkeys0"
awk -F'\t' '{n=split($2,a,"\037"); if(a[1]=="shell_or_env_value" && a[2]!="<dyn>") print a[2]; if(a[1]=="env") for(i=2;i<n;i++) if(a[i]=="-u") print a[i+1]; if(a[1]=="unset") for(i=2;i<=n;i++) print a[i]}' "${W}/callexpr.tsv" >>"${W}/envkeys0"
sort -u "${W}/envkeys0" >"${W}/envkeys"
awk -F'\t' -v K="${W}/envkeys" 'BEGIN{while((getline l < K)>0) EK[l]=1} NR>1{ n=split($12,x,";"); for(j=1;j<=n;j++){ v=x[j]; sub(/[^A-Za-z0-9_].*$/,"",v); if(v in EK){ m=split($14,y,";"); ok=0; for(q=1;q<=m;q++){ if(y[q] ~ ("^P:env:" v "($|[^A-Za-z0-9_])")) ok=1; if(y[q] ~ /^P:env:unset\(/){ u=y[q]; sub(/^P:env:unset\(/,"",u); sub(/\)$/,"",u); nu=split(u,uu,","); for(r=1;r<=nu;r++){ p=uu[r]; if(p ~ /\*$/){ sub(/\*$/,"",p); if(index(v,p)==1) ok=1 } else if(p==v) ok=1 } } } print (ok?"OK":"OFFEN")"\t"$1"\t"$5"\t"v } } }' "${INV}" | sort -k4,4 -k2,2 >"${W}/z4"
n_ek=$(wc -l <"${W}/envkeys")
echo "env-Schluessel aus R:env/P:env: ${n_ek}"
cat "${W}/z4"

echo "== Z3b Externe Befehle, die stdin lesen (A21 erweitert): Quelle ueber Vorfahren; geerbt -> inputs:stdin"
# Leseform je Werkzeug (Hilfe/Handbuch des Werkzeugs): Filter ohne Datei-Operand (Z1 dateioperanden=0 bzw. Operand "-"),
# tr und argon2 immer, gpg ohne Datei-Operand, cmp mit einem Operand oder "-", curl mit @- oder -T -, tar mit -f -,
# docker exec/run mit -i, docker compose exec/run ohne -T (Projektwrapper stack_compose an der Aufrufstelle), docker load ohne -i, login --password-stdin,
# bash/sh ohne Skript-Operand oder mit -s. Kindprozess setup.sh (bash <skript>) erbt stdin -> eigene Klasse KIND.
jq -r "${sq_jq}"'
 [paths(objects and .Type=="CallExpr")] as $ps | . as $root | $ps[] | . as $p | ($root|getpath($p)) as $c | select(($c.Args|length)>0)
 | stdin_quelle($root; $p) as $src
 | [($c.Args[0].Pos.Line|tostring), ($c.Args | map(wort_lit | gsub("[\n\t]"; " ")) | join("\u001f")), $src] | join("\t")' "${W}/ast.json" >"${W}/z3bcalls"
awk -F'\t' -v EL="${W}/elems" -v FD="${W}/fields" -v Z1="${W}/z1" "${elem_awk}"'
 BEGIN{ while((getline l < Z1)>0){ split(l,v,"\t"); nf=v[5]; sub(/^dateioperanden=/,"",nf); Z1N[v[3]"\t"v[4]]=nf }
        split("awk sed grep jq cat sort cut tail head base64 sha256sum gzip",F," "); for(i in F) FILT[F[i]]=1 }
 function inner(a,n,   i,t){ i=1; t=a[1]
   while(t=="env"||t=="timeout"||t=="flock"){ i++
     while(i<=n && (a[i] ~ /^-/ || (t=="env" && a[i] ~ /^[A-Za-z_][A-Za-z0-9_]*=/) || (t=="env" && a[i-1]=="-u") || (t=="timeout" && a[i-1] ~ /^-(k|s)$/) || (t=="flock" && a[i-1] ~ /^-(w|E)$/) || a[i]=="<dyn>")){ if(t=="env" && a[i]=="<dyn>") { i++; continue } ; i++ }
     if(t=="timeout"||t=="flock") i++
     if(i>n) return 0; t=a[i] }
   return i }
 { n=split($2,ar,"\037"); s=inner(ar,n); if(s==0) next; t=ar[s]; ln=$1; src=$3; form=""
   if(t in FILT){ kz=ln"\t"t; if((kz in Z1N) && Z1N[kz]==0) form=t" ohne Datei-Operand"; for(i=s+1;i<=n;i++) if(ar[i]=="-") form=t" mit Operand -"; if(t=="jq") for(i=s+1;i<=n;i++) if(ar[i]=="-n"||ar[i]=="--null-input") form="" }
   else if(t=="tr"||t=="argon2") form=t
   else if(t=="gpg"){ nfo=0; for(i=s+1;i<=n;i++){ if(ar[i]=="-o"||ar[i]=="--output"){i++;continue} if(ar[i] !~ /^-/) nfo++ } if(nfo==0) form="gpg ohne Datei-Operand" }
   else if(t=="cmp"){ nfo=0; dash=0; for(i=s+1;i<=n;i++){ if(ar[i]=="--") continue; if(ar[i]=="-") dash=1; else if(ar[i] !~ /^-/) nfo++ } if(nfo<2||dash) form="cmp mit stdin" }
   else if(t=="curl"){ for(i=s+1;i<=n;i++) if(ar[i] ~ /^@-$/ || (ar[i]=="-T" && ar[i+1]=="-") || ar[i] ~ /=@-$/) form="curl @-" }
   else if(t=="tar"){ for(i=s+1;i<=n;i++) if((ar[i] ~ /^-?[a-zA-Z]*f$/ && ar[i+1]=="-") && ar[i] ~ /x|t/) form="tar -f - lesend" }
   else if(t=="docker"||t=="stack_compose"){ ic=0; ex=0; cmp=0; T=0; ld=0; ii=0; ps=0
     for(i=s+1;i<=n;i++){ if(ar[i]=="compose") cmp=1; if(ar[i]=="exec"||ar[i]=="run") ex=1; if(ar[i]=="-T") T=1; if(ar[i] ~ /^-[a-zA-Z]*i[a-zA-Z]*$/ || ar[i]=="--interactive") ii=1; if(ar[i]=="load") ld=1; if(ar[i]=="--password-stdin") ps=1 }
     if(t=="stack_compose") cmp=1
     if(ex && ((cmp && !T) || (!cmp && ii))) form=t" "(cmp?"compose ":"")"exec/run mit stdin"; if(ld && !ii) form="docker load"; if(ps) form="docker login --password-stdin" }
   else if(t=="bash"||t=="sh"){ sc=0; ss=0; cc=0; for(i=s+1;i<=n;i++){ if(ar[i]=="-s") ss=1; else if(ar[i]=="-c"){cc=1; break} else if(ar[i] !~ /^-/){ sc=1; break } }
     if(ss || (!sc && !cc)) form=t" liest Skript von stdin"; else if(sc) form="KIND:"t" <skript> erbt stdin" }
   if(form=="") next
   e=elem(ln+0); inp=IN[e]
   if(src=="async") st="FEHLT(async: Quelle haengt vom Aufrufer ab, nicht abgebildet)"; else if(src!="GEERBT") st="QUELLE:"src; else if(form ~ /^KIND:/) st=(inp ~ /(^|;)stdin/)?"KIND(inputs:stdin)":"KIND(stdin an Kindprozess, Pass 2)"; else st=(inp ~ /(^|;)stdin/)?"GEERBT(inputs:stdin)":"FEHLT(stdin nicht in inputs)"
   print st"\t"e"\t"ln"\t"form }' "${W}/z3bcalls" | sort -t$'\t' -k3n >"${W}/z3b"
awk -F'\t' '{print $1}' "${W}/z3b" | sort | uniq -c
awk '!/^QUELLE/' "${W}/z3b"

echo "== Z5 Umgebung lesen (3.7.4, 5.1/5.2): Lesung, deren Wert geerbt sein kann -> R:env:<NAME> oder belegte Dominanz"
# Kandidaten je Lesung (ParamExp, Name ist Bezeichner): K1 Guard-Operator (:- - :+ ?), K2 Name in envkeys, K3 Name nirgends geschrieben.
# Ausgenommen: Name ist local im Element; Name ist eine Shell-Variable aus Handbuch 5.1/5.2.
MAN=${D}/evidence/raw/gnu-bash-manual-5.3.txt; DEC=${DEC:-${D}/evidence/raw/a3b-decisions.tsv}
s=$(grep -n '^5\.1 Bourne Shell Variables' "${MAN}" | cut -d: -f1); e=$(grep -n '^6 Bash Features' "${MAN}" | tail -1 | cut -d: -f1)
lq=$'\u2018'; rq=$'\u2019'  # Anfuehrungszeichen des Handbuchs
sed -n "${s},${e}p" "${MAN}" | grep -oP "^${lq}\\K[A-Z_][A-Z0-9_]*(?=${rq}\$)" | sort -u >"${W}/shellvars"
n_sv=$(wc -l <"${W}/shellvars")
echo "Shell-Variablen aus Handbuch 5.1/5.2 (Zeilen ${s}-${e}): ${n_sv}"
jq_pe=$(cat <<'JQ'
.. | objects | select(.Type=="ParamExp") | select(.Param.Value|test("^[A-Za-z_][A-Za-z0-9_]*$")) | [(if $z=="" then (.Pos.Line|tostring) else $z end), .Param.Value, (.Exp.Op // "")] | join("\t")
JQ
)
jq -r --arg z "" "${jq_pe}" "${W}/ast.json" | sort -u >"${W}/z5reads.pe"
# Arithmetische Kontexte (Handbuch 3.5.5, 4.2 let, 6.4 arg1 OP arg2, 6.5, 6.7 Index): ArithmExp, ArithmCmd, CStyleLoop,
# LetClause, Index und Slice von ParamExp, Index einer Zuweisung und eines Elements in a=([i]=v), declare/local -i, Operanden von -eq/-ne/-lt/-le/-gt/-ge in [[ ]].
# z5arith.ctx = Zeile und Art je Kontext (auch fuer e0047-belege B11).
# Namen darin: Bezeichner ohne $ als Word mit Type Word; ein Word ohne Type nur, wenn es selbst Index, Slice oder Operand ist (6.4, 6.7).
jq_arith="${wt_jq}"'def ctx: (.. | objects | select(.Type=="ArithmExp" or .Type=="ArithmCmd" or .Type=="CStyleLoop" or .Type=="LetClause") | {k: .Type, n: .}),
   (.. | objects | select(.Type=="ParamExp") | (.Index | select(. != null) | {k: "ParamExp-Index", n: .}), (.Slice.Offset? | select(. != null) | {k: "ParamExp-Slice", n: .}), (.Slice.Length? | select(. != null) | {k: "ParamExp-Slice", n: .})),
   (.. | objects | select(.Type==null and has("Name") and .Index != null) | {k: "Assign-Index", n: .Index}),
   (.. | objects | select(.Type==null and (has("Name")|not) and has("Value") and .Index != null) | {k: "ArrayElem-Index", n: .Index}),
   (.. | objects | select(.Type=="DeclClause") | select([.Args[]? | select(.Naked==true) | .Value | wort_literal // "" | select(test("^-[A-Za-z]*i"))] | length>0) | {k: "DeclClause-i", n: .}),
   (.. | objects | select(.Type=="BinaryTest" and (.Op|test("^-(eq|ne|lt|le|gt|ge)$"))) | {k: ("BinaryTest" + .Op), n: (.X, .Y)});'
jq -r "${jq_arith}"' ctx | "\(.n.Pos.Line)\t\(.k)"' "${W}/ast.json" | LC_ALL=C sort -u | sort -t$'\t' -k1,1n -s >"${W}/z5arith.ctx"
jq_ar=$(cat <<'JQ'
 ctx | .n | ((select(.Type==null and has("Parts"))), (.. | objects | select(.Type=="Word"))) | (arith_wort // "") as $nm | select($nm|test("^[A-Za-z_][A-Za-z0-9_]*$")) | [(if $z=="" then (.Pos.Line|tostring) else $z end), $nm, ""] | join("\t")
JQ
)
jq -r --arg z "" "${jq_arith}${jq_ar}" "${W}/ast.json" | sort -u >"${W}/z5reads.ar"
ak=""; ak_sep=""
for k in ArithmCmd ArithmExp CStyleLoop LetClause ParamExp-Index ParamExp-Slice Assign-Index ArrayElem-Index DeclClause-i BinaryTest-eq BinaryTest-ne BinaryTest-lt BinaryTest-le BinaryTest-gt BinaryTest-ge; do
  nk=$(awk -F'\t' -v k="${k}" '$2==k{n++} END{print n+0}' "${W}/z5arith.ctx")
  ak+="${ak_sep}${k} ${nk}"; ak_sep=", "
done
echo "Arithmetische Kontexte: ${ak}"
# Lesungen in Code-Texten (trap-Argument, bash/sh -c; codetexte.sh): jeder Text einzeln geparst, dieselbe Extraktion; Zeile = Befehl mit dem Text.
codetexte "${W}/ast.json" >"${W}/codetexte"
: >"${W}/z5reads.ct"; : >"${W}/z7ctdyn"
while IFS=$'\t' read -r ln art h; do
  [[ "${h}" == "<dyn>" ]] && { printf 'DYNAMISCH-FEHLT\t-\t%s\tCode-Text (%s) nicht literal\n' "${ln}" "${art}" >>"${W}/z7ctdyn"; continue; }
  printf '%s\n' "${h}" | shfmt -ln bash --to-json >"${W}/ct.json" || { echo "FEHLER: shfmt Code-Text ${ln}"; exit 2; }
  { jq -r --arg z "${ln}" "${jq_pe}" "${W}/ct.json"; jq -r --arg z "${ln}" "${jq_arith}${jq_ar}" "${W}/ct.json"; } >>"${W}/z5reads.ct"
done <"${W}/codetexte"
n_ct=$(wc -l <"${W}/codetexte"); n_ctr=$(sort -u "${W}/z5reads.ct" | wc -l); n_dyn=$(wc -l <"${W}/z7ctdyn")
echo "Code-Texte: ${n_ct}, Lesungen darin: ${n_ctr}, nicht literal: ${n_dyn}"
sort -u "${W}/z5reads.pe" "${W}/z5reads.ar" "${W}/z5reads.ct" >"${W}/z5reads"
n_pe=$(wc -l <"${W}/z5reads.pe"); n_ar=$(wc -l <"${W}/z5reads.ar")
echo "Lesungen: ParamExp ${n_pe}, Arithmetik ${n_ar}, in Code-Texten ${n_ctr}"
ausg=$(awk -F'\t' 'NR==FNR{SH[$1]=1;next} ($2 in SH){c[$2]++} END{for(n in c) printf "%s%s(%d)", (k++ ? " " : ""), n, c[n]}' "${W}/shellvars" "${W}/z5reads")
echo "Ausgenommene gelesene Shell-Variablen (von bash selbst gesetzt): ${ausg}"
awk -F'\t' 'NR>1{print $1"\t"$12"\t"$13}' "${INV}" >"${W}/z5vw"
awk -F'\t' -v EL="${W}/elems" -v FD="${W}/fields" -v K="${W}/envkeys" -v SV="${W}/shellvars" -v VWF="${W}/z5vw" -v DEC="${DEC}" "${elem_awk}"'
 BEGIN{ while((getline l < K)>0) EK[l]=1; while((getline l < SV)>0) SH[l]=1
   while((getline l < VWF)>0){ split(l,v,"\t"); n=split(v[2],x,";"); for(j=1;j<=n;j++){ w=x[j]; sub(/[^A-Za-z0-9_].*$/,"",w); WR[w]=1 } n=split(v[3],x,";"); for(j=1;j<=n;j++){ w=x[j]; sub(/[^A-Za-z0-9_].*$/,"",w); WR[w]=1; LOC[v[1]";"w]=1 } }
   while((getline l < DEC)>0){ if(l ~ /^#/ || l=="") continue; split(l,v,"\t"); DC[v[1]";"v[2]]=v[3]; DUSED[v[1]";"v[2]]=0; if(v[1]=="*") OWN[v[2]]=v[4] } }
 { e=elem($1+0); nm=$2; op=$3
   if(nm in SH) next; if((e";"nm) in LOC) next
   kk=""; if(op==":-"||op=="-"||op==":+"||op=="?") kk=kk"K1"; if(nm in EK) kk=kk"K2"; if(!(nm in WR)) kk=kk"K3"
   if(kk=="") next
   r=haseff(e,"^R:env:" nm "($|[^A-Za-z0-9_])"); d=((e";"nm) in DC); w=(("*;"nm) in DC)
   if(w && e==OWN[nm]) st=(r ? "R:env" : "FEHLT(festlegendes Element ohne R:env)")
   else if(w && r) st="WIDERSPRUCH(R:env ausserhalb des festlegenden Elements " OWN[nm] ")"
   else if(r && d) st="WIDERSPRUCH"; else if(r) st="R:env"; else if(d){ st="DOMINIERT(" DC[e";"nm] ")"; DUSED[e";"nm]=1 } else if(w){ st="DOMINIERT(* " DC["*;"nm] ")"; DUSED["*;"nm]=1 } else st="FEHLT"
   sx=(op=="")?"":"("op")"; print st"\t"e"\t"$1"\t"nm"\t"kk sx }
 END{ for(dk in DUSED) if(!DUSED[dk]) print "DECISION-UNBENUTZT\t"dk }' "${W}/z5reads" | sort -t$'\t' -k3n >"${W}/z5"
awk -F'\t' '{s=$1; sub(/\(.*/,"",s); print s}' "${W}/z5" | sort | uniq -c
awk '!/^(R:env|DOMINIERT)/' "${W}/z5"
echo "-- je Element und Name (Status, Lesezeilen)"
awk -F'\t' '{k=$2"\t"$4; s=$1; sub(/\(.*/,"",s); S[k]=S[k]=="" ? s : (index(S[k],s)?S[k]:S[k]"/"s); L[k]=L[k]" "$3} END{for(k in S) print S[k]"\t"k"\t"L[k]}' "${W}/z5" | sort -t$'\t' -k2,2 -k3,3

echo "== Z6 Zuweisungsziele (Handbuch 3.4, 3.5.5, 3.6, 4.2 declare/local/read/mapfile/printf -v, 6.5) -> vars_written oder locals des Elements"
# read/mapfile: Optionsgrammatik aus stdinquelle.sh (opt_args/opt_ende, getopt wie bash: -ru3, -a NAME, -- beendet).
jq -r "${sq_jq}"'
 def emit($l; $n; $f): [($l|tostring), $n, $f] | join("\t");
 ( .. | objects | select(.Type=="CallExpr") | . as $c
   | ( if ($c.Args|length)==0 then ($c.Assigns[]? | emit(.Pos.Line; .Name.Value; "zuweisung")) else empty end ),
     ( if ($c.Args|length)>0 then
         ([$c.Args[] | wort_lit]) as $a | ($c.Args[0].Pos.Line) as $l
         | if $a[0]=="read" then
             ([opt_args($a; "read"|lese_mit_arg) | select(.[0]=="a") | .[1]] + $a[opt_ende($a; "read"|lese_mit_arg):])[] | emit($l; .; "read")
           elif ($a[0]=="mapfile" or $a[0]=="readarray") then
             emit($l; ($a[opt_ende($a; "mapfile"|lese_mit_arg):] | last) // "MAPFILE"; "mapfile")
           elif $a[0]=="printf" and ($a|length)>2 and $a[1]=="-v" then emit($l; $a[2]; "printf -v")
           elif $a[0]=="getopts" and ($a|length)>2 then emit($l; $a[2]; "getopts")
           else empty end
       else empty end ) ),
 ( .. | objects | select(.Type=="DeclClause") | .Variant.Value as $v | ([.Args[] | select(.Name==null) | .Value | wort_literal // ""] | join(" ")) as $fl | .Args[] | select(.Name!=null) | emit(.Pos.Line; .Name.Value; $v + (if $fl=="" then "" else " "+$fl end) + (if .Naked then " ohne-wert" else "" end)) ),
 ( .. | objects | select(.Type=="ForClause" and .Loop.Type=="WordIter") | emit(.Loop.Name.Pos.Line; .Loop.Name.Value; "for") ),
 ( .. | objects | select(.Type=="BinaryArithm" and (.Op|test("^([-+*/%&|^]|<<|>>)?=$"))) | select(.X.Type=="Word") | emit(.X.Pos.Line; (.X|arith_wort) // "<dyn>"; "arith "+.Op) ),
 ( .. | objects | select(.Type=="UnaryArithm" and (.Op=="++" or .Op=="--")) | select(.X.Type=="Word") | emit(.X.Pos.Line; (.X|arith_wort) // "<dyn>"; "arith "+.Op) ),
 ( .. | objects | select(.Redirs?) | .Redirs[] | select(.N!=null and (.N.Value|test("^\\{[A-Za-z_][A-Za-z0-9_]*\\}$"))) | emit(.N.Pos.Line; (.N.Value|ltrimstr("{")|rtrimstr("}")); "redir {var}") )
' "${W}/ast.json" | sort -u >"${W}/z6assign"
awk -F'\t' '{print $3}' "${W}/z6assign" | sort | uniq -c
awk -F'\t' -v EL="${W}/elems" -v FD="${W}/fields" -v VWF="${W}/z5vw" -v SV="${W}/shellvars" "${elem_awk}"'
 BEGIN{ while((getline l < SV)>0) SH[l]=1
   while((getline l < VWF)>0){ split(l,v,"\t"); n=split(v[2],x,";"); for(j=1;j<=n;j++){ w=x[j]; if(w ~ /^</) DYN[v[1]]=1; sub(/[^A-Za-z0-9_].*$/,"",w); OK[v[1]";"w]=1 } n=split(v[3],x,";"); for(j=1;j<=n;j++){ w=x[j]; sub(/[^A-Za-z0-9_].*$/,"",w); OK[v[1]";"w]=1 } } }
 { e=elem($1+0); nm=$2
   if(nm=="<dyn>" || nm !~ /^[A-Za-z_][A-Za-z0-9_]*$/){ print (DYN[e] ? "DYNAMISCH-ERFASST" : "DYNAMISCH-FEHLT")"\t"e"\t"$1"\t"nm"\t"$3; next }
   if($3 ~ /^declare .*-[a-zA-Z]*[fF]/){ print "FUNKTIONSNAME\t"e"\t"$1"\t"nm"\t"$3; next }
   if($3 ~ /^(export|readonly).* ohne-wert$/){ print "ATTRIBUT\t"e"\t"$1"\t"nm"\t"$3; next }
   if(nm=="_"){ print "AUSGENOMMEN(_ wird nach jedem Befehl neu gesetzt, Handbuch 5.2)\t"e"\t"$1"\t"nm"\t"$3; next }
   print ((e";"nm) in OK ? "OK" : "FEHLT")"\t"e"\t"$1"\t"nm"\t"$3 }' "${W}/z6assign" | sort -t$'\t' -k3n >"${W}/z6"
awk -F'\t' '{print $1}' "${W}/z6" | sort | uniq -c
awk '!/^OK/' "${W}/z6"

echo "== Z7 Lesungen (ParamExp, Handbuch 3.5.3) nicht-lokaler Namen, die das Element nicht selbst schreibt -> vars_read"
awk -F'\t' 'NR>1{print $1"\t"$11}' "${INV}" >"${W}/z7vr"
awk -F'\t' -v EL="${W}/elems" -v FD="${W}/fields" -v VWF="${W}/z5vw" -v VRF="${W}/z7vr" -v SV="${W}/shellvars" "${elem_awk}"'
 BEGIN{ while((getline l < SV)>0) SH[l]=1
   while((getline l < VWF)>0){ split(l,v,"\t"); n=split(v[2],x,";"); for(j=1;j<=n;j++){ w=x[j]; sub(/[^A-Za-z0-9_].*$/,"",w); WR[v[1]";"w]=1 } n=split(v[3],x,";"); for(j=1;j<=n;j++){ w=x[j]; sub(/[^A-Za-z0-9_].*$/,"",w); LO[v[1]";"w]=1 } }
   while((getline l < VRF)>0){ split(l,v,"\t"); n=split(v[2],x,";"); for(j=1;j<=n;j++){ w=x[j]; sub(/[^A-Za-z0-9_].*$/,"",w); RD[v[1]";"w]=1 } } }
 { e=elem($1+0); nm=$2
   if(nm in SH) next; if((e";"nm) in LO) next
   if((e";"nm) in RD) st="OK"; else if((e";"nm) in WR) st="SELBST-GESCHRIEBEN"; else st="FEHLT"
   print st"\t"e"\t"$1"\t"nm }' "${W}/z5reads" | sort -t$'\t' -k3n >"${W}/z7"
cat "${W}/z7ctdyn" >>"${W}/z7"
awk -F'\t' '{print $1}' "${W}/z7" | sort | uniq -c
awk '/^FEHLT/' "${W}/z7"

echo "== Z6b Schreiben ueber Namerefs (local -n ref=\"\$k\", Handbuch 3.4): Literal-Argument k der Aufrufstelle -> vars_written/locals des Aufrufers"
jq -r "${wt_jq}"'.. | objects | select(.Type=="DeclClause" and .Variant.Value=="local" and any(.Args[]; (.Value|wort_literal)=="-n")) | .Args[] | select(.Name) | "\(.Pos.Line)\t\(.Name.Value)\t\(.Value | wort_form | if test("^\\$[A-Za-z0-9_]+$") then .[1:] else "?" end)"' "${W}/ast.json" >"${W}/nrefs"
awk -F'\t' -v EL="${W}/elems" -v INV="${INV}" -v Z6="${W}/z6assign" 'BEGIN{while((getline l<EL)>0){split(l,v,"\t");m++;id[m]=v[1];k[m]=v[2];fa[m]=v[3];fz[m]=v[4]} while((getline l<INV)>0){split(l,v,"\t"); NM[v[1]]=v[5]; VW[v[1]]=";"v[12]";"v[13]";"} while((getline l<Z6)>0){split(l,v,"\t"); ZL[++zn]=v[1]; ZN[zn]=v[2]; ZF[zn]=v[3]}}
 function elem(ln, i,e){e="";for(i=1;i<=m;i++) if(ln>=fa[i]&&ln<=fz[i]){if(k[i]=="NFUNC")return id[i]; if(e=="")e=id[i]} return e}
 FILENAME==ARGV[1]{ e=elem($1+0); w=0; for(j=1;j<=zn;j++) if(ZN[j]==$2 && ZF[j] !~ /^local -n/ && elem(ZL[j]+0)==e) w++; F[NM[e]]=F[NM[e]]" "$3":"$2":"w; next }
 { n=split($2,ar,"\037"); f=ar[1]; if(!(f in F)) next; c=split(F[f],P," "); for(i=1;i<=c;i++){ split(P[i],q,":"); if(q[3]==0) continue; pos=q[1]+1; if(pos>n) continue; nm=ar[pos]; ce=elem($1+0)
   if(nm=="<dyn>"){ print "DYN\t"ce"\t"$1"\t"f"\t$"q[1]; continue } if(nm ~ /^-/){ print "OPTION-VOR-REF\t"ce"\t"$1"\t"f"\t"nm; continue } st=(index(VW[ce],";"nm";")?"OK":"FEHLT"); print st"\t"ce"\t"$1"\t"f"\t"nm } }' "${W}/nrefs" "${W}/callexpr.tsv" | sort -t$'\t' -k3n >"${W}/z6n"
n_nr=$(wc -l <"${W}/nrefs")
echo "Namerefs: ${n_nr}"
awk -F'\t' '{print $1}' "${W}/z6n" | sort | uniq -c
awk '!/^OK/' "${W}/z6n"

echo "== Summe (Exitcode 1 bei offenen Funden, fehlender Ausgabe oder abweichenden Handfaellen)"
zs=(z1 z2 z2b z3b z4 z5 z6 z6n z7)
for f in "${zs[@]}"; do [[ -s "${W}/${f}" ]] || { echo "FEHLT Ausgabedatei ${W}/${f}"; exit 1; }; done
alle=$(for f in "${zs[@]}"; do cat "${W}/${f}"; done)
offen=$(awk '/^(FEHLT|WIDERSPRUCH|DECISION-UNBENUTZT|DYNAMISCH-FEHLT|OFFEN|PRUEFEN)/{n++} END{print n+0}' <<<"${alle}")
# Handfaelle: jeder Status ausser den mechanischen Klassen (OK, R:env, DOMINIERT, SELBST-GESCHRIEBEN,
# QUELLE*) und den offenen Funden; von Hand geloest und in E-0047 belegt
# (Z1, A21b, A26, A27). Jede Abweichung ist offen.
hand_soll=$(LC_ALL=C sort <<'SOLL'
z1	UNBESTIMMT	I-0399	8874	jq
z3b	GEERBT	I-0207	3828	awk
z3b	GEERBT	I-0214	4050	cat
z3b	GEERBT	I-0388	8503	cat
z3b	KIND	I-0159	2605	KIND:bash
z3b	KIND	I-0340	7287	KIND:bash
z3b	KIND	I-0439	10279	KIND:bash
z6	ATTRIBUT	I-0361	7727	CONVERGENCE_SERVICE_WAS_ACTIVE
z6	ATTRIBUT	I-0361	7727	CONVERGENCE_TIMER_WAS_ACTIVE
z6	ATTRIBUT	I-0361	7727	CONVERGENCE_TIMER_WAS_ENABLED
z6	AUSGENOMMEN	I-0066	945	_
z6	AUSGENOMMEN	I-0286	5252	_
z6	AUSGENOMMEN	I-0291	5696	_
z6	AUSGENOMMEN	I-0438	10101	_
z6	AUSGENOMMEN	I-0439	10288	_
z6	AUSGENOMMEN	I-0453	11015	_
z6	DYNAMISCH-ERFASST	I-0453	11017	<dyn>
z6	FUNKTIONSNAME	I-0455	11165	render_initial_env
z6n	DYN	I-0067	1010	ask_checked
z6n	OPTION-VOR-REF	I-0056	754	ask_list
z6n	OPTION-VOR-REF	I-0449	10687	ask_list
SOLL
)
hand_ist=$(for f in "${zs[@]}"; do awk -F'\t' -v F="${f}" '{s=$1; sub(/\(.*/,"",s); sub(/ .*/,"",s)
  if(s ~ /^(OK|R:env|DOMINIERT|SELBST-GESCHRIEBEN|FEHLT|WIDERSPRUCH|DECISION-UNBENUTZT|DYNAMISCH-FEHLT|OFFEN|PRUEFEN)$/ || s ~ /^QUELLE/) next
  w=$4; sub(/ .*/,"",w); print F"\t"s"\t"$2"\t"$3"\t"w }' "${W}/${f}"; done | LC_ALL=C sort)
echo "offen: ${offen} (${zs[*]})"
echo "Handfaelle ist:"; printf '%s\n' "${hand_ist}"
hand_ok=1; [[ "${hand_ist}" == "${hand_soll}" ]] || { hand_ok=0; echo "ABWEICHUNG Handfaelle, soll:"; printf '%s\n' "${hand_soll}"; }
[[ "${offen}" -eq 0 && "${hand_ok}" -eq 1 ]] || exit 1
