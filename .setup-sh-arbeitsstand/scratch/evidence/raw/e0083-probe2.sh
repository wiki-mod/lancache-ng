# C009 Probe 2: Zeilenenden beim Ersetzen in setup.sh (Baseline 37921576, Arbeitskopie .arbeit/e0082-probe).
# CRLF-Datei, ein Schlüssel wird ersetzt; od zeigt, welche Zeilen ihr CR behalten. Fehlendes Zeilenende am Schluss.
# debian:trixie, --network none; kopf.sh = head -n 10358 setup.sh mit set -euo pipefail.
W=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0082-probe
docker run --rm --network none -v "$W:/r:ro" debian:trixie timeout 60 bash -c '
cd /r && set -- help && source ./kopf.sh >/dev/null 2>&1
d=$(mktemp -d)
printf "# c\r\nA=1\r\nB=2\r\n" > "$d/e.env"; set_env_assignment A 9 "$d/e.env"; echo "== CRLF, A ersetzt"; od -c "$d/e.env"
printf "A=1\nB=2" > "$d/f.env"; set_env_assignment A 9 "$d/f.env"; echo "== ohne Zeilenende, A ersetzt"; od -c "$d/f.env"
printf "A=1\nB=2" > "$d/g.env"; set_env_assignment C 3 "$d/g.env"; echo "== ohne Zeilenende, C angehaengt"; od -c "$d/g.env"
' 2>&1 | sed 's/[[:space:]]*$//'
printf '[rc=%s]\n' "${PIPESTATUS[0]}"
