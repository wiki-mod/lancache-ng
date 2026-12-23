. /p/lib.sh; F=$1
neu() { lab_new $F; env_std | grep -v "^${2:-NIX}" > $D/.env; printf "$1" >> $D/.env; }
z() { grep -E "^($1)=" $D/.env || echo "   (keiner von $1)"; }
if [[ ${2:-1} = 1 ]]; then
echo "=== J-49: alter Ort /srv/lancache/kea"
for fall in fehlt leer daten versteckt link; do neu "" ; case $fall in leer) mkdir -p /srv/lancache/kea;; daten) mkdir -p /srv/lancache/kea; echo x > /srv/lancache/kea/l;; versteckt) mkdir -p /srv/lancache/kea; echo x > /srv/lancache/kea/.l;; link) mkdir -p /srv/lancache /q/k; echo x > /q/k/l; ln -sfn /q/k /srv/lancache/kea;; esac
 echo "-- $fall"; mig; z KEA_DATA_DIR; done
echo "-- Wurzel ohne LANCACHE_STATE_DIR: leer / daten"; for fall in leer daten; do neu "" LANCACHE_STATE_DIR; mkdir -p /srv/lancache/kea; [[ $fall = leer ]] || echo x > /srv/lancache/kea/l; mig; z LANCACHE_STATE_DIR; done
echo "=== J-28: PDNS_DIR"
W=/opt/lancache-ng
for fall in gesetzt-flach-leer gesetzt-flach-daten gesetzt-rolle gesetzt-rolle-flachdaten gesetzt-fremd nicht-gesetzt nicht-gesetzt-flachdaten kaputt; do case $fall in gesetzt-flach*) neu "PDNS_DIR=$W/pdns\n";; gesetzt-rolle*) neu "PDNS_DIR=$W/pdns/primary\n";; gesetzt-fremd) neu "PDNS_DIR=/data/pdns\n";; kaputt) neu "PDNS_DIR=50\n";; *) neu "";; esac
 case $fall in *-leer) rm -r $W/pdns; mkdir $W/pdns;; *daten) rm -r $W/pdns; mkdir $W/pdns; echo z > $W/pdns/pdns.sqlite3;; esac
 echo "-- $fall"; echo "   vorher:  $(pfade | grep ^PDNS_DIR)"; mig; echo "   nachher: $(pfade | grep ^PDNS_DIR)"; z PDNS_DIR; done
fi
if [[ ${2:-2} = 2 ]]; then
echo "=== A-7"
for g in 2g 2048m 2097152k 500m 2049m 0 abc; do neu "CACHE_MAX_SIZE=$g\n"; echo "-- $g"; mig; z 'CACHE_MAX_(GB|SIZE)'; done
echo "-- 500m und CACHE_MAX_GB=7"; neu "CACHE_MAX_SIZE=500m\nCACHE_MAX_GB=7\n"; mig; z 'CACHE_MAX_(GB|SIZE)'
echo "=== J-50"
alt() { mkdir -p /opt/lancache-ng/nightly/config/prod; printf "$1" > /opt/lancache-ng/nightly/config/prod/proxy.local.env; printf 'NTP_UPSTREAM_SERVERS=ptb.example\n' > /opt/lancache-ng/nightly/config/prod/ntp.local.env; }
for w in 'CACHE_MEM_MB=700\nCACHE_MAX_SIZE=500m\n' "CACHE_MEM_MB=700\nCACHE_VALID_HIT='a\$b'\n" 'CACHE_MEM_MB=700\nCACHE_VALID_HIT="offen\n'; do neu ""; alt "$w"; echo "-- $(printf "$w" | tr '\n' ' ')"; mig; z 'CACHE_MEM_MB|CACHE_VALID_HIT|NTP_UPSTREAM_SERVERS|CACHE_MAX_SIZE|CACHE_MAX_GB'; (cd /opt/lancache-ng/nightly; ls config/prod 2>/dev/null | tr '\n' ' '; echo); done
echo "=== J-30"
for u in "" "UI_BIND_IP=192.0.2.20\n" "UI_BIND_IP=127.0.0.1\n" "UI_BIND_IP=\n" "DHCP_PROXY_CUSTOM_OPTIONS=x\n"; do neu "$u"; cfg | sed "/KEA_CTRL_TOKEN/d" > /w/c1; mig; cfg | sed "/KEA_CTRL_TOKEN/d" > /w/c2; echo "-- [${u%\\n}] ui: $(grep -A1 'mode: ingress' /w/c2 | grep host_ip | sort | uniq -c | tr '\n' ' ')"; z 'UI_BIND_IP|DHCP_PROXY_CUSTOM_OPTIONS'; diff /w/c1 /w/c2 > /w/d && echo "   Compose vorher = nachher" || { echo "   Compose-Unterschied:"; head -8 /w/d; }; done
echo "=== J-06/J-05 im Update: Schluessel, die die Migration ergaenzt"; neu "" DHCP_MODE; schl $D/.env > /w/a; mig; schl $D/.env | diff /w/a - | grep '^[-+][A-Z]'
fi
if [[ ${2:-3} = 3 ]]; then
echo "=== J-27: debug auf v0.4.0-Layout"; neu ""; mv $D/.env $D/.env.local; b() { (cd /opt/lancache-ng; find . -path ./nightly/.git -prune -o -type f ! -name probe.sh -exec sha256sum {} + | sort -k2); }; b > /w/a; ZEILEN=2; s debug $D > /w/dbg; head -1 /w/dbg; b | diff /w/a - && echo "   Dateibaum gleich"
echo "=== J-27/J-29: Befehle mit .env und .env.local"
for c in "debug $D" "backup $D" "create-logs-for-issue $D" "auto-update $D" "update $D" "compose $D ps"; do neu ""; printf 'LOG_QUERIES=1\nIP_SSL=192.0.2.30\n' > $D/.env.local; h=$(sha256sum < $D/.env.local); s $c > /w/x; echo "-- ${c%% *}: $(head -1 /w/x) .env.local gleich: $([[ $(sha256sum < $D/.env.local) = "$h" ]] && echo ja || echo NEIN)"; done
neu ""; printf 'IP_SSL=192.0.2.30\n' > $D/.env.local; h=$(sha256sum < $D/.env.local); echo "-- Migration:"; mig; echo "   .env.local gleich: $([[ $(sha256sum < $D/.env.local) = "$h" ]] && echo ja || echo NEIN)"
echo "-- Schreiber auf v0.4.0-Layout: Migration"; neu ""; mv $D/.env $D/.env.local; mig; ls -A $D | tr '\n' ' '; echo
echo "=== J-48"
for stelle in require_separate_lan_ips merge_retired_ui_settings legacy_repo_root set_compose_profiles lancache_sot_value; do
 neu "SSL_ENABLED=0\nCACHE_DIR_STANDARD=/data/c\nLOGGING_ENABLED=1\nEIGENER=alt\n" HTTPS_ENABLED; f 'e='"$D"'/.env; env_file_parse $e; for k in $(env_file_keys $e); do echo "$k=$(get_env_var $k $e last only)"; done | sort' > /w/a
 echo "-- Abbruch in $stelle, dabei aendert jemand EIGENER"
 f 'n=0; eval "echt_$(declare -f '$stelle')"; '$stelle'() { [[ "$*" != *compose_keys* && "$*" != *quickstart* ]] || { echt_'$stelle' "$@"; return; }; [[ -z "${_ENV_CHANGED_IN-x}${migrate_target:-}" ]] || true; if [[ -n "${migrate_target:-}" && ( '$stelle' != lancache_sot_value || "$*" = *setup_required* ) ]]; then cp '$D'/.env /w/mitte; sed -i s/^EIGENER=alt/EIGENER=neu/ '$D'/.env; die "Probe-Abbruch"; fi; echt_'$stelle' "$@"; }; migrate_env_for_update '$D' 1' > /w/m.txt; echo "   rc=$? $(grep -E 'Probe-Abb|Restored|Put the|Could not' /w/m.txt | tr '\n' ' ')"
 f 'e='"$D"'/.env; for k in $(env_file_keys $e); do echo "$k=$(get_env_var $k $e last only)"; done | sort' > /w/b; diff /w/a /w/b | grep '^[-+][A-Z]' | sed 's/^/   /'; ls -A $D | grep before && echo "   Schnappschuss liegt noch da"
done
fi
