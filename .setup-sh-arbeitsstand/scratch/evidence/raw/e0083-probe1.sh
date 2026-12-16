# C009 Probe 1: Dateimodus und Inode der ENV-Schreiber von setup.sh (Baseline 37921576, Arbeitskopie .arbeit/e0082-probe).
# A: set_env_assignment auf fehlende Datei (Anhängepfad >>); B: gleicher Wert erneut (Ersetzpfad, Inode);
# C: Datei 0640, neuer Schlüssel (Anhängen) und geänderter Wert (Ersetzen) – Modus danach.
# debian:trixie, --network none; kopf.sh = head -n 10358 setup.sh mit set -euo pipefail.
W=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0082-probe
docker run --rm --network none -v "$W:/r:ro" debian:trixie timeout 60 bash -c '
cd /r && set -- help && source ./kopf.sh >/dev/null 2>&1
umask; d=$(mktemp -d)
echo "== A fehlende Datei"
set_env_assignment K v "$d/a.env"; stat -c "%a %s" "$d/a.env"; cat "$d/a.env"
echo "== B gleicher Wert"
printf "K=v\n" > "$d/b.env"; chmod 600 "$d/b.env"; i1=$(stat -c %i "$d/b.env")
set_env_assignment K v "$d/b.env"; i2=$(stat -c %i "$d/b.env"); echo "inode vorher=$i1 nachher=$i2 modus=$(stat -c %a "$d/b.env")"; cat "$d/b.env"
echo "== C Modus 0640"
printf "K=v\n" > "$d/c.env"; chmod 640 "$d/c.env"
set_env_assignment L 1 "$d/c.env"; echo "nach Anhaengen: $(stat -c %a "$d/c.env")"
set_env_assignment K w "$d/c.env"; echo "nach Ersetzen: $(stat -c %a "$d/c.env")"; cat "$d/c.env"
' 2>&1 | sed 's/[[:space:]]*$//'
printf '[rc=%s]\n' "${PIPESTATUS[0]}"
