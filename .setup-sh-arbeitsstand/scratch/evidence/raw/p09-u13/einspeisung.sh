#!/bin/bash
# Systematische Fehlereinspeisung: $1 = Fall; je Werkzeug scheitert der N-te Aufruf (Exit 97), alte und neue Fassung.
# Umgebung: /p/alt und /p/neu tragen setup.sh. Ausgabe je Einspeisung: Fall Werkzeug N rc_alt rc_neu treffer
. /p/lib.sh; net
T="awk sed cut sort tr date realpath readlink dirname basename cat mktemp stat find grep head tail wc cp mv rm mkdir chmod chown install sleep uname id docker tar jq git flock sha256sum cmp ln touch zstd xz gzip"
I=/einsp; mkdir -p $I/bin; REAL=$PATH
for t in $T; do p=$(command -v "$t") || continue; [[ $p = /* ]] || continue
cat > $I/bin/$t <<X
#!/bin/bash
if [[ -e $I/an ]]; then
  exec {f}>>$I/sperre; /usr/bin/flock \$f; n=\$(( \$(<$I/n/$t) + 1 )); echo \$n > $I/n/$t; exec {f}>&-
  if [[ "\$(<$I/ziel)" = "$t \$n" ]]; then echo "EINGESPEIST $t \$n" >> $I/treffer; echo "$t: eingespeister Fehler" >&2; exit 97; fi
fi
PATH=$REAL exec $p "\$@"
X
chmod 755 $I/bin/$t; done
mkdir -p $I/n
lauf() { # Fassung Ziel -> RC
  local t v=$1; rm -rf /opt/lancache-ng /srv/lancache /w /var/backups/lancache-ng /run/lancache-ng /tmp/*; cp -a /lab-$v/opt /opt/lancache-ng; cp -a /lab-$v/w /w
  for t in $T; do echo 0 > $I/n/$t; done; echo "$2" > $I/ziel; rm -f $I/treffer; : > $I/an
  case $FALL in
    backup) C=(backup $D);; hilfe) C=(help);; hilfe2) C=(restore --help);; logs) C=(create-logs-for-issue $D);; debug) C=(debug $D);;
    tick) C=(converge-tick $D);; umzug) C=(install-requirements);; compose) C=(compose $D config);; restore) C=(restore "$(ls /w/arch/*.tar.*)" $D);;
  esac
  cd /opt/lancache-ng/nightly || exit
  if [[ $FALL = umzug ]]; then sed 's/^        cmd_install_requirements; exit 0 ;;/        migrate_env_for_update '"${D//\//\\/}"' 1; exit $? ;;/' setup.sh > probe.sh; S=probe.sh; else S=setup.sh; fi
  PATH=$I/bin:$PATH timeout -k 5 60 bash $S "${C[@]}" </dev/null > /w/aus.txt 2>&1; RC=$?; rm -f $I/an
}
for v in alt neu; do lab_new $v; env_std > $D/.env; touch /w/running; mkdir /lab-$v; if [[ $1 = restore ]]; then bash /opt/lancache-ng/nightly/setup.sh backup $D </dev/null > /w/b.txt 2>&1 || tail -3 /w/b.txt; mkdir /w/arch; mv /var/backups/lancache-ng/*.tar.* /w/arch/; echo X=1 >> $D/.env; rm -f /w/running; fi; cp -a /opt/lancache-ng /lab-$v/opt; cp -a /w /lab-$v/w; done
FALL=$1
lauf alt x; echo "# $FALL ohne Fehler: alt rc=$RC"; lauf neu x; echo "# $FALL ohne Fehler: neu rc=$RC"
[[ $RC = 0 ]] || tail -5 /w/aus.txt
declare -A M; for t in $T; do M[$t]=$(<$I/n/$t); done
for t in $T; do for (( k = 1; k <= M[$t] && k <= ${MAX:-25}; k++ )); do
  lauf alt "$t $k"; a=$RC; lauf neu "$t $k"; b=$RC; h=-; [[ -e $I/treffer ]] && h=ja
  z=$(sed 's/\x1b\[[0-9;]*m//g' /w/aus.txt | grep -v '^\s*$' | tail -1 | cut -c1-90); echo "$FALL $t $k alt=$a neu=$b $h | $z"
done; done; echo "# FERTIG $FALL"
