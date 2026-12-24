#!/bin/bash
# Fehlereinspeisung für install, update, secondary: eine Fassung je Container (V=neu, A=B=/v/setup.sh)
# $1 = Fall, $2 = MAX je Werkzeug; Ausgabe: Fall Werkzeug N rc treffer | letzte Fehlerzeile
. /p/p09-u07/kopf2.sh
FALL=$1 MAX=$2 I=/einsp; mkdir -p $I/bin $I/n /w/shim3
T="awk sed cut sort tr date realpath readlink dirname basename cat mktemp stat find grep head tail wc cp mv rm mkdir chmod chown install sleep id docker tar jq git flock sha256sum cmp ln touch gzip curl systemctl ip dig"
cat > /w/shim3/curl <<'X'
#!/bin/bash
case " $* " in *192.0.2.9*) printf '{"primary_https":"","image_registry":"ghcr.io","image_prefix":"wiki-mod/lancache-ng","image_channel":"nightly","image_tag":"nightly","pdns_api_key":"k1","tsig_name":"t1","zones":["lan"],"tsig_secret":"c2VjcmV0","primary":"192.0.2.9","dns_local_reverse_zones":"1"}\n200'; exit 0;; esac
exec /p/p09-u07/shim2/curl "$@"
X
chmod 755 /w/shim3/curl; REAL=/w/shim3:$PATH
for t in $T; do p=$(PATH=$REAL command -v "$t") || continue; cat > $I/bin/$t <<X
#!/bin/bash
if [[ -e $I/an ]]; then
  exec {f}>>$I/sperre; /usr/bin/flock \$f; n=\$(( \$(<$I/n/$t) + 1 )); echo \$n > $I/n/$t; exec {f}>&-
  if [[ "\$(<$I/ziel)" = "$t \$n" ]]; then mapfile -d '' -t c < /proc/\$PPID/cmdline; echo "$t \$n: \${*:0:9} | von: \${c[*]:0:4}" >> $I/treffer; echo "$t: eingespeister Fehler" >&2; exit 97; fi
fi
PATH=$REAL exec $p "\$@"
X
chmod 755 $I/bin/$t; done
grund() { rm -f $I/an; case $FALL in
  install) rm -rf $L /etc/systemd/system/* /w/units/* /var/backups/lancache-ng /run/lancache-ng; mkdir -p $L /w/units;;
  update) stack primary; units; rm -rf /run/lancache-ng; G -C $L/nightly checkout -q HEAD~0;;
  secondary) stack secondary; units; rm -rf /run/lancache-ng;;
 esac; ip addr del 192.0.2.21/24 dev dummy0 2>/dev/null; }
lauf1() { local t C; grund; for t in $T; do echo 0 > $I/n/$t; done; echo "$1" > $I/ziel; rm -f $I/treffer; : > /w/docker.log; : > /w/git.log
  case $FALL in install) C="$PIPE install latest";; update) C="bash $L/current/setup.sh update $L/current/deploy/prod";;
   secondary) C="LANCACHE_IMAGE_CHANNEL=nightly bash $L/current/setup.sh secondary --primary http://192.0.2.9:8080 --token t --name zwei --listen-ip 192.0.2.20 --rotate";; esac
  : > $I/an
  if [[ $FALL = secondary ]]; then PATH=$I/bin:$REAL timeout -k 5 100 bash -c "$C" < /dev/null > /w/ts 2>&1; RC=$?
  else (for i in $(seq 150); do sleep 0.3; printf '\n'; done) | PATH=$I/bin:$REAL timeout -k 5 150 script -qfec "sh -c '$C'" /w/ts > /dev/null 2>&1; RC=$?
    grep -q 'COMMAND_EXIT_CODE=' /w/ts && RC=$(sed -n 's/.*COMMAND_EXIT_CODE="\([0-9]*\)".*/\1/p' /w/ts | tail -1); fi
  rm -f $I/an; }
if [[ -n "${ZIEL:-}" ]]; then # eine Stelle, ganze Ausgabe
  lauf1 "$ZIEL"; echo "$FALL $ZIEL rc=$RC"; [[ ! -e $I/treffer ]] || sed 's/^/TREFFER /' $I/treffer; sed 's/\x1b\[[0-9;]*[a-zA-Z]//g; s/\r//g' /w/ts | grep -v '^\s*$'; exit; fi
lauf1 x; echo "# $FALL ohne Fehler rc=$RC"; [[ $RC = 0 ]] || sed 's/\x1b\[[0-9;]*[a-zA-Z]//g; s/\r//g' /w/ts | grep -v '^\s*$' | tail -12
declare -A M; for t in $T; do M[$t]=$(<$I/n/$t); done
[[ $MAX = 0 ]] && { for t in $T; do echo "$t ${M[$t]}"; done; exit; }
for t in $T; do vor=0; for (( j = 1; j <= MAX; j++ )); do
  # MAX Stellen gleichmäßig über alle Aufrufe des Werkzeugs
  k=$(( M[$t] <= MAX ? j : 1 + (j - 1) * (M[$t] - 1) / (MAX - 1) )); (( k > vor && k <= M[$t] )) || continue; vor=$k
  lauf1 "$t $k"; h=-; [[ -e $I/treffer ]] && h=ja
  z=$(sed 's/\x1b\[[0-9;]*[a-zA-Z]//g; s/\r//g' /w/ts | grep -E '✗|⚠' | tail -1 | cut -c1-120); echo "$FALL $t $k rc=$RC $h | $z"; done; done; echo "# FERTIG $FALL"
