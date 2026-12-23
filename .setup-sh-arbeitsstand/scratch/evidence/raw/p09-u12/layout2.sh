. /p/lib.sh; mkdir -p /q
# v0.4.0: nur .env.local, alte Namen; flach: alte Zustandsordner direkt unter der Wurzel und /srv/lancache
alt040() { env_std | grep -vE '^(DHCP_MODE|IP_HTTP|HTTPS_ENABLED)'; printf 'IP_STANDARD=192.0.2.20\nSSL_ENABLED=0\nCACHE_MAX_SIZE=2048m\nKEA_CTRL_TOKEN=tok\nUI_BIND_IP=192.0.2.20\nCACHE_MEM_MB=700\nDHCP_MODE=disabled\nLOGGING_ENABLED=1\nEIGENER=x\n'; }
for l in ${*:-v040 flach srv}; do for F in alt neu; do lab_new $F
 case $l in
 v040) alt040 > $D/.env.local;;
 flach) alt040 > $D/.env; rm -r /opt/lancache-ng/pdns; mkdir /opt/lancache-ng/pdns; echo z > /opt/lancache-ng/pdns/pdns.sqlite3;;
 srv) alt040 | grep -v LANCACHE_STATE_DIR > $D/.env; mkdir -p /srv/lancache/{cache,kea,pdns}; for d in cache kea pdns; do echo z > /srv/lancache/$d/f; done;; esac
 f "for k in \$(prod_state_keys); do echo \$k=\$(prod_state_dir_for_key \$k \$( [[ -f $D/.env ]] && echo $D/.env || echo $D/.env.local)); done" > /q/$l.$F.vor
 echo "== $l $F"; mig; pfade > /q/$l.$F.pf; schl $D/.env > /q/$l.$F.env; cfg | sed '/KEA_CTRL_TOKEN/d' > /q/$l.$F.cfg; ls -A $D | tr '\n' ' '; echo; echo "Pfade vorher/nachher ($F):"; diff /q/$l.$F.vor /q/$l.$F.pf && echo gleich; done
 [[ $(wc -l < /q/$l.neu.cfg) -gt 50 && $(wc -l < /q/$l.alt.cfg) -gt 50 ]] || echo PROBE UNGUELTIG
 echo "== $l: .env alt/neu"; diff /q/$l.alt.env /q/$l.neu.env | grep '^[-+][A-Z]'; echo "== $l: Pfade alt/neu"; diff /q/$l.alt.pf /q/$l.neu.pf && echo gleich; echo "== $l: Compose alt/neu"; diff /q/$l.alt.cfg /q/$l.neu.cfg | grep "^[-+] " | head -40; done
