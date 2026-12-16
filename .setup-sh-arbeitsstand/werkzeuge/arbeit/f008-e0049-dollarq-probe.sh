#!/usr/bin/env bash
# Probe zu E-0049 R13-1: welchen Wert liest $? in der ersten Anweisung einer Funktion? Optionen wie setup.sh Zeile 18.
# Jede Funktion wird als `false || fN` aufgerufen: beim Eintritt ist $? = 1. Ausgabe 1 = Eintrittswert gelesen, 0 = nach einem Befehl.
# Aufruf: bash e0049-dollarq-probe.sh <leeres-arbeitsverzeichnis>
set -euo pipefail
W=$1
bv=$(bash --version)
printf '%s\n' "${bv%%$'\n'*}"
po=$(set -o | grep -E '^pipefail')
echo "Optionen: $- ${po}"
p(){ printf '%-34s -> %s\n' "$1" "$2"; }

# f01 liefert den Eintrittswert als Rueckgabewert; set +e, damit rc 1 das Skript nicht beendet.
f01(){ return "$?"; }
set +e; false || f01; f01rc=$?; set -e
p "return \"\$?\"" "${f01rc}"

f02(){ if [[ $? -eq 1 ]]; then echo 1; else echo 0; fi; }
r=$(false || f02); p "[[ \$? -eq 1 ]] (TestClause)" "${r}"

f03(){ echo $((0)) $?; }
r=$(false || f03); p "echo \$((0)) \$?" "${r}"

f04(){ echo "$(true)" $?; }
r=$(false || f04); p "echo \"\$(true)\" \$?" "${r}"

f05(){ local x y; x=$(true) y=$?; echo "${y}"; }
r=$(false || f05); p "x=\$(true) y=\$? (nach local)" "${r}"

f05b(){ x=$(true) y=$?; echo "${x}${y}"; }
r=$(false || f05b); p "x=\$(true) y=\$? (erste Anweisung)" "${r}"

f06(){ cat <<EOF
$?
EOF
}
r=$(false || f06); p "cat <<EOF / \$? / EOF" "${r}"

f07(){ : >"${W}/q.$?"; ls "${W}"; rm -f "${W}"/q.*; }
r=$(false || f07); p ": >\"\$W/q.\$?\"" "${r}"

f08(){ local s=$?; echo "${s}"; }
r=$(false || f08); p "local s=\$?" "${r}"

# local -r statt local: SC2155 warnt bei -r nicht (raw/extern/shellcheck-wiki-SC2155.md), die Deklaration mit CmdSubst bleibt dieselbe.
f09(){ local -r a=$(true) b=$?; echo "${a}${b}"; }
r=$(false || f09); p "local -r a=\$(true) b=\$?" "${r}"

f10(){ case $? in 1) echo 1 ;; *) echo 0 ;; esac; }
r=$(false || f10); p "case \$? in" "${r}"

f11(){ true || :; echo $?; }
r=$(false || f11); p "true || :; echo \$? (zweite Anw.)" "${r}"

# Ausgabe "1", Leerzeile; die Befehlsersetzung entfernt die abschliessenden Zeilenumbrueche.
f12(){ printf '%s\n' "$?" "$(true)"; }
r=$(false || f12); p "printf \"\$?\" \"\$(true)\"" "${r}"

f13(){ (( 1 )) && echo $?; }
r=$(false || f13); p "(( 1 )) && echo \$?" "${r}"

f15() ( echo "$?" )
r=$(false || f15); p "f15() ( echo \"\$?\" ) (Koerper Subshell)" "${r}"
# Koerper ohne { } oder ( ) (POSIX erlaubt jedes Compound Command) ist hier nicht erprobt: shellcheck verlangt { } oder ( )
# (SC1064, raw/extern/shellcheck-wiki-SC1064.md); setup.sh hat 0 solche Koerper, p1check meldet jeden als FEHLER.
