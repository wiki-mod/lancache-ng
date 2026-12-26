# Probe Gruppe 1: Leser gegen Compose, Schreiber, Schwärzung. $1 = alt|neu
. /funktionen.sh /w/setup.sh
E=/e; mkdir -p $E; printf 'services:\n  a:\n    image: x\n' > $E/c.yml
echo "== A Wert je Schlüssel gegen docker compose config --environment"
printf '\xef\xbb\xbfB01=bom\nB02=plain\nexport B03=exp\n  B04=eingerueckt\nB05 = um gleich\nB06: doppelpunkt\nB07="doppelt # kein Kommentar" # Kommentar\nB08='"'"'einfach $B02'"'"'\nB09=wert # Kommentar\nB10=wert#kein\nB11="zeile1\nzeile2"\nB12="a\\"b"\nB13="a\\tb"\nB14=${B02}/x\nB15=${LEER:-ersatz}\nB16=$$dollar\nB17="${B02:+da}"\nB18=\nB19=""\nB20=erst\nB20=zweit\nB21=a b  \nB22="a\\\\b"\nB23=${B24:-${B02}}\nCRLF=wert\r\n' > $E/k.env
printf 'B02=lokal\nB25=nur-lokal\nB18=gefuellt\n' > $E/k.env.local
export B10=prozess
( cd $E && docker compose --env-file k.env --env-file k.env.local -f c.yml config --environment ) > $E/ref 2> $E/ref.err || { echo "PROBE UNGÜLTIG"; cat $E/ref.err; exit 9; }
g=0; a=0
for k in $(printf 'B%02d ' $(seq 1 25)) CRLF; do
  want=$(awk -v k="$k=" 'index($0,k)==1{f=1;print substr($0,length(k)+1);next} /^[A-Za-z_][A-Za-z0-9_]*=/{f=0} f' $E/ref); got=$( get_env_var $k $E/k.env 2>&1 )
  if [[ "$got" == "$want" ]]; then g=$((g+1)); else a=$((a+1)); printf '  anders %s: setup.sh [%q] Compose [%q]\n' $k "$got" "$want"; fi
done; echo "gleich $g, anders $a"; unset B10
echo "== B Schwärzung"
printf 'UI_AUTH_PASSWORD="geheimA b"\nexport PDNS_API_KEY=geheimB\nDNS_TSIG_SECRET=geheimC # k\n  MY_TOKEN=geheimD\nM_SECRET="geheimE\ngeheimF"\nX_PASSWORD=ab$$cd\n' > $E/p.env; printf 'LOCAL_SECRET="geheimG"\n' > $E/p.env.local
{ logbundle_collect_secret_values $E/p.env $E/p.env.local > $E/sf; for f in $E/p.env $E/p.env.local; do logbundle_redact_env_file $f | logbundle_redact_stream $E/sf; done; } > $E/out 2>&1
for s in geheimA geheimB geheimC geheimD geheimE geheimF 'ab$$cd' geheimG; do ! grep -qF -- "$s" $E/out || echo "  LECK $s"; done; echo "Zeilen: $(wc -l < $E/out)"
echo "== C Schreiben"
printf 'A=1\n' > $E/c.env; echo NEW=lokal > $E/c.env.local; ( env_key_fill NEW $E/c.env empty def ) 2>&1; echo "  Füllen: $(tr '\n' ' ' < $E/c.env)"
printf 'A=1\n' > $E/n.env; echo IP_STANDARD=192.0.2.7 > $E/n.env.local; ( env_key_or_old_name $E/n.env move ) 2>&1; echo "  Umbenennen: .env $(tr '\n' ' ' < $E/n.env)| .local $(tr '\n' ' ' < $E/n.env.local)"
printf 'export K=1\n K = 2\nM="a\nb"\nZ=3' > $E/r.env; ( set_env_key K neu $E/r.env; set_env_key M x $E/r.env; set_env_key N y $E/r.env ) 2>&1; echo "  Ersetzen: $(tr '\n' ' ' < $E/r.env)"
printf 'A=1\n' > $E/q.env; for i in $(seq 1 12); do ( set_env_key NEU v$i $E/q.env ) 2>/dev/null & done; wait; echo "  12 gleichzeitig: $(grep -c ^NEU= $E/q.env) Zeile(n)"
echo "== D Betreiberbefehl gegen .env.local"
printf 'IP_HTTP=192.0.2.1\n' > $E/d.env; echo IP_HTTP=192.0.2.9 > $E/d.env.local; cp $E/d.env $E/d.vor
pause_convergence_until_exit() { echo "  Stack angefasst: Konvergenz angehalten"; }; install_health_gate_tools() { :; }; capture_stack_health_baseline() { :; }; apply_stack_update_ordered() { :; }
( apply_env_change_gated snap / $E/d.env IPs "" IP_HTTP=192.0.2.2 ) 2>&1 | cut -c1-200; cmp -s $E/d.env $E/d.vor && echo "  .env unverändert" || echo "  .env geändert"
