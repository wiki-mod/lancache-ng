# Probe C006 (E-0080): Baseline-Funktionen unverändert (kopf.sh = head -n 10358 baseline), Produktzeilen per sed aus der Baseline
# ausgeschnitten und mit eval ausgeführt (keine Abschrift). debian:trixie, --network none, set -euo pipefail aus setup.sh Zeile 18.
W=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0078-sotprobe/cur
cmp <(head -n 10358 "$W/setup.sh") "$W/kopf.sh" && echo "kopf.sh = head -n 10358 baseline"
docker run --rm --network none -v "$W:/r:ro" debian:trixie bash -c '
cd /r; set -- help; source ./kopf.sh >/dev/null 2>&1 || { echo "[kopf rc=$?]"; exit 1; }
echo "Optionen: $-  pipefail=$(set -o | awk "/pipefail/{print \$2}")"
loop=$(sed -n 5533,5544p /r/setup.sh)
inst_ntp=$(sed -n 10892,10893p /r/setup.sh)
inst_sys=$(sed -n 11209,11210p /r/setup.sh)
mk() { rm -rf /opt/t /srv/st; mkdir -p /opt/t/deploy/prod /srv/st; printf "%s\n" "LANCACHE_STATE_DIR=/srv/st" "$@" > /opt/t/deploy/prod/.env; }
zeige() { echo "  .env:"; sed "s/^/    /" /opt/t/deploy/prod/.env; for k in "$@"; do printf "  owner %s -> %s\n" "$k" "$(prod_state_dir_for_key "$k" /opt/t/deploy/prod/.env)"; done; }
lauf() { ( env_file=/opt/t/deploy/prod/.env; state_dir=/srv/st; eval "$loop" ); echo "  [Schleife 5533-5544 rc=$?]"; }

echo; echo "=== A1 PDNS_DIR=/srv/st/pdns (flach), Verzeichnis fehlt"
mk PDNS_DIR=/srv/st/pdns; zeige PDNS_DIR; lauf; zeige PDNS_DIR
echo; echo "=== A2 PDNS_DIR=/srv/st/pdns (flach), Verzeichnis mit Daten"
mk PDNS_DIR=/srv/st/pdns; mkdir -p /srv/st/pdns; : > /srv/st/pdns/zone.db; lauf; zeige PDNS_DIR
echo; echo "=== A3 PDNS_DIR=/srv/st/pdns/primary (gleich Owner-Standard)"
mk PDNS_DIR=/srv/st/pdns/primary; lauf; zeige PDNS_DIR
echo; echo "=== A4 Gegenprobe KEA_DATA_DIR=/srv/st/kea (keine Rollen-Taste)"
mk KEA_DATA_DIR=/srv/st/kea NTP_DATA_DIR=/srv/st/ntp; zeige KEA_DATA_DIR NTP_DATA_DIR; lauf; zeige KEA_DATA_DIR NTP_DATA_DIR

echo; echo "=== B Install 10892-10893 gegen Owner (NTP)"
( LANCACHE_STATE_DIR=/srv/st; eval "$inst_ntp"; echo "  install NTP_DATA_DIR=$NTP_DATA_DIR"; echo "  owner   NTP_DATA_DIR=$(prod_state_dir_for_key NTP_DATA_DIR "" /srv/st)" )

echo; echo "=== C Install 11209-11210 (Syslog) mit und ohne SYSLOG_NG_LOG_DIR in der Prozessumgebung"
mk
( LANCACHE_STATE_DIR=/srv/st; unset SYSLOG_NG_LOG_DIR; eval "$inst_sys"; echo "  ohne Umgebung: install=$syslog_ng_log_dir owner=$(prod_state_dir_for_key SYSLOG_NG_LOG_DIR /opt/t/deploy/prod/.env)" )
( export SYSLOG_NG_LOG_DIR=/var/log/anders; LANCACHE_STATE_DIR=/srv/st; eval "$inst_sys"; echo "  mit Umgebung:  install=$syslog_ng_log_dir owner=$(prod_state_dir_for_key SYSLOG_NG_LOG_DIR /opt/t/deploy/prod/.env)" )
' 2>&1

# Teil D: .env-Wert von LANCACHE_STATE_DIR wird von install_state_root ungeprüft weitergegeben (relativ, Schrägstrich am Ende)
docker run --rm --network none -v "$W:/r:ro" debian:trixie bash -c '
cd /r; set -- help; source ./kopf.sh >/dev/null 2>&1 || { echo "[kopf rc=$?]"; exit 1; }
mkdir -p /opt/t/deploy/prod; cd /tmp
for v in "daten" "/srv/st/" "/srv/mit leer"; do
  printf "LANCACHE_STATE_DIR=%s\n" "$v" > /opt/t/deploy/prod/.env
  printf "=== D .env LANCACHE_STATE_DIR=[%s] (cwd %s)\n" "$v" "$PWD"
  printf "  install_state_root -> [%s]\n" "$(install_state_root /opt/t/deploy/prod /opt/t/deploy/prod/.env)"
  printf "  owner PDNS_DIR     -> [%s]\n" "$(prod_state_dir_for_key PDNS_DIR /opt/t/deploy/prod/.env)"
done
echo "=== D Gegenprobe Install-Abfrage 10614: realpath -m"; for v in daten /srv/st/; do printf "  [%s] -> [%s]\n" "$v" "$(realpath -m "$v")"; done
' 2>&1
