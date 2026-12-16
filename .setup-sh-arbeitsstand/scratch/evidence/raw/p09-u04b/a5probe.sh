#!/bin/bash
# A-5 Proben (J-08, J-52); $1 = setup.sh unter Test
S="$1"
mkdir -p /srv/HEAD/.github/yaml /srv/HEAD/deploy/prod /srv/vOLD/.github/yaml /srv/vNEW/.github/yaml /srv/vNEW/deploy/prod /shim /w/pipe /w/src/.github/yaml /w/src/deploy/prod
for d in /srv/HEAD /srv/vNEW /w/src; do cp /p/sot.yml $d/.github/yaml/build-manifest.yml; cp /p/prod-compose.yml $d/deploy/prod/docker-compose.yml; cp "$S" $d/setup.sh; done
cp /q/sot-v040.yml /srv/vOLD/.github/yaml/build-manifest.yml
cat > /srv/vOLD/setup.sh <<'X'
#!/bin/bash
echo "OLD-SCRIPT-RAN args=[$*] ref=${LANCACHE_SETUP_GIT_REF:-} guard=${LANCACHE_SETUP_BOOTSTRAP_REF:-}"
X
cat > /stubcurl <<'X'
#!/bin/bash
url="${@: -1}"; rest="${url#https://raw.githubusercontent.com/wiki-mod/lancache-ng/}"
ref="${rest%%/*}"; path="${rest#*/}"
echo "CURL ref=$ref path=$path" >> /w/log
[[ -f "/srv/$ref/$path" ]] || exit 22
cat "/srv/$ref/$path"
X
cat > /shim/apk <<'X'
#!/bin/bash
echo "APK $*" >> /w/log
[[ "$1" != add ]] || { [[ " $* " != *" curl "* ]] || cp /stubcurl /shim/curl; }
exit 0
X
chmod -R a+rX /w /srv /shim /stubcurl; chmod a+x /shim/apk /stubcurl
rm -f /usr/bin/curl
chmod a+w /w
run() { # name curl(ja/nein) user dir env... -- args
  local name="$1" withcurl="$2" user="$3" dir="$4"; shift 4
  local envs=(); while [[ "$1" != -- ]]; do envs+=("$1"); shift; done; shift
  rm -f /shim/curl /w/log; touch /w/log; chmod a+w /w/log
  [[ "$withcurl" = nein ]] || cp /stubcurl /shim/curl
  local cmd="cd $dir && env PATH=/shim:\$PATH ${envs[*]} timeout 20 bash -s -- $* < /w/src/setup.sh"
  if [[ "$user" = root ]]; then out=$(bash -c "$cmd" 2>&1); rc=$?; else out=$(su -s /bin/bash nobody -c "$cmd" 2>&1); rc=$?; fi
  echo "== $name  rc=$rc"
  printf '%s\n' "$out" | grep -v '^$' | grep -m6 'Usage\|Default dir\|✗\|▶\|OLD-SCRIPT\|curl\|LanCache-NG setup' | cut -c1-170 | sed 's/^/   /'
  sed 's/^/   LOG /' /w/log
}
run "a1 kein Befehl, curl da, kein Checkout" ja root /w/pipe -- 
run "a2 kein Befehl, ohne curl, kein Checkout" nein root /w/pipe -- 
run "a3 kein Befehl, Checkout" nein root /w/src -- 
run "b1 Ref vOLD, install-requirements, curl da" ja root /w/pipe LANCACHE_SETUP_GIT_REF=vOLD -- install-requirements
run "b2 Ref vMISSING, install-requirements" ja root /w/pipe LANCACHE_SETUP_GIT_REF=vMISSING -- install-requirements
run "b3 Ref vOLD, Checkout vorhanden, update --help" ja root /w/src LANCACHE_SETUP_GIT_REF=vOLD -- update --help
run "b4 Ref vNEW (gleiches Skript), update --help" ja root /w/pipe LANCACHE_SETUP_GIT_REF=vNEW -- update --help
run "c1 ohne curl, root, update --help (apk-Stub)" nein root /w/pipe -- update --help
run "c4 ohne curl, root, install-requirements (apk-Stub)" nein root /w/pipe -- install-requirements
run "c2 ohne curl, nobody, update --help" nein nobody /w/pipe -- update --help
run "c3 ohne curl, nobody, install" nein nobody /w/pipe -- install
run "e1 help, root, ohne curl, kein Checkout" nein root /w/pipe -- help
run "e2 help, nobody, ohne curl, kein Checkout" nein nobody /w/pipe -- help
run "e3 -h, nobody, ohne curl, kein Checkout" nein nobody /w/pipe -- -h
run "e4 help --help, nobody, Checkout" nein nobody /w/src -- help --help
run "e5 debug, root, ohne curl, kein Checkout (apk-Stub)" nein root /w/pipe -- debug /w/pri
run "e6 list-prompts, root, ohne curl, kein Checkout" nein root /w/pipe -- list-prompts
run "e7 gibtsnicht, nobody, Checkout" nein nobody /w/src -- gibtsnicht
run "d1 backup --help als nobody, Checkout" nein nobody /w/src -- backup --help
run "d2 openrc-loop --help als nobody, Checkout" nein nobody /w/src -- openrc-loop --help
