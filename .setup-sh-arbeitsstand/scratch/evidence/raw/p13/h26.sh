#!/bin/bash
[ -e /.dockerenv ] || { echo "nur im Container starten"; exit 9; }
# H26: adopt_quickstart_domains aus der echten setup.sh; docker und der Compose-Name sind Nachbauten
T=/t; mkdir -p $T/repo $T/bin $T/vol; cp -r /src/.github /src/deploy /src/setup.sh $T/repo/ 
n=$(grep -n '^setup_command="${1:-}"' $T/repo/setup.sh | cut -d: -f1); head -n $((n-4)) $T/repo/setup.sh > $T/repo/lib.sh
cat > $T/bin/docker <<'X'
#!/bin/bash
[ -z "$DOCKER_KAPUTT" ] || exit 1
case "$1 $2" in "volume ls") printf '%s\n' ${VOLS-q_ui-data andere} ;; "volume inspect") echo '/t/vol|' ;; *) echo "unerwartet: $*" >&2; exit 7 ;; esac
X
chmod 755 $T/bin/docker; export PATH=$T/bin:$PATH
M='# ==== lancache-ng: entries added via the Admin UI are appended below this exact line ===='
fall() { # Name, Inhalt der Liste (- = keine Datei), Inhalt der .env
  echo "== $1"; rm -f $T/vol/*; [ "$2" = - ] || printf "$2" > $T/vol/cdn-domains.txt; printf "$3" > $T/env
  for i in 1 2; do ( cd $T/repo; timeout 60 bash -c '. /t/repo/lib.sh; SCRIPT_DIR=/t/repo; load_script_dir_sot; compose_config_value() { echo q_ui-data; }; adopt_quickstart_domains /alt /alt/.env /t/env' </dev/null 2>&1 | sed 's/\x1b\[[0-9;]*m//g'; echo "   Lauf $i rc=${PIPESTATUS[0]}" ); done; sed 's/^/   .env: /' $T/env; }
fall "wie auf der Testmaschine" "$M\n.example-m1.com\n" 'IP_HTTP=192.0.2.1\n'
fall "mehrere, doppelt, ohne Zeilenende" "$M\n.a.example\nb.example\nb.example\nc.d.example" ''
fall "vorhandener Wert bleibt" "$M\n.a.example\nb.example\n" 'CDN_CUSTOM_DOMAINS=x.example b.example\n'
fall "ungültige Einträge" "$M\nohnepunkt\n.böse.example\na b.example\n\$(id).example\n*.w.example\ngut.example\n" ''
fall "nur Trennzeile" "$M\n" ''
fall "leere Datei" "" ''
fall "keine Datei" - ''
VOLS=andere fall "Volume fehlt" "$M\n.a.example\n" ''
export DOCKER_KAPUTT=1; fall "docker scheitert" "$M\n.a.example\n" ''
