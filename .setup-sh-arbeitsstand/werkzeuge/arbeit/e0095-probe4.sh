# E-0095 Probe 4: die in der Schleife vor "| sort" unter den Optionen von setup.sh (Zeile 18)
set -euo pipefail
die() { printf 'DIE: %s\n' "$1" >&2; exit 1; }
f() { for k in a b; do [[ "$k" != b ]] || die "Fehler bei $k"; printf '%s\n' "$k"; done | sort -u | awk '{ print length, $0 }'; }
out=$(f) || { printf 'Aufrufer sieht rc=%s, Teilausgabe=[%s]\n' "$?" "$out"; exit 0; }
printf 'Aufrufer sieht Erfolg, Ausgabe=[%s]\n' "$out"
