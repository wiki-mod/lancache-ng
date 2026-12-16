#!/usr/bin/env bash
# Negativkontrolle zu cmpclosure/cmpcalls/cmpstate/cmpeffects (E-0047): je Fall eine Kopie mit genau einem Fehler.
# Erwartet je Fall rc und Meldung; die unveraenderte Kopie muss in jedem Skript rc 0 liefern.
# Aufruf: bash e0047-negcontrol.sh <scratch-dir> <arbeitsdir> <hauptcheckout> [fallfilter-regex]
# Mit Fallfilter (Vorabtest neuer Faelle, 01-work-status Schritt 5) laufen nur passende Faelle; die Summe nennt den Filter,
# ein gefilterter Lauf ist nie der Volllauf.
set -u
D=$1; W=$2; M=$3; F=${4:-}
rm -rf "${W}"; mkdir -p "${W}"
# shellcheck source=SCRIPTDIR/pruef-stderr.sh
source "$(dirname "${BASH_SOURCE[0]}")/pruef-stderr.sh" "${W}/stderr.log"
fail=0
# Parallel: run startet den Pruefskript-Lauf als Hintergrundjob (hoechstens JOBS gleichzeitig). Jede Ausgabe landet in einem
# nummerierten Slot ($W/.slot): mk oeffnet einen Slot je Fall, run belegt einen eigenen Slot fuer seine Ergebniszeile und oeffnet
# danach einen neuen. Am Ende werden die Slots in Reihenfolge ausgegeben; die Ausgabe ist damit unabhaengig von JOBS.
# Was die Ausgabe eines Laufs liest (nur_blob, n12b), laeuft ueber danach ebenfalls im Hintergrund in eigenem Slot und
# wartet dort mit warte auf die Fertig-Marken ($W/.fertig/<pid>) der Laeufe dieses Falls; die Hauptschleife wartet nie.
JOBS=10
exec {AUS}>&1
mkdir -p "${W}/.slot" "${W}/.fertig"; slot=0
declare -A jobs_von=()
neuer_slot(){ slot=$((slot+1)); exec >"${W}/.slot/$(printf '%05d' "${slot}")"; }
platz(){ local n; while n=$(jobs -rp | wc -l); [[ ${n} -ge ${JOBS} ]]; do wait -n; done; }
warte(){ local p; for p in ${jobs_von[$1]:-}; do until [[ -e "${W}/.fertig/${p}" ]]; do sleep 0.2; done; done; }
pruefung(){ # Name [Argumente]: die Pruefungen, die danach im Hintergrund startet
  case $1 in
    n12b_grenze) shift; n12b_grenze "$@" ;;
    nur_blob_pruefen) shift; nur_blob_pruefen "$@" ;;
    zweites_muster_pruefen) shift; zweites_muster_pruefen "$@" ;;
    *) echo "ABWEICHUNG	-	unbekannte Pruefung $1"; : >"${W}/.fail" ;;
  esac
}
danach(){ # Fall Funktion [Argumente]: Funktion im Hintergrund, sobald die Laeufe des Falls fertig sind; eigener Slot
  sel "$1" || return 0
  platz
  neuer_slot
  { exec {AUS}>&-; warte "$1"; pruefung "${@:2}"; } &
  neuer_slot
}

mk(){ # Fall anlegen: Kopie der Eingaben von cmpclosure.sh und cmpcalls.sh (callers-Tabellen, E-0050)
  local t=${W}/$1
  neuer_slot
  { mkdir -p "${t}/baseline" "${t}/evidence/raw" \
    && cp "${D}/inventory.tsv" "${t}/inventory.tsv" \
    && cp "${D}/baseline/setup.sh" "${t}/baseline/setup.sh" \
    && cp "${D}/evidence/raw/a3b-decisions.tsv" "${D}/evidence/raw/gnu-bash-manual-5.3.txt" \
          "${D}/evidence/raw/p2-dyn-kandidaten.tsv" "${D}/evidence/raw/p2-einstiege.tsv" "${D}/evidence/raw/p2-extern-stellen.txt" \
          "${t}/evidence/raw/"; } \
    || { echo "ABWEICHUNG	$1	Kopie der Eingaben fehlgeschlagen"; fail=1; }
}
del(){ # Fall Element Spalte Eintrag: einen ;-Eintrag exakt entfernen; leer wird "-" nur in inputs, outputs, effects_direct (Konvention)
  local f=${W}/$1/inventory.tsv
  awk -F'\t' -v OFS='\t' -v I="$2" -v C="$3" -v X="$4" 'NR>1 && $1==I{ n=split($C,a,";"); s=""; for(i=1;i<=n;i++){ if(a[i]==X && !hit){ hit=1; continue } s=(s==""?a[i]:s";"a[i]) } if(hit) $C=(s==""?((C==8||C==9||C==14)?"-":""):s) } {print} END{ exit (hit?0:3) }' "${f}" >"${f}.neu" \
    || { echo "ABWEICHUNG	$1	MUTATION-NICHT-ANGEWENDET ($2 Spalte $3: $4)"; fail=1; return 1; }
  mv "${f}.neu" "${f}"
}
add(){ # Fall Element Spalte Eintrag: einen ;-Eintrag anhaengen
  local f=${W}/$1/inventory.tsv
  awk -F'\t' -v OFS='\t' -v I="$2" -v C="$3" -v X="$4" 'NR>1 && $1==I{ $C=($C=="-"||$C==""?X:$C";"X); hit=1 } {print} END{ exit (hit?0:3) }' "${f}" >"${f}.neu" \
    || { echo "ABWEICHUNG	$1	MUTATION-NICHT-ANGEWENDET ($2 fehlt)"; fail=1; return 1; }
  mv "${f}.neu" "${f}"
}
dec_del(){ # Fall Muster: Entscheidungszeile(n) entfernen, mindestens eine
  local f=${W}/$1/evidence/raw/a3b-decisions.tsv
  grep -q -P "$2" "${f}" || { echo "ABWEICHUNG	$1	MUTATION-NICHT-ANGEWENDET ($2)"; fail=1; return 1; }
  grep -v -P "$2" "${f}" >"${f}.neu"; mv "${f}.neu" "${f}"
}
mutz(){ # Fall Zeile, neuer Inhalt als eine Zeile auf stdin (Heredoc <<'Z'): eine ganze Zeile der Baseline-Kopie ersetzen
  # (ENVIRON, keine sed-Sonderzeichen), exakt pruefen; einziger Weg fuer Mutationen der Baseline-Kopie
  local f=${W}/$1/baseline/setup.sh neu zeile n
  IFS= read -r neu || { printf 'ABWEICHUNG\t%s\tMUTATION-NICHT-ANGEWENDET (%s, keine Zeile auf stdin)\n' "$1" "$2"; fail=1; return 1; }
  T="${neu}" awk -v L="$2" 'NR==L{$0=ENVIRON["T"]} {print}' "${f}" >"${f}.neu" && mv "${f}.neu" "${f}"
  zeile=$(sed -n "$2p" "${f}"); n=$(wc -l <"${f}")
  [[ "${zeile}" == "${neu}" && ${n} -eq 11438 ]] || { printf 'ABWEICHUNG\t%s\tMUTATION-NICHT-ANGEWENDET (%s)\n' "$1" "$2"; fail=1; return 1; }
}
sel(){ [[ -z "${F}" || "$1" =~ ${F} ]]; } # Fall: gehoert zum Fallfilter (ohne Filter jeder Fall)
run(){ # Fall erwartetes-rc Muster [Skript, Vorgabe cmpclosure]: startet run_job im Hintergrund, Ergebnis in eigenem Slot
  sel "$1" || return 0
  platz
  neuer_slot
  run_job "$@" &
  jobs_von[$1]+=" $!"
  neuer_slot
}
run_job(){ # wie run, im Hintergrund; ABWEICHUNG markiert $W/.fail (fail ist hier eine Kopie)
  local sk=${4:-cmpclosure} rc treffer
  exec {AUS}>&-
  # rc ungleich 0 ist hier das erwartete Ergebnis eines Falls und wird ausgewertet (pruef-stderr.sh: rc=0; befehl || rc=$?)
  rc=0
  if [[ "${sk}" == cmpeffects ]]; then bash "${D}/evidence/raw/${sk}.sh" "${W}/$1" >"${W}/$1.${sk}.out" 2>&1 || rc=$?
  elif [[ "${sk}" == e0047-belege ]]; then bash "${D}/evidence/raw/${sk}.sh" "${W}/$1" "${W}/$1.${sk}.w" "${M}" >"${W}/$1.${sk}.out" 2>&1 || rc=$?
  elif [[ "${sk}" == p1check ]]; then bash "${D}/evidence/raw/${sk}.sh" "${W}/$1" "${M}" >"${W}/$1.${sk}.out" 2>&1 || rc=$?
  else bash "${D}/evidence/raw/${sk}.sh" "${W}/$1" "${W}/$1.${sk}.w" >"${W}/$1.${sk}.out" 2>&1 || rc=$?; fi
  if [[ ${rc} -eq $2 ]] && grep -q -P "$3" "${W}/$1.${sk}.out"; then
    treffer=$(grep -m1 -P "$3" "${W}/$1.${sk}.out" | cut -c1-160 | sed 's/[[:space:]]*$//')
    echo "WIE-ERWARTET	$1	${sk}	rc=${rc}	${treffer}"
  else
    echo "ABWEICHUNG	$1	${sk}	rc=${rc} (erwartet $2, Muster $3)"; : >"${W}/.fail"
  fi
  : >"${W}/.fertig/${BASHPID}"
}

mk n00; run n00 0 '^offen: 0 '
mk n01; del n01 I-0190 14 "R:fs:\$install_dir/../..(realpath)" && run n01 1 '^FEHLT lesen\tI-0190\t3554\t'
mk n02; del n02 I-0214 8 'stdin' && run n02 1 '^FEHLT\S*[^\t]*\tI-0214\t4050'
mk n03; del n03 I-0456 14 'R:env:SYSLOG_NG_LOG_DIR' && run n03 1 '^FEHLT\tI-0456\t'
mk n04; del n04 I-0291 12 'pdns_default' && run n04 1 '^FEHLT\S*[^\t]*\tI-0291\t'
mk n05; del n05 I-0438 13 'listen_ip_https' && run n05 1 '^FEHLT\S*[^\t]*\tI-0438\t'
mk n06; del n06 I-0340 11 'LANCACHE_UPDATE_REPO' && run n06 1 '^FEHLT\S*[^\t]*\tI-0340\t'
mk n07; dec_del n07 '^I-0454\tKEA_CTRL_TOKEN\t' && run n07 1 '^FEHLT\tI-0454\t\d+\tKEA_CTRL_TOKEN'
mk n08; printf 'I-0005\tLANCACHE_BACKUP_ROOT\tNegativkontrolle\n' >>"${W}/n08/evidence/raw/a3b-decisions.tsv"; run n08 1 '^WIDERSPRUCH\tI-0005\t'
mk n09; dec_del n09 '^\*\tDEFAULT_INSTALL_DIR\t' && run n09 1 '^FEHLT\tI-\d+\t\d+\tDEFAULT_INSTALL_DIR'
mk n10; add n10 I-0244 14 'R:env:DEFAULT_INSTALL_DIR' && run n10 1 '^WIDERSPRUCH\(R:env ausserhalb des festlegenden Elements I-0205\)\tI-0244\t'
mk n11; del n11 I-0205 14 'R:env:DEFAULT_INSTALL_DIR' && run n11 1 '^FEHLT\(festlegendes Element ohne R:env\)\tI-0205\t'
# n12: alle eigenen Schreibwirkungen weg; via:compose_config_value:R:docker darf nicht decken.
mk n12; del n12 I-0306 14 "P:file:\$2/<Volume>.tar" && del n12 I-0306 14 "P:fs:\$2" && run n12 1 '^FEHLT schreiben\( tar-c\)\tI-0306\t5994\t'
# n12b GRENZE: Z1 prueft die Klasse je Element; P:fs:$2 deckt das fehlende P:file. Erwartet NICHT erkannt (rc 0).
n12b_grenze(){ # laeuft ueber danach im Hintergrund: ABWEICHUNG markiert $W/.fail
  if grep -q -P '^OK\tI-0306\t5994\ttar\t' "${W}/n12b.cmpclosure.w/z1"; then echo "GRENZE-BELEGT	n12b	Z1 meldet OK fuer I-0306 5994 trotz fehlendem P:file"; else echo "ABWEICHUNG	n12b	Z1-Zeile I-0306 5994 nicht OK"; : >"${W}/.fail"; fi
}
mk n12b; del n12b I-0306 14 "P:file:\$2/<Volume>.tar" && run n12b 0 '^offen: 0 ' && danach n12b n12b_grenze
mk n13; mutz n13 1824 <<'Z' && run n13 1 '^FEHLT\S*[^\t]*\tI-\d+\t1824\t'
        new=$(jq --argjson v "$want" '{"userland-proxy": $v}') \
Z
mk n14; del n14 I-0132 14 'P:env:_ENV_LOCK_HELD(Zuweisung, wirksam wenn geerbt/exportiert)' && run n14 1 '^OFFEN\tI-0132\twith_env_lock\t_ENV_LOCK_HELD'

# Weitere Pruefskripte: gueltiger Fall und je ein eingebauter Fehler
run n00 0 '^offen: 0$' cmpcalls
run n00 0 '^offen: 0$' cmpstate
run n00 0 '^Treffer: 16$' cmpeffects
mk n15; del n15 I-0320 14 'T:tmp:mktemp -d' && run n15 1 '^ABWEICHUNG Treffer' cmpeffects
mk n16; del n16 I-0361 14 'P:env:LANCACHE_UPDATE_REPO' && run n16 1 '^FEHLT\tI-0361\t\d+\texport LANCACHE_UPDATE_REPO' cmpstate
mk n17; del n17 I-0426 10 'curl@9623' && run n17 1 '^FEHLT\t[^\t]*\tcurl@9623\t' cmpcalls
mk n18; add n18 I-0426 10 'curl@9999' && run n18 1 '^ABWEICHUNG Handfaelle' cmpcalls
mk n19; mutz n19 754 <<'Z' && run n19 1 '^ABWEICHUNG Handfaelle'
    ask_list entries "Private domains without DNSSEC (space or comma, 'none')" "${unsigned:-none}" "private domain" \
Z
# Werkzeugfehler: stderr-Meldungen muessen rc ungleich 0 und eine FEHLER-Zeile ergeben (pruef-stderr.sh)
mk n20; rm -- "${W}/n20/evidence/raw/gnu-bash-manual-5.3.txt"; run n20 1 '^FEHLER Werkzeugmeldungen auf stderr:'
mk n21; rm -- "${W}/n21/inventory.tsv"; run n21 2 '^FEHLER Werkzeugmeldungen auf stderr:' cmpeffects
# Dynamische Befehlspositionen und Builtin-Bedingung in cmpcalls
mk n22; del n22 I-0027 10 '?check@283' && run n22 1 '^ABWEICHUNG Handfaelle' cmpcalls
mk n23; add n23 I-0003 10 'echo@11' && run n23 1 '^FEHLT-Bedingung Builtin mit calls-Eintrag' cmpcalls
# Belegskript: gueltiger Fall und je ein eingebauter Fehler in B1, B2, B9, B11 und im Index-Kontext von cmpclosure (Zeilenzahl der Baseline bleibt gleich)
run n00 0 '^Soll erfuellt$' e0047-belege
mk n24; printf 'I-0005\tNEGKONTROLLE\tD2: 10342 Negativkontrolle\n' >>"${W}/n24/evidence/raw/a3b-decisions.tsv"; run n24 1 '^10342\tFEHLT$' e0047-belege
mk n25; add n25 I-0206 11 'DEFAULT_INSTALL_DIR' && run n25 1 '^ABWEICHUNG: I-0206 runtime_defaults_list liest DEFAULT_INSTALL_DIR' e0047-belege
mk n26; mutz n26 10328 <<'Z' && run n26 1 '^ABWEICHUNG: Funktionsnamen vor 10346' e0047-belege
LANCACHE_SOT=.github/yaml/build-manifest.yml; die negkontrolle
Z
mk n27; mutz n27 103 <<'Z' && run n27 1 '^I-0013\tprint_error\t103\tParamExp-Excl$' e0047-belege
print_error(){ printf "  ${RED}✗${RESET} %s\n" "${!1}" >&2; }
Z
mk n28; mutz n28 103 <<'Z' && run n28 1 '^I-0013\tprint_error\t103\tArithmetik-ArithmExp$' e0047-belege
print_error(){ printf "  ${RED}✗${RESET} %s\n" "$(( $1 ))" >&2; }
Z
mk n29; sed -i 's/I-0268 I-0013; e0047-belege B2/I-0268; e0047-belege B2/' "${W}/n29/evidence/raw/a3b-decisions.tsv"; grep -q -F 'I-0268; e0047-belege B2' "${W}/n29/evidence/raw/a3b-decisions.tsv" || { printf 'ABWEICHUNG\tn29\tMUTATION-NICHT-ANGEWENDET (a3b-decisions)\n'; fail=1; }; run n29 1 '^ABWEICHUNG Zeile \* DEFAULT_INSTALL_DIR' e0047-belege
# Arithmetischer Kontext Index (6.7): ein nicht-lokaler Name im Index muss in Z7 als FEHLT erscheinen
mk n30; mutz n30 2710 <<'Z' && run n30 1 '^FEHLT\tI-0163\t2710\tgx$'
        if [[ "${w[gx]-}" != "${h[i]-}" ]]; then
Z
# Index eines Elements in a=([i]=v) (6.7) als Lesung in Z7
mk n31; mutz n31 103 <<'Z' && run n31 1 '^FEHLT\tI-0013\t103\tgy$'
print_error(){ local -a q=([gy]=1); printf "  ${RED}✗${RESET} %s\n" "$*" >&2; }
Z
# Code-Texte (codetexte.sh): Lesung im trap-Text in Z7, Befehl im -c-Text in cmpstate Z4
mk n32; mutz n32 4029 <<'Z' && run n32 1 '^FEHLT\tI-0214\t4029\tgz$'
    trap 'rm -f -- "$gz"' EXIT
Z
mk n33; mutz n33 6914 <<'Z' && run n33 1 '^FEHLT\tI-0329\t6914\t&cat@6914$' cmpstate
    err=$(timeout 5 bash -c "cat 3<>\"/dev/tcp/\$1/\$2\"" _ "$ip" "$port" 2>&1) || rc=$?
Z
# flock als Wrapper (flock --help: <file> <command>)
mk n34; mutz n34 2164 <<'Z' && run n34 1 '^FEHLT\text\trm@2164\t' cmpcalls
    if ! flock -w "$_ENV_LOCK_WAIT" "$fd" rm; then
Z
# Code-Text nach flock <file> -c (flock --help) und bash mit Optionen vor -c (Handbuch 6.1)
mk n35; mutz n35 2164 <<'Z' && run n35 1 '^FEHLT\tI-0132\t2164\t&cat@2164$' cmpstate
    if ! flock -w "$_ENV_LOCK_WAIT" "$fd" -c 'cat /dev/null'; then
Z
mk n36; mutz n36 6914 <<'Z' && run n36 1 '^FEHLT\tI-0329\t6914\t&cat@6914$' cmpstate
    err=$(timeout 5 bash -o pipefail -c "cat 3<>\"/dev/tcp/\$1/\$2\"" _ "$ip" "$port" 2>&1) || rc=$?
Z
# p1check: Kopie braucht zusaetzlich die referenzierten Evidenzen; gueltiger Fall, fehlender &-Eintrag, ungepruefter Wrapper
mkp(){ if ! { mk "$1" && cp "${D}"/evidence/E-*.md "${W}/$1/evidence/" \
  && awk -F'\t' 'NR>1{n=split($15,a,";"); for(i=1;i<=n;i++) if(a[i] ~ /^raw\//) print a[i]}' "${D}/inventory.tsv" | sort -u \
     | while read -r r; do cp "${D}/evidence/${r}" "${W}/$1/evidence/${r}" || exit 1; done; }
  then echo "ABWEICHUNG	$1	Kopie der Evidenzen fehlgeschlagen"; fail=1; fi; }
mkp n37; run n37 0 '^== Ergebnis: fail=0$' p1check
mkp n38; del n38 I-0341 10 '&stack_up@7347' && run n38 1 '^FEHLER: Wort ohne &-Eintrag: stack_up@7347$' p1check
mkp n39; mutz n39 2682 <<'Z' && run n39 1 '^  find rm -> UNGEPRUEFT$' p1check
    entries=$(find . -exec rm {} + | sort) || die "Cannot list $dir (exit $?)."
Z
# cmpcalls: Builtin-Aufrufstellen (Auftrag 5.3) brauchen ein Element; I-0001 beginnt hier erst bei 12, Zeile 11 ([) ist ohne Element
mk n40; awk -F'\t' -v OFS='\t' '$1=="I-0001"{$3=12} {print}' "${W}/n40/inventory.tsv" >"${W}/n40/inv.neu" && mv "${W}/n40/inv.neu" "${W}/n40/inventory.tsv"; awk -F'\t' '$1=="I-0001" && $3==12{h=1} END{exit !h}' "${W}/n40/inventory.tsv" || { printf 'ABWEICHUNG\tn40\tMUTATION-NICHT-ANGEWENDET (I-0001)\n'; fail=1; }; run n40 1 '^FEHLER: Builtin-Aufrufstelle ohne Element$' cmpcalls
# p1check E-0048: Pflichtfelder, Leerwerte, Positionsparameter, read ohne Quelle, Terminal, indirekte Lesung
setf(){ # Fall Element Spalte Wert: ein Feld ersetzen
  local f=${W}/$1/inventory.tsv
  awk -F'\t' -v OFS='\t' -v I="$2" -v C="$3" -v X="$4" 'NR>1 && $1==I{ $C=X; hit=1 } {print} END{ exit (hit?0:3) }' "${f}" >"${f}.neu" \
    || { echo "ABWEICHUNG	$1	MUTATION-NICHT-ANGEWENDET ($2 Spalte $3)"; fail=1; return 1; }
  mv "${f}.neu" "${f}"
}
mkp n41; setf n41 I-0002 8 '' && run n41 1 '^FEHLER: Pflichtfeld leer: I-0002 Spalte 8$' p1check
mkp n42; setf n42 I-0199 8 '-' && run n42 1 '^FEHLER: Positionsparameter, aber keiner in inputs: I-0199 ' p1check
mkp n43; mutz n43 11018 <<'Z' && run n43 1 '^FEHLER: read@11015 liest geerbtes stdin, inputs ohne stdin: I-0453$' p1check
done
Z
mkp n44; setf n44 I-0447 8 'Terminal' && run n44 1 '^FEHLER: I-0447 inputs=Terminal effects_direct R:tty=nein$' p1check
mkp n45; setf n45 I-0204 8 "\$1 Schlüssel;\$2 .env (optional)" && run n45 1 '^FEHLER: \$\{!1\}@3793 in I-0204, inputs ohne indirekt' p1check
mkp n46; setf n46 I-0430 13 '-' && run n46 1 '^FEHLER: Strich statt leer: I-0430 Spalte 13$' p1check
mkp n47; setf n47 I-0002 6 'I-0001' && run n47 1 '^FEHLER: parent nicht - bei TOP: I-0002$' p1check
# p1check E-0049: inputs geschlossen (Grammatik, $? beim Eintritt, fd, stdin)
mkp n48; setf n48 I-0083 8 "\$1 .env;Global DHCP_MODE" && run n48 1 '^FEHLER: inputs-Eintrag ausserhalb der Grammatik: I-0083: Global DHCP_MODE$' p1check
mkp n49; setf n49 I-0009 8 'fd 2' && run n49 1 '^FEHLER: I-0009 inputs nennt fd 2 ohne R:fd:2$' p1check
mkp n50; setf n50 I-0238 8 '-' && run n50 1 '^FEHLER: I-0238 \(resume_lancache_convergence_after_failed_update@4434\) liest \$\? beim Eintritt' p1check
mkp n51; setf n51 I-0001 8 'stdin' && run n51 1 '^FEHLER: I-0001 inputs nennt stdin ohne Lesung$' p1check
mkp n52; mutz n52 10396 <<'Z' && run n52 1 '^FEHLER: I-0444 effects_direct R:fd:9 ohne fd-Eintrag in inputs$' p1check
            : 9<"$2"
Z
mkp n53; setf n53 I-0001 8 '$? beim Eintritt' && run n53 1 '^FEHLER: I-0001 inputs nennt \$\? beim Eintritt ohne Lesung$' p1check
mkp n54; setf n54 I-0024 8 "\$1 Prompt;\$2 Default" && run n54 1 '^FEHLER: fd-Lesestelle [$]WIZARD_INTROSPECT_ANSWERS_FD@\d+ in I-0024 ohne fd-Eintrag in inputs$' p1check
mkp n55; setf n55 I-0009 8 '-' && setf n55 I-0009 14 '-' && run n55 1 '^FEHLER: fd-Lesestelle 1@90 in I-0009 ohne fd-Eintrag in inputs$' p1check
# E-0049 Runde 12: $? beim Eintritt fuer jede Anweisungsform, fd/stdin-Lesestellen aus [ -t ], /dev/stdin, /dev/fd
nur_blob(){ # Fall [erlaubte FEHLER-Zeile ...]: nach mutz meldet p1check nur die zwei Blob-FEHLER und genau die erlaubten Zeilen
  danach "$1" nur_blob_pruefen "$@"
}
nur_blob_pruefen(){ # laeuft ueber danach im Hintergrund: ABWEICHUNG markiert $W/.fail
  local f=$1 x n_f; shift
  # erlaubt: die zwei Blob-FEHLER und die uebergebenen Zeilen, je als ganze Zeile
  printf '%s\n' 'FEHLER: baseline-Blob abweichend' 'FEHLER: origin/current_dev:setup.sh weicht von baseline ab' "$@" >"${W}/${f}.erlaubt"
  x=$(awk 'NR==FNR{e[$0]=1; next} /^FEHLER/ && !($0 in e)' "${W}/${f}.erlaubt" "${W}/${f}.p1check.out")
  n_f=$(awk '/^FEHLER/{n++} END{print n+0}' "${W}/${f}.p1check.out")
  if [[ -z "${x}" && ${n_f} -eq $((2 + $#)) ]]; then printf 'WIE-ERWARTET\t%s\tp1check\tnur die zwei Blob-FEHLER%s\n' "${f}" "${1:+ und: $*}"
  else x=$(tr '\n' '|' <<<"${x}"); printf 'ABWEICHUNG\t%s\tp1check\tweitere FEHLER: %s\n' "${f}" "${x}"; : >"${W}/.fail"; fi
}
# n56 (E-0049 R13): Oeffnung 249 entfernt; ': {tty_fd}<' wuerde nach Handbuch 3.6 weiterhin oeffnen (n67)
mkp n56; mutz n56 249 <<'Z' && run n56 1 '^FEHLER: fd-Lesestelle [$]tty_fd@\d+ in I-0026 ohne fd-Eintrag in inputs$' p1check
    true
Z
mkp n57; mutz n57 7410 <<'Z' && run n57 1 '^FEHLER: I-\d+ \(checkout_head@7409\) liest \$\? beim Eintritt, inputs ohne' p1check
    [[ $? -eq 0 ]] || :
Z
mkp n58; mutz n58 8209 <<'Z' && run n58 1 '^FEHLER: I-\d+ \(lancache_selectable_channels@8208\) liest \$\? beim Eintritt, inputs ohne' p1check
    return "$?"
Z
mkp n59; setf n59 I-0009 8 '-' && setf n59 I-0009 14 '-' && mutz n59 90 <<'Z' && run n59 1 '^FEHLER: fd-Lesestelle 1@90 in I-0009 ohne fd-Eintrag in inputs$' p1check
if [ -t 1 ]; then
Z
# 4001/4003 liegen in while ... done <<< "$keys" (4006): /dev/stdin liest dort die Schleifeneingabe, daher Stellen ohne umgebende Umleitung
mkp n60; mutz n60 8209 <<'Z' && run n60 1 '^FEHLER: /dev/stdin@8209 liest geerbtes stdin, inputs ohne stdin: I-0377$' p1check
    cat /dev/stdin || exit $?
Z
mkp n61; mutz n61 7410 <<'Z' && run n61 1 '^FEHLER: /dev/stdin@7410 liest geerbtes stdin, inputs ohne stdin: I-0346$' p1check
    git -C "$1" rev-parse HEAD < /dev/stdin || die "Failed to read HEAD of $1 (exit $?)."
Z
mkp n62; mutz n62 4003 <<'Z' && run n62 1 '^FEHLER: fd-Lesestelle 5@4003 in I-\d+ ohne fd-Eintrag in inputs$' p1check
                if [[ "$raw" != "$head_raw" ]] || ! env_raw_assignments "$key" /dev/fd/5 exists only <<< "$head"; then
Z
# E-0049 Runde 13: $? in Umleitungswort/Heredoc fail-closed, Pipeline nur rechte Seite (stdinquelle.sh), {VAR}-Umleitung ohne exec oeffnet
mkp n63; mutz n63 8209 <<'Z' && run n63 1 '^FEHLER: \$\?-Kriterium bildet die Form nicht ab: lancache_selectable_channels@8208 \(\$\? in Umleitungswort/Heredoc\)$' p1check
    : >"/dev/null.$?"; lancache_other_channels || exit $?
Z
mkp n64; mutz n64 8209 <<'Z' && run n64 1 '^FEHLER: /dev/stdin@8209 liest geerbtes stdin, inputs ohne stdin: I-0377$' p1check
    cat /dev/stdin | cat; lancache_other_channels || exit $?
Z
mkp n65; mutz n65 8209 <<'Z' && run n65 1 '^Stellen ausser read/mapfile: .*/dev/stdin@8209\(pipeline\)' p1check && nur_blob n65
    printf x | cat /dev/stdin; lancache_other_channels || exit $?
Z
mk n66; mutz n66 8209 <<'Z' && run n66 1 '^FEHLT\(stdin nicht in inputs\)\tI-0377\t8209\t'
    cat | cat; lancache_other_channels || exit $?
Z
mkp n67; mutz n67 249 <<'Z' && run n67 1 '^selbst geoeffnete Deskriptoren: 249@\{tty_fd\} ' p1check && nur_blob n67
    : {tty_fd}< /dev/tty || die "Failed to open /dev/tty to ask '$prompt' (exit $?)."
Z
# E-0049 Gate R14: je neu bewachte fd-0-Form ein Fall (Probe raw/e0049-fd-probe.out); I-0377 (8204-8211) hat inputs '-'
mkp n68; mutz n68 8209 <<'Z' && run n68 1 '^FEHLER: read@8209 liest geerbtes stdin, inputs ohne stdin: I-0377$' p1check
    : "$(read -r y; printf %s "$y")" <<<H; lancache_other_channels || exit $?
Z
mkp n69; mutz n69 8209 <<'Z' && run n69 1 '^Stellen: 103 \(2 /dev/stdin:umleitung 101 read/mapfile:umleitung\)$' p1check && nur_blob n69
    { : "$(read -r y; printf %s "$y")"; } <<<H; lancache_other_channels || exit $?
Z
mk n70; mutz n70 8209 <<'Z' && run n70 1 '^FEHLT\(stdin nicht in inputs\)\tI-0377\t8209\t'
    while read -r y; do :; done < <(cat); lancache_other_channels || exit $?
Z
mkp n71; mutz n71 8209 <<'Z' && run n71 1 '^FEHLER: stdin-Modell bildet die Form nicht ab: read@8209 \(asynchron ohne Quelle' p1check
    read -r y & wait "$!"; lancache_other_channels || exit $?
Z
mk n72; mutz n72 8209 <<'Z' && run n72 1 '^FEHLT\(async: [^\t]*\)\tI-0377\t8209\t'
    cat & wait "$!"; lancache_other_channels || exit $?
Z
mkp n73; mutz n73 8209 <<'Z' && run n73 1 '^FEHLER: stdin-Modell bildet die Form nicht ab: exec ohne Befehl auf fd 0 \(stdin dauerhaft, Handbuch 4\.1\)@8209$' p1check
    exec </dev/null; lancache_other_channels || exit $?
Z
mkp n74; mutz n74 8209 <<'Z' && run n74 1 '^FEHLER: stdin-Modell bildet die Form nicht ab: coproc \(Handbuch 3\.2\.6\)@8209$' p1check
    coproc cat; lancache_other_channels || exit $?
Z
mkp n75; mutz n75 8209 <<'Z' && run n75 1 '^FEHLER: stdin-Modell bildet die Form nicht ab: 3<&0 \(Duplikat von stdin\)@8209$' p1check
    cat 3<&0 /dev/null; lancache_other_channels || exit $?
Z
mkp n76; mutz n76 8209 <<'Z' && run n76 1 '^FEHLER: stdin-Modell bildet die Form nicht ab: mehrere stdin-Umleitungen an einem Befehl \(SC2261\)@8209$' p1check
    cat </dev/null <<<H; lancache_other_channels || exit $?
Z
mkp n77; mutz n77 8209 <<'Z' && run n77 1 '^FEHLER: \[\[ -t 0 \]\]@8209 liest geerbtes stdin, inputs ohne stdin: I-0377$' p1check
    [[ -t 0 ]] || :; lancache_other_channels || exit $?
Z
mkp n78; mutz n78 8209 <<'Z' && run n78 1 '^FEHLER: \[ -t 0@8209 liest geerbtes stdin, inputs ohne stdin: I-0377$' p1check
    [ -t 0 ] || :; lancache_other_channels || exit $?
Z
mkp n79; mutz n79 8209 <<'Z' && run n79 1 '^FEHLER: read -u 0@8209 liest geerbtes stdin, inputs ohne stdin: I-0377$' p1check
    read -r -u 0 y || :; lancache_other_channels || exit $?
Z
mkp n80; mutz n80 8209 <<'Z' && run n80 1 '^FEHLER: /dev/fd/0@8209 liest geerbtes stdin, inputs ohne stdin: I-0377$' p1check
    cat /dev/fd/0 || :; lancache_other_channels || exit $?
Z
mkp n81; mutz n81 8209 <<'Z' && run n81 1 '^FEHLER: read@8209 liest geerbtes stdin, inputs ohne stdin: I-0377$' p1check
    read -r y <&0 || :; lancache_other_channels || exit $?
Z
mkp n82; setf n82 I-0377 8 'fd 0' && run n82 1 '^FEHLER: inputs-Eintrag fd 0 ist stdin \(Handbuch 3\.6\), Eintrag heisst stdin: I-0377$' p1check
# n83-n92 (E-0049 Gate R14, Wort-Text aus codetexte.sh): Quoting nach 3.1.2, getopt-Optionen, Heredoc-Koerper, Z6, Arithmetik
mkp n83; mutz n83 8209 <<'Z' && run n83 1 '^FEHLER: /dev/stdin@8209 liest geerbtes stdin, inputs ohne stdin: I-0377$' p1check
    cat '/dev/stdin' || :; lancache_other_channels || exit $?
Z
mkp n84; mutz n84 8209 <<'Z' && run n84 1 '^FEHLER: /dev/stdin@8209 liest geerbtes stdin, inputs ohne stdin: I-0377$' p1check
    cat /dev/"stdin" || :; lancache_other_channels || exit $?
Z
mkp n85; mutz n85 8209 <<'Z' && run n85 1 '^FEHLER: read -u 0@8209 liest geerbtes stdin, inputs ohne stdin: I-0377$' p1check
    read -r -u0 y || :; lancache_other_channels || exit $?
Z
mkp n86; mutz n86 8209 <<'Z' && run n86 1 '^FEHLER: fd-Lesestelle 3@8209 in I-0377 ohne fd-Eintrag in inputs$' p1check && nur_blob n86 'FEHLER: fd-Lesestelle 3@8209 in I-0377 ohne fd-Eintrag in inputs'
    read -r -u3 y || :; lancache_other_channels || exit $?
Z
mkp n87; mutz n87 8209 <<'Z' && run n87 1 '^FEHLER: \[\[ -t 0 \]\]@8209 liest geerbtes stdin, inputs ohne stdin: I-0377$' p1check
    [[ -t '0' ]] || :; lancache_other_channels || exit $?
Z
mkp n88; mutz n88 8209 <<'Z' && run n88 1 '^FEHLER: stdin-Modell bildet die Form nicht ab: read mit dynamischem Wort an Optionsposition@8209$' p1check
    read -r "$v" y || :; lancache_other_channels || exit $?
Z
mk n89; mutz n89 6559 <<'Z' && run n89 1 '^FEHLT\(stdin nicht in inputs\)\tI-0323\t6559\t'
$(cat)
Z
mk n90; mutz n90 8209 <<'Z' && run n90 1 '^FEHLT\tI-0377\t8209\tneuvar\tread$'
    read -ru3 neuvar 3</dev/null || :; lancache_other_channels || exit $?
Z
mk n91; mutz n91 8209 <<'Z' && run n91 1 '^FEHLT\tI-0377\t8209\tneuarith$'
    : $(( "neuarith" + 1 )); lancache_other_channels || exit $?
Z
mkp n92; mutz n92 8209 <<'Z' && run n92 1 '^FEHLER: Wort ohne &-Eintrag: lancache_other_channels@8209$' p1check
    : lancache_other\_channels; lancache_other_channels || exit $?
Z
# n93-n96 (E-0049 Gate R15, Expansionen im Wort-Owner): 3.5.8 Pfad an der fd-0-Grenze, 3.5.1 Brace ergibt einen
# Funktionsnamen, 3.5.2 Tilde, 3.5.8 Pfad in einem Array-Element (Z2b)
mkp n93; mutz n93 8209 <<'Z' && run n93 1 '^FEHLER: stdin-Modell bildet die Form nicht ab: Wort mit Expansion \(pfad\) kann /dev/stdin bzw\. /dev/fd/N ergeben: /dev/std\[i\]n@8209$' p1check
    cat /dev/std[i]n >/dev/null || :; lancache_other_channels || exit $?
Z
mkp n94; mutz n94 8209 <<'Z' && run n94 1 '^FEHLER: Wort ohne &-Eintrag: lancache_other_channels@8209$' p1check
    : lancache_other_{channels,x}; lancache_other_channels || exit $?
Z
mkp n95; mutz n95 8209 <<'Z' && run n95 1 '^FEHLER: Tilde-Expansion \(3\.5\.2\) nicht abgebildet: ~@8209$' p1check
    : ~; lancache_other_channels || exit $?
Z
mk n96; mutz n96 8209 <<'Z' && run n96 1 '^PRUEFEN\tI-0377\t8209\t/tmp/\*$'
    local -a n96=(/tmp/*); lancache_other_channels || exit $?
Z
# n97-n115 (E-0050, Pass 2 Spalte callers): gueltiger Fall; fehlende, ueberzaehlige, falsche Kante; Grammatik und Reihenfolge;
# Kandidaten- und Einstiegstabelle gegen ihren Beleg; Vollstaendigkeit je Aufrufstelle; Pass-2-Feld ohne Owner in p1check
tsvset(){ # Fall Datei Bedingung Spalte Wert: Feld in passenden Zeilen ersetzen, Spalte 0 = Zeilen loeschen; mindestens ein Treffer.
  # Bedingung: "N=wert" je Spalte, mehrere durch Leerzeichen getrennt, alle muessen gelten (Vergleich als Zeichenfolge)
  local f=${W}/$1/evidence/raw/$2
  awk -F'\t' -v OFS='\t' -v B="$3" -v C="$4" -v X="$5" '
   BEGIN{ nb=split(B, bb, " "); for(i=1;i<=nb;i++){ p=index(bb[i], "="); bs[i]=substr(bb[i], 1, p-1)+0; bw[i]=substr(bb[i], p+1) } }
   { t=1; for(i=1;i<=nb;i++) if(($(bs[i]) "") != bw[i]) t=0 }
   t{ hit=1; if(C==0) next; $C=X } {print} END{ exit (hit?0:3) }' "${f}" >"${f}.neu" \
    || { echo "ABWEICHUNG	$1	MUTATION-NICHT-ANGEWENDET ($2: $3)"; fail=1; return 1; }
  mv "${f}.neu" "${f}"
}
zweites_muster(){ # Fall Skript Muster: die Ausgabe eines schon gestarteten Laufs enthaelt auch dieses Muster (kein zweiter Lauf)
  danach "$1" zweites_muster_pruefen "$@"
}
zweites_muster_pruefen(){ # laeuft ueber danach im Hintergrund: ABWEICHUNG markiert $W/.fail
  local treffer
  if grep -q -P "$3" "${W}/$1.$2.out"; then treffer=$(grep -m1 -P "$3" "${W}/$1.$2.out" | cut -c1-160 | sed 's/[[:space:]]*$//'); printf 'WIE-ERWARTET\t%s\t%s\t%s\n' "$1" "$2" "${treffer}"
  else printf 'ABWEICHUNG\t%s\t%s\tMuster fehlt: %s\n' "$1" "$2" "$3"; : >"${W}/.fail"; fi
}
zweites_muster n00 cmpcalls '^callers: Tabellenzeilen 124, Stellen 16, Zeilen mit Spalte 17 461 von 461$'
mk n97; del n97 I-0214 17 'I-0113@1827' && run n97 1 '^CALLERS-FEHLER\tSpalte 17 ungleich Soll: I-0214 ' cmpcalls
mk n98; setf n98 I-0043 17 'I-0444@10420' && run n98 1 '^CALLERS-FEHLER\tSpalte 17 ungleich Soll: I-0043 ' cmpcalls
mk n99; setf n99 I-0372 17 'I-0444@10421' && run n99 1 '^CALLERS-FEHLER\tSpalte 17 ungleich Soll: I-0372 ' cmpcalls
mk n100; setf n100 I-0043 17 'foo' && run n100 1 '^CALLERS-FEHLER\tGrammatik I-0043: foo$' cmpcalls
mk n101; setf n101 I-0316 17 '&I-0315@6155;?I-0214@4048' && run n101 1 '^CALLERS-FEHLER\tSpalte 17 ungleich Soll: I-0316 ' cmpcalls
mk n102; tsvset n102 p2-dyn-kandidaten.tsv '1=I-0110' 0 '' && run n102 1 '^CALLERS-FEHLER\tStelle ohne Zeile in der Kandidatentabelle: I-0110@1754$' cmpcalls
mk n103; tsvset n103 p2-dyn-kandidaten.tsv '1=I-0110 6=1779' 8 'I-0337' && run n103 1 '^CALLERS-FEHLER\tArgument 3 an poll_until@1779 ist nicht _stack_health_round, Zeile ' cmpcalls
mk n104; tsvset n104 p2-dyn-kandidaten.tsv '1=I-0027 2=283 6=10864' 0 '' && run n104 1 '^CALLERS-FEHLER\tAufrufstelle ohne Zeile: I-0027@283 an I-0450@10864$' cmpcalls
mk n105; tsvset n105 p2-einstiege.tsv '2=I-0184@3435' 3 'auto-update' && run n105 1 '^CALLERS-FEHLER\tunit-Beleg stimmt nicht: I-0184@3435 auto-update$' cmpcalls
mk n106; tsvset n106 p2-einstiege.tsv '2=.github/scripts/ci.sh@19346' 2 '.github/scripts/ci.sh@19345' && run n106 1 '^CALLERS-FEHLER\text-Beleg stimmt nicht: \.github/scripts/ci\.sh@19345 compose$' cmpcalls
mkp n107; setf n107 I-0043 18 'x' && run n107 1 '^FEHLER: Pass-2-Feld belegt in I-0043$' p1check
mk n108; setf n108 I-0043 17 '' && run n108 1 '^CALLERS-FEHLER\tSpalte 17 leer: I-0043$' cmpcalls
mk n109; tsvset n109 p2-dyn-kandidaten.tsv '1=I-0132 6=11185' 0 '' && run n109 1 '^CALLERS-FEHLER\tkette ohne passende Zeile des Wrappers: I-0214@4048 an I-0456@11185$' cmpcalls
mk n110; tsvset n110 p2-dyn-kandidaten.tsv '1=I-0214 6=6155' 8 'ohne:stdin' && run n110 1 '^CALLERS-FEHLER\tohne:stdin, aber -- an write_file_atomically@6155, Zeile ' cmpcalls
mk n111; tsvset n111 p2-dyn-kandidaten.tsv '1=I-0372 2=8118' 9 '8117' && run n111 1 '^CALLERS-FEHLER\tI-0444 ohne setup\.sh im Beleg, Zeile ' cmpcalls
mk n112; tsvset n112 p2-dyn-kandidaten.tsv '1=I-0028 3=quelle' 0 '' && run n112 1 '^CALLERS-FEHLER\tweiter ohne quelle-Zeile fuer ask_list$' cmpcalls
mk n113; tsvset n113 p2-dyn-kandidaten.tsv '1=I-0088 8=extern:dnf' 9 '1331' && run n113 1 '^CALLERS-FEHLER\textern dnf nicht in Zeile 1331, Zeile ' cmpcalls
mkp n115; setf n115 I-0043 26 'x ' && run n115 1 '^FEHLER: Leerzeichen am Feldrand Zeile \d+ Spalte 26$' p1check
mk n114; tsvset n114 p2-dyn-kandidaten.tsv '1=I-0027 2=281 6=1111' 8 'ohne:leer' && run n114 1 '^CALLERS-FEHLER\tohne:leer, aber Argument 7 belegt an ask_checked@1111, Zeile ' cmpcalls
# n116-n125 (E-0050 §16, Form 8 proz): Einstiegstabelle gegen den AST (fehlende, zusaetzliche, doppelte Zeile, Unterbefehl),
# Spalte 17 (fehlender Eintrag, Eintrag ausserhalb I-0444), calls-Kante, Erkennung (Pfadform, Variable, bash -c)
zweites_muster n00 cmpcalls '^I-0159\t2605\tbash\tbash\t[$]STACK_SETUP_SH\tcompose\terkannt$'
zweites_muster n00 cmpcalls '^I-0329\t6914\ttimeout\tbash\t-c oder ohne Skript\t-\tnicht-erkannt$'
mk n116; tsvset n116 p2-einstiege.tsv '1=proz 2=I-0340@7287' 0 '' && run n116 1 '^CALLERS-FEHLER\tInterpreter-Stelle I-0340@7287: im AST 1-mal, proz-Zeilen 0$' cmpcalls
mk n117; printf 'proz\tI-0372@8118\tcompose\n' >>"${W}/n117/evidence/raw/p2-einstiege.tsv" && run n117 1 '^CALLERS-FEHLER\tproz ohne erkannte Interpreter-Stelle im Element: I-0372@8118$' cmpcalls
mk n118; printf 'proz\tI-0159@2605\tcompose\n' >>"${W}/n118/evidence/raw/p2-einstiege.tsv" && run n118 1 '^CALLERS-FEHLER\tInterpreter-Stelle I-0159@2605: im AST 1-mal, proz-Zeilen 2$' cmpcalls
mk n119; tsvset n119 p2-einstiege.tsv '1=proz 2=I-0340@7287' 3 'compose' && run n119 1 '^CALLERS-FEHLER\tproz-Unterbefehl stimmt nicht: I-0340@7287 compose, AST: restore$' cmpcalls
mk n120; del n120 I-0444 17 'proz:I-0340@7287:restore' && run n120 1 '^CALLERS-FEHLER\tSpalte 17 ungleich Soll: I-0444 ' cmpcalls
mk n121; setf n121 I-0043 17 'proz:I-0159@2605:compose' && run n121 1 '^CALLERS-FEHLER\tEinstieg ausserhalb I-0444: I-0043$' cmpcalls
mk n122; del n122 I-0340 10 'bash@7287' && run n122 1 '^CALLERS-FEHLER\tkein bash@7287 in calls von I-0340$' cmpcalls
mk n123; mutz n123 7287 <<'Z' && run n123 1 '^CALLERS-FEHLER\tproz ohne erkannte Interpreter-Stelle im Element: I-0340@7287$' cmpcalls
    if env -u LANCACHE_UPDATE_RESUMED bash "$code/other.sh" restore "$latest_backup" "$install_dir"; then
Z
mk n124; mutz n124 7304 <<'Z' && run n124 1 '^CALLERS-FEHLER\tproz ohne erkannte Interpreter-Stelle im Element: I-0159@2605$' cmpcalls
        local restored_env STACK_SETUP_SH="$code/other.sh"
Z
mk n125; mutz n125 7287 <<'Z' && run n125 1 '^CALLERS-FEHLER\tproz ohne erkannte Interpreter-Stelle im Element: I-0340@7287$' cmpcalls
    if env -u LANCACHE_UPDATE_RESUMED bash -c "$code/setup.sh" restore "$latest_backup" "$install_dir"; then
Z
# n126-n128 (§16 Form 7): nicht literaler Unterbefehl nur als UNKNOWN (n127 gueltig), literaler nicht als UNKNOWN
mk n126; mutz n126 7287 <<'Z' && run n126 1 '^CALLERS-FEHLER\tproz-Unterbefehl stimmt nicht: I-0340@7287 restore, AST: <dyn>$' cmpcalls
    if env -u LANCACHE_UPDATE_RESUMED bash "$code/setup.sh" "$latest_backup" "$install_dir"; then
Z
mk n127; mutz n127 7287 <<'Z' && tsvset n127 p2-einstiege.tsv '1=proz 2=I-0340@7287' 3 'UNKNOWN' && del n127 I-0444 17 'proz:I-0340@7287:restore' && add n127 I-0444 17 'UNKNOWN:proz I-0340@7287 Unterbefehl nicht literal' && run n127 0 '^offen: 0$' cmpcalls
    if env -u LANCACHE_UPDATE_RESUMED bash "$code/setup.sh" "$latest_backup" "$install_dir"; then
Z
mk n128; tsvset n128 p2-einstiege.tsv '1=proz 2=I-0340@7287' 3 'UNKNOWN' && run n128 1 '^CALLERS-FEHLER\tproz-Unterbefehl stimmt nicht: I-0340@7287 UNKNOWN, AST: restore$' cmpcalls

wait
exec >&"${AUS}"
[[ -e "${W}/.fail" ]] && fail=1
cat "${W}"/.slot/*
if [[ ${fail} -eq 0 ]]; then summe='alle Faelle wie erwartet'; else summe='mindestens eine ABWEICHUNG'; fi
echo "Summe: ${summe}${F:+ (gefiltert: ${F}, kein Volllauf)}"
exit "${fail}"
