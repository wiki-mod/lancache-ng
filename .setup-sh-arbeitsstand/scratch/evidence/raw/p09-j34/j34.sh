#!/bin/bash
# J-34: Gegenproben alt/neu gegen einen Schein-Primary. V=alt|neu
. /p/p09-u07/kopf2.sh 2>/dev/null
mkdir -p /w/shim3; cp /p/p09-u07/shim2/* /w/shim3/
cat > /w/shim3/curl <<'X'
#!/bin/bash
case " $* " in *192.0.2.9*)
  b=$(cat); [[ ! -f /w/falsch ]] || { echo "PRIMARY abgelehnt" >> /w/reg.log; printf '{}\n401'; exit 0; }
  echo "PRIMARY $(jq -r 'if .preview then "Vorschau" else "REGISTRIERUNG \(.name) \(.address)" end' <<< "$b")" >> /w/reg.log
  jq -cn --arg k "$(cat /w/kanal)" --arg h "$(cat /w/https 2>/dev/null)" --argjson leer "$([[ -f /w/kitkaputt ]] && echo true || echo false)" '{primary_https:$h,image_registry:"ghcr.io",image_prefix:"wiki-mod/lancache-ng",image_channel:$k,image_tag:$k,pdns_api_key:"k1",tsig_name:"t1",zones:(if $leer then [] else ["lan"] end),tsig_secret:"c2VjcmV0",primary:"192.0.2.9",dns_local_reverse_zones:"1"}'; echo 200; exit 0;; esac
exec /p/p09-u07/shim2/curl "$@"
X
cat > /w/shim3/docker <<'X'
#!/bin/bash
# haelt Container in /w/ct: id|dir|running|name
g() { grep "^$1|" /w/ct; }
case "$1" in
  info) [[ ! -f /w/dockeraus ]] || exit 1;;
  ps) [[ -s /w/ct && "$*" == *working_dir=* ]] || exec /p/p09-u07/shim2/docker "$@"
    d=$(grep -oE 'working_dir=[^ ]*' <<< "$*" | cut -d= -f2)
    while IFS='|' read -r i w r n; do [[ "$w" = "$d" ]] || continue; [[ "$*" != *status=running* || "$r" = true ]] || continue; [[ "$*" != *'name=-old$'* || "$n" = *-old ]] || continue; echo "$i|$w"; done < /w/ct; exit 0;;
  inspect) if [[ "$*" == *RestartPolicy* ]] && g "${!#}" >/dev/null; then IFS='|' read -r i w r n <<< "$(g "${!#}")"; echo "always /$n"; exit 0; fi
    if [[ "$*" == *State.Running* ]] && g "${!#}" >/dev/null; then IFS='|' read -r i w r n <<< "$(g "${!#}")"; echo "$r /$n"; exit 0; fi;;
  stop|start) if g "$2" >/dev/null; then echo "CT $1 $(g "$2" | cut -d'|' -f4)" >> /w/docker.log; [[ $1 = stop ]] && z=false || z=true; sed -i "s/^\($2|[^|]*|\)[a-z]*/\1$z/" /w/ct; exit 0; fi;;
  rename) sed -i "s/^\($2|[^|]*|[a-z]*|\).*/\1$3/" /w/ct; exit 0;;
  compose) case " $* " in *" pull "*) for p in /proc/[0-9]*; do tr '\0' ' ' < $p/cmdline 2>/dev/null | grep -q 'geheim[t]oken' && echo "ARGV $(tr '\0' ' ' < $p/cmdline | sed 's/geheimtoken/<TOKEN>/' | cut -c1-110)"; done >> /w/argv.log; tr '\0' '\n' < /proc/self/environ | grep -q geheimtoken && echo "UMGEBUNG von docker enthaelt den Token" >> /w/argv.log;; esac;;
esac
exec /p/p09-u07/shim2/docker "$@"
X
cat > /w/shim3/systemctl <<'X'
#!/bin/bash
[[ "$*" != *docker* ]] || { echo "SYSTEMCTL $*" >> /w/reg.log; [[ "$*" != start* ]] || rm -f /w/dockeraus; exit 0; }
exec /p/p09-u07/shim2/systemctl "$@"
X
chmod 755 /w/shim3/*; export PATH=/w/shim3:$PATH
P=$L/current/deploy/prod
env_() { local f; for f in $L/secondary/.env $L/nightly/deploy/prod/.env; do [[ -f $f ]] && { grep -E "^($1)=" $f | tr '\n' ' '; return; }; done; }
lf() { local n="$1" k="$2"; shift 2; echo "=== $n"; echo "$k" > /w/kanal; : > /w/docker.log; : > /w/reg.log; : > /w/argv.log
  h1=$(git -C $L/nightly rev-parse --short HEAD 2>/dev/null); (cd /w/leer; timeout 100 bash ${SS:-$L/current/setup.sh} secondary "$@") > /w/a.txt 2>&1 < /dev/null; echo "  rc=$?"
  sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /w/a.txt | grep -vE 'names no build|experimental' | grep -E '✗|⚠|unbound|line [0-9]' | cut -c1-330 | head -7
  uniq -c /w/reg.log; grep -E ' (up|down|pull) |^CT ' /w/docker.log | sed 's/^[0-9.]* /    /' | uniq -c; [[ ! -s /w/ct ]] || sed 's/^/    Container /' /w/ct
  h2=$(git -C $L/nightly rev-parse --short HEAD 2>/dev/null); [[ "$h1" = "$h2" ]] && echo "    Code unveraendert" || echo "    Code $h1 -> $h2"; }
neu() { rm -f /w/ct /w/falsch /w/kitkaputt /w/dockeraus /w/https /w/upfail /w/pullfail; touch /w/ct; stack secondary; units; export LANCACHE_IMAGE_CHANNEL=nightly; }
A=(--primary http://192.0.2.9:8080 --name zwei --rotate)
neu; lf "a1 Token als Argument" nightly "${A[@]}" --token geheimtoken; sort -u /w/argv.log
neu; export LANCACHE_SECONDARY_TOKEN=geheimtoken; lf "a2 Token aus der Umgebung" nightly "${A[@]}"; sort -u /w/argv.log; unset LANCACHE_SECONDARY_TOKEN
neu; ip addr add 192.0.2.21/24 dev dummy0; ip addr add 192.0.2.22/24 dev dummy0; echo 192.0.2.8 > /w/https
sed -i 's/^LISTEN_IP=.*/LISTEN_IP=192.0.2.21/' $P/.env; printf 'LISTEN_IP_HTTPS=192.0.2.22\nIP_HTTPS=192.0.2.8\nDNS_UPSTREAM_SERVERS=9.9.9.9\nMEIN_WERT=bleibt\n' >> $P/.env
lf "b1 --rotate ohne Terminal: gespeicherte Adressen und eigene Werte" nightly "${A[@]}" --token t; env_ 'LISTEN_IP|LISTEN_IP_HTTPS|IP_HTTPS|DNS_UPSTREAM_SERVERS|MEIN_WERT'; echo
: > /w/https; lf "b2 danach hat der Primary kein HTTPS mehr" nightly "${A[@]}" --token t; env_ 'LISTEN_IP|LISTEN_IP_HTTPS|IP_HTTPS|MEIN_WERT'; echo
neu; G -C /w/o checkout -q current_dev; echo 3 > /w/o/services/dns/cdn-domains.txt; G -C /w/o commit -qam d2; G -C /w/o checkout -q master
touch /w/falsch /w/dockeraus; lf "c1 falscher Token, Docker steht, neuer Code verfuegbar" nightly "${A[@]}" --token falsch
rm -f /w/falsch /w/dockeraus; touch /w/kitkaputt; lf "c2 Antwort des Primary unvollstaendig" nightly "${A[@]}" --token t; rm -f /w/kitkaputt
touch /w/pullfail; lf "c3 Pull scheitert nach der Registrierung" nightly "${A[@]}" --token t; rm -f /w/pullfail
sed -i 's/^LANCACHE_IMAGE_CHANNEL=.*/&/' $P/.env; lf "c4 Primary faehrt anderen Kanal" latest "${A[@]}" --token t
alt_() { rm -rf $L /etc/systemd/system/* /w/units/* /w/leer/zwei; rm -f /w/ct; mkdir -p $L /w/leer/zwei; printf 'services: {}\n' > /w/leer/zwei/docker-compose.yml; printf 'LISTEN_IP=192.0.2.20\nPRIMARY_URL=http://192.0.2.9:8080\n' > /w/leer/zwei/.env
  printf 'c1|/w/leer/zwei|%s|LanCache-NG-dns\nc2|/w/leer/zwei|false|zwei-hilfe\n' "$1" > /w/ct; cp /v/setup.sh /w/leer/s.sh; export LANCACHE_IMAGE_CHANNEL=latest SS=/w/leer/s.sh; }
alt_ true; printf "DNS_UPSTREAM_SERVERS=9.9.9.9\nEIGEN=\"a b\"\n" >> /w/leer/zwei/.env; printf "DNS_UPSTREAM_SERVERS=1.1.1.1\n" > /w/leer/zwei/.env.local; lf "f1 alter Ordner mit .env.local" latest "${A[@]}" --token t; grep -hE "UPSTREAM|EIGEN" $L/secondary/.env
alt_ true; touch /w/upfail; lf "d1 Altaufbau: dns lief, Hilfscontainer war gestoppt; neuer Start scheitert" latest "${A[@]}" --token t
alt_ false; lf "d2 Altaufbau: vom Betreiber gestoppt; neuer Start scheitert" latest "${A[@]}" --token t
rm -f /w/upfail; alt_ false; sed -i 's/|false|LanCache-NG-dns$/|false|LanCache-NG-dns-old/' /w/ct; touch /w/upfail; lf "d3 frueherer Lauf wurde nach dem Stopp getoetet (dns heisst -old)" latest "${A[@]}" --token t
rm -f /w/upfail; alt_ true; lf "d4 Altaufbau, neuer Start gelingt" latest "${A[@]}" --token t
unset SS; rm -rf $L; neu; mkdir -p /w/x; lf "e1 erneut ausfuehren (1)" nightly "${A[@]}" --token t; lf "e2 erneut ausfuehren (2)" nightly "${A[@]}" --token t
