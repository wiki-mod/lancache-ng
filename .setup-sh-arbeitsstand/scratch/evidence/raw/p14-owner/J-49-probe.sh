# Probe J-49: leer, Daten, versteckte Datei, Link auf Daten, Reste einer Migration, nicht lesbar
. /funktionen.sh /w/setup.sh
eval "$(grep -E '^readonly (-a )?LEGACY_' /w/setup.sh)"
[[ ${#LEGACY_STATE_CHILDREN[@]} -gt 0 && "$(legacy_state_path)" = /srv/lancache ]] || { echo "PROBE UNGÜLTIG"; exit 9; }
R=/srv/lancache; D=/x/kea
w() { printf '  wurzel=%s kea=%s pdns=%s\n' "$(legacy_dir_or_default $R /neu)" "$(legacy_dir_or_default $R/kea $D)" "$(prod_state_dir_for_key PDNS_DIR "" /s)"; }
z() { rm -rf /srv/lancache /s /d; mkdir -p /s /d; echo "== $1"; }
z "nichts da"; w
z "leere Ordner"; mkdir -p $R/kea /s/pdns; w
z "Daten"; mkdir -p $R/kea /s/pdns; touch $R/kea/leases /s/pdns/zone.db; w
z "nur versteckte Datei"; mkdir -p $R/kea /s/pdns; touch $R/kea/.x /s/pdns/.x; w
z "Link auf Daten"; mkdir -p $R /d/kea; touch /d/kea/a; ln -s /d/kea $R/kea; w
z "nur Migrationsreste"; mkdir -p /s/pdns/.primary.quickstart-copy /s/pdns/primary.rolledback-20261226; w
z "neuer Ort da, alte Daten auch"; mkdir -p /s/pdns/primary; touch /s/pdns/alt.db; w
