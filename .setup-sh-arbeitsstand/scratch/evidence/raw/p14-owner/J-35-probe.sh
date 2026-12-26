#!/bin/bash
# J-35, J-52, J-08: ganzes Skript, alt gegen neu
mkdir -p /srv/HEAD /srv/vOLD /shim /x/pipe /x/src /x/sec/deploy/prod /x/pri/deploy/prod
for d in /srv/HEAD /x/src; do cp -r /w/. $d/; done
mkdir -p /srv/vNEW; cp -r /w/. /srv/vNEW/
printf '#!/bin/bash\nread -r -t 2 rest; echo "OLD-SCRIPT-RAN args=[$*] stdin=[${rest:-}]"\n' > /srv/vOLD/setup.sh
mkdir -p /srv/vOLD/.github/yaml; cp /w/.github/yaml/build-manifest.yml /srv/vOLD/.github/yaml/
cp /w/deploy/prod/docker-compose.yml /x/sec/deploy/prod/; cp /w/deploy/prod/docker-compose.yml /x/pri/deploy/prod/
printf 'DNS_REPLICATION_ROLE=secondary\nDNS_SECONDARY_NAME=s1\nLISTEN_IP=192.0.2.9\n' > /x/sec/deploy/prod/.env
printf 'IP_HTTP=192.0.2.8\n' > /x/pri/deploy/prod/.env
cat > /stubcurl <<'X'
#!/bin/bash
url="${@: -1}"; rest="${url#https://raw.githubusercontent.com/wiki-mod/lancache-ng/}"
ref="${rest%%/*}"; path="${rest#*/}"
echo "CURL ref=$ref path=$path" >> /x/log
[[ -f "/srv/$ref/$path" ]] || exit 22
cat "/srv/$ref/$path"
X
cat > /shim/apk <<'X'
#!/bin/bash
echo "APK $*" >> /x/log
[[ "$1" != add ]] || { [[ " $* " != *" curl "* ]] || cp /stubcurl /shim/curl; }
exit 0
X
printf '#!/bin/sh\necho "DOCKER $*" >> /x/log\nexit 1\n' > /shim/docker
chmod -R a+rX /x /srv /shim /stubcurl; chmod a+x /shim/* /stubcurl; rm -f /usr/bin/curl; chmod a+w /x
sum() { find /x/sec /x/pri /etc /var /opt -xdev -type f -printf '%p %s %m\n' 2>/dev/null | sort | sha256sum | cut -c1-12; }
run() { # name curl user dir env -- args
  local name="$1" c="$2" u="$3" dir="$4" envs=() a b out rc; shift 4
  while [[ "$1" != -- ]]; do envs+=("$1"); shift; done; shift
  rm -f /shim/curl /x/log; : > /x/log; chmod a+w /x/log; [[ "$c" = nein ]] || cp /stubcurl /shim/curl
  a=$(sum)
  local cmd="cd $dir && env PATH=/shim:\$PATH ${envs[*]} timeout 15 bash -s -- $* < /x/src/setup.sh"
  [[ "$dir" != /x/src ]] || cmd="cd $dir && env PATH=/shim:\$PATH ${envs[*]} timeout 15 bash ./setup.sh $* < /dev/null"
  if [[ "$u" = root ]]; then out=$(bash -c "$cmd" 2>&1); rc=$?; else out=$(su -s /bin/bash nobody -c "$cmd" 2>&1); rc=$?; fi
  b=$(sum)
  printf '== %s rc=%s %s\n' "$name" "$rc" "$([[ $a = "$b" ]] && echo unverändert || echo GEÄNDERT)"
  printf '%s\n' "$out" | grep -m4 'Usage\|update \[install-dir\]\|✗\|OLD-SCRIPT\|nknown\|curl:\|command not found' | cut -c1-200 | sed 's/^/   /'
  sort /x/log | uniq -c | head -5 | cut -c1-110 | sed 's/^/   LOG/'
}
P=/x/pipe Q=/x/src
run "a1 Pipe, kein Befehl, ohne curl" nein nobody $P --
run "a2 Pipe, help, curl da" ja nobody $P -- help
run "a3 Checkout, kein Befehl" nein nobody $Q --
run "b1 Ref vOLD, install-requirements" ja root $P LANCACHE_SETUP_GIT_REF=vOLD -- install-requirements
run "b2 Ref nicht abrufbar" ja root $P LANCACHE_SETUP_GIT_REF=vMISSING -- install-requirements
run "b3 Ref vOLD, Checkout" ja root $Q LANCACHE_SETUP_GIT_REF=vOLD -- update --help
run "b4 Ref vNEW, keine Schleife" ja root $P LANCACHE_SETUP_GIT_REF=vNEW -- update --help
run "b5 ohne Ref" ja root $P -- update --help
run "c1 ohne curl, root, install-requirements" nein root $P -- install-requirements
run "c2 ohne curl, nobody, update --help" nein nobody $P -- update --help
for c in install install-requirements "update /x/pri" "auto-update /x/pri" "backup --config /x/pri" "restore /x/none.tar" "secondary --name s1" "update-ip /x/pri" "configure-upstream-dns /x/pri" "reset-to-last-known-good-config kea /x/pri" "reset-sign-in /x/pri" "converge-reconcile /x/pri" "converge-tick /x/pri" "openrc-loop --x"; do run "d nobody: $c" ja nobody $Q -- $c; done
for c in "update --help" "install --help" "update-ip help" "secondary --help" "secondary -h" "secondary --name s1 --help" "backup --help" "restore --help" list-prompts "debug /x/pri" "compose /x/pri ps" gibtsnicht "gibtsnicht --help"; do run "e nobody: $c" ja nobody $Q -- $c; done
for c in update auto-update update-ip configure-upstream-dns reset-sign-in "reset-to-last-known-good-config kea"; do run "f root, Secondary: $c" ja root $Q -- $c /x/sec/deploy/prod; done
