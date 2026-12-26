# Probe J-50: Werte aus config/prod und alter UI-Datei. $1 = alt|neu
. /funktionen.sh /w/setup.sh
P=/i/deploy/prod; V=/v; C=/i/config/prod
command_available() { [[ $1 = docker ]] || command -v "$1" >/dev/null; }; compose_config_value() { echo ui-data; }; docker_volume_exists() { :; }; volume_dir() { echo $V; }; volume_file() { [ ! -e $V/$2 ] || cat $V/$2; }
N=$(prod_env_default UI_SETTINGS_FILE_RETIRED); N=${N##*/}
z() { rm -rf /i $V; mkdir -p $P $C $V; touch $P/docker-compose.yml; echo IP_HTTP=192.0.2.5 > $P/.env; echo "== $1"; }
k() { ( adopt_moved_config_prod_keys $P $P/.env "$1" ) 2>&1 | cut -c1-210; }
m() { ( merge_retired_ui_settings $P $P/.env "$1" ) 2>&1 | cut -c1-230; echo "   markiert: $([ -e $V/$N.merged ] && echo ja || echo nein)"; }
z "config/prod gut"; printf 'CACHE_MEM_MB="256"\nCACHE_MIN_FREE=5g # Notiz\n' > $C/proxy.local.env; k copy; sort $P/.env; k drop; ls $C 2>&1
z "config/prod mit Dollar"; echo 'CACHE_MIN_FREE=${X}5g' > $C/proxy.local.env; k copy; cat $P/.env
z "IP gleich, in Anführungszeichen"; echo 'PROXY_IP="192.0.2.5"' > $C/dns-standard.local.env; k copy; echo "rc-Meldung oben leer = gut"
z "IP anders"; echo 'PROXY_IP=192.0.2.6' > $C/dns-standard.local.env; k copy
z "alte UI gut"; printf 'UI_LANGUAGE=de\nUI_USER=max\n' > $V/$N; m merge; sort $P/.env; m retire; m merge
z "alte UI mit Zeichen"; printf 'UI_LANGUAGE=de\nDHCP_DOMAIN=a#b\n' > $V/$N; m merge
