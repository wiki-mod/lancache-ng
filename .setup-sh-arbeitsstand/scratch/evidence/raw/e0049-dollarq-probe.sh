#!/usr/bin/env bash
# Probe zu E-0049 R13-1: welchen Wert liest $? in der ersten Anweisung einer Funktion? Optionen wie setup.sh Zeile 18.
# Jede Funktion wird als `false || fN` aufgerufen: beim Eintritt ist $? = 1. Ausgabe 1 = Eintrittswert gelesen, 0 = nach einem Befehl.
# Aufruf: bash e0049-dollarq-probe.sh <leeres-arbeitsverzeichnis>
set -euo pipefail
W=$1
bash --version | head -1
echo "Optionen: $- $(set -o | grep -E '^pipefail')"
p(){ printf '%-34s -> %s\n' "$1" "$2"; }

f01(){ return "$?"; }
f01rc=0; false || f01 || f01rc=$?; p 'return "$?"' "${f01rc}"

f02(){ if [[ $? -eq 1 ]]; then echo 1; else echo 0; fi; }
p '[[ $? -eq 1 ]] (TestClause)' "$(false || f02)"

f03(){ echo $((0)) $?; }
p 'echo $((0)) $?' "$(false || f03)"

f04(){ echo "$(true)" $?; }
p 'echo "$(true)" $?' "$(false || f04)"

f05(){ local x y; x=$(true) y=$?; echo "${y}"; }
p 'x=$(true) y=$? (nach local)' "$(false || f05)"

f05b(){ x=$(true) y=$?; echo "${x}${y}"; }
p 'x=$(true) y=$? (erste Anweisung)' "$(false || f05b)"

f06(){ cat <<EOF
$?
EOF
}
p 'cat <<EOF / $? / EOF' "$(false || f06)"

f07(){ : >"${W}/q.$?"; ls "${W}"; rm -f "${W}"/q.*; }
p ': >"$W/q.$?"' "$(false || f07)"

f08(){ local s=$?; echo "${s}"; }
p 'local s=$?' "$(false || f08)"

# local -r statt local: SC2155 warnt bei -r nicht (raw/extern/shellcheck-wiki-SC2155.md), die Deklaration mit CmdSubst bleibt dieselbe.
f09(){ local -r a=$(true) b=$?; echo "${a}${b}"; }
p 'local -r a=$(true) b=$?' "$(false || f09)"

f10(){ case $? in 1) echo 1 ;; *) echo 0 ;; esac; }
p 'case $? in' "$(false || f10)"

f11(){ true || :; echo $?; }
p 'true || :; echo $? (zweite Anw.)' "$(false || f11)"

f12(){ printf '%s\n' "$?" "$(true)"; }
p 'printf "$?" "$(true)"' "$(false || f12 | head -1)"

f13(){ (( 1 )) && echo $?; }
p '(( 1 )) && echo $?' "$(false || f13)"

f15() ( echo "$?" )
p 'f15() ( echo "$?" ) (Koerper Subshell)' "$(false || f15)"
# Koerper ohne { } oder ( ) (POSIX erlaubt jedes Compound Command) ist hier nicht erprobt: shellcheck verlangt { } oder ( )
# (SC1064, raw/extern/shellcheck-wiki-SC1064.md); setup.sh hat 0 solche Koerper, p1check meldet jeden als FEHLER.
