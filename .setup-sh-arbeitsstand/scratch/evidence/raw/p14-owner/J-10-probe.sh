# Probe J-10: echte Funktionen und echtes SOT; nur die Entscheidung läuft
. /funktionen.sh /w/setup.sh
A=$(printf 'a%.0s' {1..40}); B=$(printf 'b%.0s' {1..40})
t() { printf '%-9s tag=%-10.10s ref=%-12.12s -> ' "$1" "${2:--}" "${3:--}"; if o=$(LANCACHE_IMAGE_TAG="$2"; require_one_code_choice "$1" "$3" 2>&1); then echo ok; else echo "rc $? $o" | tr '\n' ' ' | cut -c1-150; echo; fi; }
t latest; t nightly; t latest latest; t nightly nightly; t latest nightly; t nightly latest; t latest v1.2.3; t nightly "sha-$A"
t latest '' master; t nightly '' current_dev; t latest '' current_dev; t nightly '' master; t latest '' v0.4.0; t nightly '' feature/x
t latest v1.2.3 v1.2.3; t latest v1.2.3 v1.2.4; t nightly "sha-$A" "$A"; t nightly "sha-$A" "$B"; t latest latest master; t latest pinned
