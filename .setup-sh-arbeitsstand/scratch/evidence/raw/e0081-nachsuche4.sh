# C007 Nachsuche 4: Lesevorgänge der Bewertung dateigebunden (Baseline-Kopie B, SOT S, lng.rs RS)
B=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0078-sotprobe/cur/setup.sh
S=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0078-sotprobe/cur/.github/yaml/build-manifest.yml
RS=/opt/lancache_ng/tmp/lng.rs
M=/opt/lancache_ng/maincheckout_current_dev_do_NOT_work_here
s() { printf '\n$ %s\n' "$1"; bash -c "$1" | sed 's/[[:space:]]*$//'; printf '[rc=%s]\n' "${PIPESTATUS[0]}"; }
export B S RS M
s 'git -C "$M" grep -n "SYSLOG_LINE_TEMPLATE" origin/current_dev -- . ":!setup.sh" | cut -c1-200'
s 'grep -c "^    - '"'"'" "$S"'
s 'sed -n "3335,3341p;3392,3401p;8081,8099p" "$B"'
s 'sed -n "1636p;2669p;3644p;3659p;3979p" "$B"'
s 'sed -n "4574,4600p" "$B"'
s 'sed -n "4866,4900p" "$B"'
s 'grep -n "tar -x\|tar -t\|gzip -dc\|gzip -c" "$B" | cut -c1-150'
s 'sed -n "6146,6150p;6194,6198p;6307p;6751p;8754,8756p" "$B"'
s 'sed -n "8030,8037p" "$RS"'
s 'grep -cw "lancache_sot_value" "$B"; grep -cw "lancache_sot_list" "$B"'
s 'sed -n "9643,9649p;10329,10346p" "$B"'
