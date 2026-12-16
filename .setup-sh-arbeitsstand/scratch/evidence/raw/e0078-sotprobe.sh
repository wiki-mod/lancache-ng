# Probe: Baseline-setup.sh mit SOT von v0.4.0 bzw. current_dev, "help", ohne Netz
for d in cur v040; do
  printf '\n### SOT=%s\n' "$d"
  docker run --rm --network none -v "$W/$d:/r:ro" debian:trixie bash -c 'cd /r && bash setup.sh help >/tmp/o 2>&1; rc=$?; head -c 600 /tmp/o; echo; echo "[rc=$rc]"'
done

# Teil 2: Baseline bis vor den Dispatch (Zeile 10358) laden, dann alle von der Baseline
# gelesenen SOT-Werte und die runtime.defaults-Schlüssel aus prod_env_default abfragen.
for d in cur v040; do
  printf '\n### Teil 2 SOT=%s\n' "$d"
  head -n 10358 "$W/$d/setup.sh" > "$W/$d/kopf.sh"
  grep -oE 'prod_env_default [A-Z_0-9]+' "$W/$d/setup.sh" | awk '{print $2}' | sort -u > "$W/$d/keys"
  docker run --rm --network none -v "$W/$d:/r:ro" debian:trixie bash -c '
    cd /r; set -- help; source ./kopf.sh >/dev/null 2>&1 || { echo "[kopf rc=$?]"; exit; }
    for p in "compose_file runtime" "compose_keys runtime" "docker_daemon_json runtime" "docker_userland_proxy runtime" "gid runtime" "install_channel release" "install_lock_poll_seconds release" "install_lock_tries release" "promote_lock_ref release" "registry release" "setup_required_repairs validation" "tag_commit release" "tag_final release" "tag_prerelease release"; do
      v=$( (lancache_sot_value $p) 2>&1 ); printf "%-40s rc=%s %.60s\n" "$p" "$?" "$v"
    done
    miss=0; while read -r k; do v=$( (prod_env_default "$k") 2>/dev/null ) || { echo "fehlt/Fehler: $k"; miss=$((miss+1)); }; done < keys; echo "prod_env_default-Fehler: $miss von $(wc -l < keys)"'
done

# Teil 3: genaue Meldung beim ersten Leser vor der Übergabe (wait_for_docker_daemon 1777 liest SETUP_DOCKER_WAIT_SECONDS)
for d in cur v040; do
  printf '\n### Teil 3 SOT=%s\n' "$d"
  docker run --rm --network none -v "$W/$d:/r:ro" debian:trixie bash -c '
    cd /r; set -- help; source ./kopf.sh >/dev/null 2>&1 || { echo "[kopf rc=$?]"; exit; }
    set -euo pipefail; ( wait=$(prod_env_default SETUP_DOCKER_WAIT_SECONDS); echo "wait=$wait" ); echo "[rc=$?]"' 2>&1
done
