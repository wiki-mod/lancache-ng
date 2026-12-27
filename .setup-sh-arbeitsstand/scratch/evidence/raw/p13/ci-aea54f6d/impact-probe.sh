cd /w && git config --global --add safe.directory /w
git show 65a77979ab56a56e8689450d8a84ea230d6a4e82:.github/yaml/build-manifest.yml > /tmp/base.yml
cat > /tmp/one.sh <<'E2'
source /w/.github/scripts/ci.sh; set +eu; trap - ERR EXIT
_ci_sot_load "${CI_MANIFEST}"; _ci_sot_load /tmp/base.yml
for s in services dns dhcp ui proxy; do
  h="$(_ci_service_defaults_arg $s 2>/tmp/e-$s)"; r=$?
  b="$(CI_MANIFEST=/tmp/base.yml _ci_service_defaults_arg $s 2>/tmp/e-$s)"; q=$?
  [ "$h" = "$b" ] && v=GLEICH || v=VERSCHIEDEN
  echo "$s rc=$r/$q Zeichen=${#h}/${#b} $v"
  [ $r = 0 ] || grep -a 'CI-ERROR' /tmp/e-$s | tail -3
  diff <(tr '|' '\n' <<<"$b") <(tr '|' '\n' <<<"$h")
done
E2
mkdir -p /tmp/rt /tmp/rt2
echo "=== ci.sh wie im PR"; RUNNER_TEMP=/tmp/rt bash /tmp/one.sh
exit 0
echo "=== mit SOT im Schluessel"; RUNNER_TEMP=/tmp/rt2 bash /tmp/one.sh
