#!/usr/bin/env bash
# Probe zu /opt/lancache_ng/scripts/sicherung.sh Zeile 249 (git archive | tar -x unter pipefail): 300 Laeufe mit dem
# Scratch-Repo; jeder rc ungleich 0 der Pipe zaehlt. Ersetzt raw/e0050f-tar-probe.out (dort war der Befehl umschrieben).
# Aufruf: bash evidence/raw/e0050h-tar-probe.sh   (TMPDIR gesetzt; Protokoll nach stdout; rc 0 nur bei 0 von 300)
# Im Schleifenschritt bricht ein Fehler von mkdir oder rm den Schritt ab (exit 2), ein rc der Pipe wird gezaehlt.
set -u -o pipefail
cd /opt/lancache_ng/scratch/setup.sh || exit 2
T=${TMPDIR:?}
# shellcheck source=SCRIPTDIR/schritt.sh
source evidence/raw/schritt.sh || exit 2
jetzt=$(TZ=Europe/Berlin date '+%Y-%m-%d %H:%M:%S %Z') || exit 2
echo "Start ${jetzt}" || exit 2
schritt "tar --version"
schritt "sed -n '249p' /opt/lancache_ng/scripts/sicherung.sh"
schritt "( n=0; for ((i = 1; i <= 300; i++)); do mkdir ${T}/tar-probe || exit 2; git archive --format=tar HEAD | tar -x -C ${T}/tar-probe || { n=\$((n + 1)); echo \"Lauf \${i}: rc ungleich 0\" || exit 2; }; rm -r -- ${T}/tar-probe || exit 2; done; echo \"\${n} von 300 Laeufen rc ungleich 0\" || exit 2; [[ \${n} -eq 0 ]] )"
jetzt=$(TZ=Europe/Berlin date '+%Y-%m-%d %H:%M:%S %Z') || exit 2
echo "Ende ${jetzt}" || exit 2
schritt_ende
