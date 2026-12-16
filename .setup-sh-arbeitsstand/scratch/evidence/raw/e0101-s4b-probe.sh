# Probe C027 (E-0101 s4b): I-0142 env_key_or_old_name, Modus move und add, alter Schlüssel nur in .env.local.
# Funktionen unverändert aus kopf.sh. debian:trixie, --network none.
W=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0082-probe
cmp <(head -n 10358 "$W/setup.sh") "$W/kopf.sh" && echo "kopf.sh = head -n 10358 baseline"
docker run --rm --network none -v "$W:/r:ro" debian:trixie bash -c '
cd /r; set -- help; source ./kopf.sh >/dev/null 2>&1 || { echo "[kopf rc=$?]"; exit 1; }
d=/opt/t; f=$d/.env
for mode in move add; do
  echo "Modus $mode: .env ohne IP_HTTP/IP_STANDARD, .env.local IP_STANDARD=192.0.2.20"
  rm -rf $d; mkdir -p $d; printf "%s\n" X=1 > "$f"; printf "%s\n" IP_STANDARD=192.0.2.20 > "$f.local"
  ( env_key_or_old_name "$f" $mode ) 2>&1 | sed "s/^/  out: /"
  echo "  .env:"; sed "s/^/    /" "$f"; echo "  .env.local:"; sed "s/^/    /" "$f.local"
done
' 2>&1
