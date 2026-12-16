#!/usr/bin/env bash
# E-0078 Probe: Checkout mit fremdem Besitzer (git safe.directory) – I-0253 vertraut ihm, I-0343 nicht.
# checkout_branch_name wird unverändert aus der Baseline gezogen und unter set -euo pipefail (setup.sh Zeile 18) ausgeführt.
set -u
B="${1:?Pfad zur Baseline setup.sh}"
harness() {
    printf 'set -euo pipefail\nRED= GREEN= YELLOW= BOLD= CYAN= RESET=\n'
    grep -E '^(print_error|die)\(\)|^die\(\) ' "$B"
    awk '$0 ~ /^checkout_branch_name\(\) *\{/ {p=1} p {print} p && /^\}/ {exit}' "$B"
}
rc=0
harness | docker run -i --rm debian:trixie bash -c '
cat > /h.sh
apt-get update -qq >/dev/null && apt-get install -y -qq --no-install-recommends git >/dev/null 2>&1 || exit 90
git --version
useradd -m -u 1000 u || exit 91
su u -c "git init -q /tmp/r && git -C /tmp/r -c user.name=u -c user.email=u@example.invalid commit -q --allow-empty -m x" || exit 92
echo "--- root ohne SUDO_UID: git rev-parse"
o=$(git -C /tmp/r rev-parse --is-inside-work-tree 2>&1); echo "rc=$? $o"
echo "--- root ohne SUDO_UID: checkout_branch_name (I-0343)"
bash -c ". /h.sh; checkout_branch_name /tmp/r; echo nicht-erreicht"; echo "rc=$?"
echo "--- root ohne SUDO_UID, mit -c safe.directory (Weg von I-0253)"
o=$(git -c safe.directory=/tmp/r -C /tmp/r symbolic-ref --quiet --short HEAD 2>&1); echo "rc=$? $o"
echo "--- root mit SUDO_UID=1000 (sudo durch den Besitzer)"
o=$(SUDO_UID=1000 git -C /tmp/r symbolic-ref --quiet --short HEAD 2>&1); echo "rc=$? $o"' || rc=$?
printf -- '--- rc=%s\n' "$rc"
