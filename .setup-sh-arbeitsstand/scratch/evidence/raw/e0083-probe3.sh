# C009 Probe 3: schreibt setup.sh in .env.local? env_key_or_old_name add/move (Aufrufer 7836, 5391) mit einem alten Schlüssel nur in .env.local.
# Baseline 37921576, Arbeitskopie .arbeit/e0082-probe; debian:trixie, --network none; kopf.sh = head -n 10358 setup.sh mit set -euo pipefail.
W=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0082-probe
docker run --rm --network none -v "$W:/r:ro" debian:trixie timeout 60 bash -c '
cd /r && set -- help && source ./kopf.sh >/dev/null 2>&1
d=$(mktemp -d)
printf "IP_HTTP=10.0.0.10\n" > "$d/.env"; printf "IP_STANDARD=10.0.0.99\n" > "$d/.env.local"; chmod 600 "$d/.env" "$d/.env.local"
echo "== vorher .env.local"; cat "$d/.env.local"
env_key_or_old_name "$d/.env" add >/dev/null 2>&1; echo "== nach add .env.local"; cat "$d/.env.local"
env_key_or_old_name "$d/.env" move >/dev/null 2>&1; echo "== nach move .env.local"; cat "$d/.env.local"; echo "== .env"; cat "$d/.env"
' 2>&1 | sed 's/[[:space:]]*$//'
printf '[rc=%s]\n' "${PIPESTATUS[0]}"
