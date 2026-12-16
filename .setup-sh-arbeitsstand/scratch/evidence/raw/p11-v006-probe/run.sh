# P11-Referenz V006: frischer Primary-Install ohne Vorinstallation; Modus "tty" (script, Enter auf jede Frage) oder "notty" (</dev/null).
set -uo pipefail
modus=${1:?tty|notty}
G=(git -c user.name=p -c user.email=p@p)
mkdir -p /w/src && cd /w/src && "${G[@]}" init -q -b current_dev .
mkdir -p .github/yaml deploy/prod services/dns
cp /p/bm.yml .github/yaml/build-manifest.yml; cp /p/setup.sh setup.sh; chmod 755 setup.sh; cp /p/prod-compose.yml deploy/prod/docker-compose.yml
echo v1 > services/dns/cdn-domains.txt; printf 'deploy/prod/.env\n' > .gitignore
"${G[@]}" add -A && "${G[@]}" commit -q -m c1 && "${G[@]}" branch master
git clone -q --bare /w/src /w/origin.git
if [[ $modus = notty-vorhanden ]]; then
  mkdir -p /opt/lancache-ng && git clone -q -b current_dev /w/origin.git /opt/lancache-ng/nightly && ln -sfn nightly /opt/lancache-ng/current
  printf 'LISTEN_IP=192.0.2.20\nIP_HTTP=192.0.2.20\nLANCACHE_IMAGE_CHANNEL=nightly\n' > /opt/lancache-ng/nightly/deploy/prod/.env
fi
if [[ $modus = v004-* ]]; then rm -f /usr/bin/jq; export PATH=/p/shim-apk:$PATH APK_SHIM=${modus#v004-}; fi
export PATH=/p/shim:$PATH PROBE_REPO_URL=/w/origin LANCACHE_IMAGE_PREFIX=wiki-mod/lancache-ng
ip link add dummy0 type dummy && ip addr add 192.0.2.20/24 dev dummy0 && ip link set dummy0 up && ip route add default via 192.0.2.1 dev dummy0 || echo "kein dummy-Netz"
touch /w/.marke; sleep 1
cd /w/src
if [[ $modus = tty ]]; then
  (sleep 3; for i in $(seq 1 120); do printf '\n'; sleep 0.3; done) | timeout 150 script -qfec "bash ./setup.sh install latest" /w/typescript > /dev/null 2>&1
  echo "rc=$?"; sed 's/\x1b\[[0-9;]*[a-zA-Z]//g; s/\r//g' /w/typescript | grep -v '^\s*$'
elif [[ $modus = v019-* ]]; then
  # Antwortfolge: IP Vorgabe, HTTPS aus, Datenordner (absolut bzw. relativ), sonst Vorgaben
  case $modus in v019-abs) daten=/srv/lng-daten ;; *) daten=daten-relativ ;; esac
  (sleep 8; for z in "" "n" "$daten"; do printf '%s\n' "$z"; sleep 0.5; done; for i in $(seq 1 40); do printf '\n'; sleep 0.5; done) | timeout 150 script -qfec "bash ./setup.sh install latest" /w/typescript > /dev/null 2>&1
  echo "rc=$?"; sed 's/\x1b\[[0-9;]*[a-zA-Z]//g; s/\r//g' /w/typescript | grep -v '^\s*$'
  echo "--- .env (Pfade)"; grep -E '^[A-Z_]*(DIR|PATH)=' /opt/lancache-ng/latest/deploy/prod/.env 2>&1
  echo "--- angelegte Daten-Ordner"; ls -la /srv /w/src 2>&1 | grep -v '^total'
elif [[ $modus = v013 ]]; then
  # Antwortfolge: ungültig, dann gültig; "n" auf "Allow Admin-UI without authentication?" einmal
  antworten=( "999.1.1.1" "" "x" "n" "" "relativ/pfad" "" "abc" "" "" "" "bad domain!" "" "" "" "foo" "" "" "" "" "n" "" "" )
  (sleep 8; for z in "${antworten[@]}"; do printf '%s\n' "$z"; sleep 0.5; done; for i in $(seq 1 30); do printf '\n'; sleep 0.5; done) | timeout 150 script -qfec "bash ./setup.sh install latest" /w/typescript > /dev/null 2>&1
  echo "rc=$?"; sed 's/\x1b\[[0-9;]*[a-zA-Z]//g; s/\r//g' /w/typescript | grep -v '^\s*$'
  echo "--- .env (Werte)"; grep -E '^(IP_HTTP|IP_HTTPS|HTTPS_ENABLED|CACHE_DIR|CACHE_SIZE[A-Z_]*|LAN_DOMAIN|DHCP_MODE|ALLOW_INSECURE_UI|UI_AUTH_USER|LANCACHE_DATA_DIR)=' /opt/lancache-ng/latest/deploy/prod/.env 2>&1
else
  timeout 150 bash ./setup.sh install latest </dev/null > /w/out 2>&1
  echo "rc=$?"; sed 's/\x1b\[[0-9;]*[a-zA-Z]//g; s/\r//g' /w/out | grep -v '^\s*$'
fi
if [[ ${V033_ENDE:-} = 1 ]]; then
  echo "--- .env Ende (od)"; tail -c 160 /opt/lancache-ng/latest/deploy/prod/.env | od -An -c | tail -4
  echo "--- Reste *.tmp.*"; find /opt/lancache-ng -name '*.tmp.*' 2>&1
fi
if [[ ${V033_WIEDER:-} = 1 ]]; then
  echo "=== zweiter Lauf nach Platzfreigabe (tmpfs neu, größer)"; mount -o remount,size=4m /opt/lancache-ng 2>&1 || echo "remount nicht möglich"
  cd /w/src; (sleep 8; for z in "" "n" "/srv/lng-daten"; do printf '%s\n' "$z"; sleep 0.5; done; for i in $(seq 1 40); do printf '\n'; sleep 0.5; done) | timeout 150 script -qfec "bash ./setup.sh install latest" /w/typescript2 > /dev/null 2>&1
  echo "rc2=$?"; sed 's/\x1b\[[0-9;]*[a-zA-Z]//g; s/\r//g' /w/typescript2 | grep -v '^\s*$' | tail -25
  echo "--- .env Image-Refs nach Lauf 2"; grep -n 'LANCACHE_IMAGE_REF' /opt/lancache-ng/latest/deploy/prod/.env
fi
echo "--- /opt/lancache-ng"; ls -la /opt/lancache-ng 2>&1
echo "--- Belegung /opt/lancache-ng"; du -sk /opt/lancache-ng 2>&1; df -k /opt/lancache-ng 2>&1 | tail -1
echo "--- .env (Schlüssel)"; cut -d= -f1 /opt/lancache-ng/latest/deploy/prod/.env 2>&1 | tr '\n' ' '; echo
echo "--- docker/systemctl-Log"; grep -v ' info$' /w/docker.log 2>&1
echo "--- geänderte Dateien außerhalb /w, /opt/lancache-ng, /proc, /sys, /dev"
find / -xdev \( -path /proc -o -path /sys -o -path /dev -o -path /w -o -path /opt/lancache-ng \) -prune -o -newer /w/.marke -print | grep -v '^/tmp$'
for f in /tmp/tmp.*; do [[ -e $f ]] || continue; echo "--- Rest $f"; ls -la "$f"; if [[ -f $f ]]; then head -c 600 "$f"; echo; fi; done
