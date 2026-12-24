. /p/lib.sh; net
for v in alt neu; do echo "######## $v"; lab_new $v
echo "-- Sperre der .env bleibt belegt: bleibt die Kopie?"
f 'begin_stack_change x settings_exit; _ENV_LOCK_WAIT=1; SETTINGS_FILE=/w/sf; echo neu > /w/sf; work_path SETTINGS_COPY /w/sf.before.XXXXXX; echo alt > $SETTINGS_COPY; SETTINGS_COMPLETE=0; exec 9>>/w/sf.lock; flock 9; exit 3' 2>&1 | sed 's/before\.[A-Za-z0-9]*/before.X/g'; echo "Kopien: $(ls /w | grep -c before)"; rm -f /w/sf*
echo "-- UI_BIND_IP a: Kopie in .env, IP_HTTP in .env.local anders"
{ env_std | grep -v '^UI_BIND_IP'; } > $D/.env; A=$(sed -n 's/^IP_HTTP=//p' $D/.env); echo "UI_BIND_IP=$A" >> $D/.env; echo 'IP_HTTP=192.0.2.21' > $D/.env.local; mig | tail -2; echo "UI_BIND_IP-Zeilen: $(grep -c UI_BIND_IP $D/.env)"
echo "-- UI_BIND_IP b: eigener Wert gleich dem aus .env.local"
{ env_std | grep -v '^UI_BIND_IP'; echo UI_BIND_IP=192.0.2.21; } > $D/.env; mig | tail -2; echo "UI_BIND_IP-Zeilen: $(grep -c UI_BIND_IP $D/.env)"; rm $D/.env.local; done
