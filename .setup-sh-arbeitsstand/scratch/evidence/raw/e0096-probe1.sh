# Probe 1 (C022): Ein Kindprozess, der stdin liest, verbraucht unter "Skript per Pipe an bash" den Rest des Skripts.
# Lokal, ohne Netz; Optionen wie setup.sh Zeile 18.
set -euo pipefail
skript='set -euo pipefail
echo "vor cat"
cat >/dev/null
echo "nach cat (nur sichtbar, wenn cat den Rest nicht gelesen hat)"'
echo "== A: Skript per Pipe (wie curl | bash)"
rc=0; printf '%s\n' "$skript" | bash || rc=$?; echo "rc=$rc"
echo "== B: dasselbe mit </dev/null am Kindprozess (Gegenprobe)"
rc=0; printf '%s\n' "${skript/cat >\/dev\/null/cat >\/dev\/null </dev/null}" | bash || rc=$?; echo "rc=$rc"
echo "== C: Skript als Datei (wie bash <(curl …) bzw. lokale Kopie), stdin leer"
f=$(mktemp -p /opt/lancache_ng/scratch/setup.sh/.arbeit); printf '%s\n' "$skript" > "$f"; rc=0; bash "$f" </dev/null || rc=$?; echo "rc=$rc"; rm -f -- "$f"
