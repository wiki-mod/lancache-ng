#!/bin/bash
# C-3: Update innerhalb eines Kanals; Z = Zielcode (setup.sh im neuen Commit)
. /p/p09-u07/kopf2.sh
mkdir -p /w/shim3; cat > /w/shim3/docker <<'X'
#!/bin/bash
case " $* " in *" pull "*|*" up "*|*" stop "*) case " $* " in *" pull "*) w=pull;; *" up "*) w=up;; *) w=stop;; esac
  f=$(sed -n 's/.* -f \([^ ]*\) .*/\1/p' <<< " $* "); echo "$w aus $(dirname "$f" | sed 's|/opt/lancache-ng/||'): Vorlage im laufenden Ordner=$(cat /opt/lancache-ng/nightly/services/ui/nginx/keep)" >> /w/ablauf
  if [[ $w = pull && -e /w/pullstop && "$f" == *"$(cat /w/pullstop)"* ]]; then touch /w/drin; sleep 3; fi
  if [[ $w = pull && -e /w/uischreibt ]]; then echo UI_NEU=1 >> /opt/lancache-ng/nightly/deploy/prod/.env; rm /w/uischreibt; fi;; esac
exec /p/p09-u07/shim2/docker "$@"
X
chmod 755 /w/shim3/docker; export PATH=/w/shim3:$PATH
S=$L/current/setup.sh; N=$L/nightly
c() { local name="$1" sigt="${2:-}" pid; : > /w/ablauf; echo "=== $name"; h=$(G -C $N rev-parse --short HEAD); e=$(sha256sum < $N/deploy/prod/.env); rm -f /w/drin
  set -m; bash $S update > /w/a.txt 2>&1 < /dev/null & pid=$!; set +m
  [[ -z "$sigt" ]] || { for i in $(seq 900); do [[ -e /w/drin ]] && break; sleep 0.1; done; rm -f /w/pullstop; kill -s $sigt -- -$pid; }
  wait $pid; echo "  rc=$?"; sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /w/a.txt | grep -E '✗|Preparing|Stack updated|moved|rolled|Returned' | cut -c1-190 | head -7; uniq -c /w/ablauf
  echo "  Code $h -> $(G -C $N rev-parse --short HEAD) ($(G -C $N symbolic-ref --short HEAD)); .env $([[ "$e" = "$(sha256sum < $N/deploy/prod/.env)" ]] && echo gleich || echo geaendert); UI_NEU=$(grep -c UI_NEU $N/deploy/prod/.env); .new: $(ls -d $N.new 2>/dev/null || echo weg); Worktrees: $(G -C $N worktree list | wc -l); $(tm | sed 's/;.*//')"; }
vor() { (cd /w/o; G checkout -q current_dev; G reset -q --hard d1tag; G checkout -q master); stack primary; units; (cd /w/o; G checkout -q current_dev; echo neu > services/ui/nginx/keep; cp "$1" setup.sh; chmod 755 setup.sh; G commit -qam d2; G checkout -q master); }
G -C /w/o tag d1tag current_dev
vor /v/setup.sh; echo '# x' >> /dev/null; c "m1 Update im Kanal, alles gut"
c "m1b danach noch einmal"
vor /v/setup.sh; touch /w/pullfail; c "m2 Pull scheitert"; rm -f /w/pullfail
vor /v/setup.sh; touch /w/pullstop; c "m3 TERM beim Pull" TERM; rm -f /w/pullstop
vor /v/setup.sh; mkdir -p $N.new/alt; c "m4 Rest eines abgebrochenen Laufs"
vor /v/setup.sh; touch /w/uischreibt; c "m5 UI schreibt waehrend des Pulls in die .env"
vor /v/setup.sh; echo HTTPS_ENABLED=1 >> $N/deploy/prod/.env; c "m6 Einstellungen passen nicht"
vor /p/p09-c3/alt/setup.sh; c "m7 Zielcode ohne die neue Funktion"
vor /v/setup.sh; touch /w/krank; c "m8 Start nicht gesund"; rm -f /w/krank
vor /v/setup.sh; echo nightly/ > /w/pullstop; c "m9 TERM beim zweiten Pull, nach dem Tausch" TERM; rm -f /w/pullstop
stack primary; units; (cd /w/o; G checkout -q master); echo nightly/ > /w/pullstop; echo CACHE_MAX_GB=5 >> $N/deploy/prod/.env; c "m10 Code bleibt, TERM beim Pull" TERM; rm -f /w/pullstop
stack primary; units; touch /w/pullfail; c "m11 Code bleibt, Pull scheitert"; rm -f /w/pullfail
