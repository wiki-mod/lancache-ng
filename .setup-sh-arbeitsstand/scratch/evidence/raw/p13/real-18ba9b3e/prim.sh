# prim.sh <protokoll> <befehl> [antworten]
L=$1; C=$2; shift 2
timeout 590 python3 -I fahrer.py setupsh-primary "$L" "$C" 'nightly anyway=y' "$@"
sed 's/\x1b\[[0-9;?]*[a-zA-Z]//g' "$L" | tr '\r' '\n' | grep -aE '✓|✗|⚠|↷|▶|FAHRER|\]:|: $|rror' | grep -avE 'Get:|liberror' | cut -c1-240 | uniq | tail -${ZEILEN:-40}
