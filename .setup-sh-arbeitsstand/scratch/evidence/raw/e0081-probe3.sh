# Vorbereitung (vor diesem Skript ausgeführt): Kopie mit einer zusätzlichen Default-Zeile nach ANY_BIND_IP (neue Zeile 1278 der Kopie)
#   mkdir -p $O/v21/.github/yaml && cp $W/setup.sh $O/v21/setup.sh
#   sed 's/^    - ANY_BIND_IP=0.0.0.0$/    - ANY_BIND_IP=0.0.0.0\n    - OPS_MAIL=ops@host@example/' $W/.github/yaml/build-manifest.yml > $O/v21/.github/yaml/build-manifest.yml
#   diff zeigte genau eine eingefügte Zeile (+    - OPS_MAIL=ops@host@example).
# Probe C007 Teil 3: V-21 als echter Start von setup.sh; doppelter Schlüssel/Block und Escape-Formen lancache_sot_read gegen yq
W=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0078-sotprobe/cur; O=/opt/lancache_ng/tmp/e0081
echo "=== V-21 Kontrolle: unveränderte SOT, bash setup.sh help"
docker run --rm --network none -v "$W:/r:ro" debian:trixie bash -c 'cd /r && bash setup.sh help >/dev/null 2>/tmp/e; echo "rc=$?"; tail -2 /tmp/e'
echo "=== V-21 Probe: SOT mit OPS_MAIL=ops@host@example, bash setup.sh help"
docker run --rm --network none -v "$O/v21:/r:ro" debian:trixie bash -c 'cd /r && bash setup.sh help >/dev/null 2>/tmp/e; echo "rc=$?"; tail -3 /tmp/e'
printf '%s\n' "runtime:" "  a: eins" "  a: zwei" "  b: \"x\\ny\"" "  c: 'it''s'" "  d: \"q\\\"z\"" > "$O/varianten2.yml"
printf '%s\n' "runtime:" "  a: eins" "other:" "  e: 1" "runtime:" "  f: drei" > "$O/varianten3.yml"
echo "=== Formen (varianten2.yml, varianten3.yml)"; cat "$O/varianten2.yml"; echo ---; cat "$O/varianten3.yml"
docker run --rm --network none -v "$W:/r:ro" -v "$O:/o:ro" debian:trixie bash -c '
cd /r; set -- help; source ./kopf.sh >/dev/null 2>&1 || exit 1
LANCACHE_SOT_TEXT=$(cat /o/varianten2.yml)
for k in a b c d; do printf "  setup.sh runtime.%s -> [%s]\n" "$k" "$( (lancache_sot_read value $k runtime) 2>&1 | tr "\n" "|")"; done
LANCACHE_SOT_TEXT=$(cat /o/varianten3.yml)
for k in a f; do printf "  setup.sh (varianten3) runtime.%s -> [%s]\n" "$k" "$( (lancache_sot_read value $k runtime) 2>&1 | tr "\n" "|")"; done'
for k in a b c d; do printf "  yq runtime.%s -> [%s]\n" "$k" "$(yq -r ".runtime.$k" "$O/varianten2.yml" 2>&1 | tr "\n" "|")"; done
for k in a f; do printf "  yq (varianten3) runtime.%s -> [%s]\n" "$k" "$(yq -r ".runtime.$k" "$O/varianten3.yml" 2>&1 | tr "\n" "|")"; done
