# Rust/SOT-Suche C005 mit sichtbarem grep-rc (Ausgabe erst in Datei, dann gekürzt)
RS=/opt/lancache_ng/tmp/lng.rs; SOT=/opt/lancache_ng/tmp/sot.yml; T=/opt/lancache_ng/tmp/e0079-rust.tmp
for pat in 'LANCACHE_STATE_DIR' 'STATE_DIR' 'install_dir' 'STACK_ENV_FILE' 'opt/lancache' 'setup\.sh' 'deploy/prod' '/current' 'working_dir' 'WorkingDirectory' 'compose_file' 'PROD_STACK'; do
  grep -n -- "$pat" "$RS" > "$T"; rc=$?
  printf '\n$ grep -n -- %q lng.rs   [rc=%s, Treffer=%s]\n' "$pat" "$rc" "$(wc -l < "$T")"; head -8 "$T" | cut -c1-170
done
printf '\n$ SOT 3380-3400\n'; sed -n '3380,3400p' "$SOT"
grep -n -- 'LANCACHE_STATE_DIR' "$SOT" > "$T"; printf '\n$ grep LANCACHE_STATE_DIR sot [rc=%s]\n' "$?"; cat "$T"
