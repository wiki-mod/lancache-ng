# Globale Werte, die aus LANCACHE_SOT_TEXT abgeleitet werden (Top-Level-Zuweisungen und Caches in Funktionen),
# und ob load_script_dir_sot (10331-10340) bzw. cmd_secondary 9979-9980 sie neu setzt.
B=baseline/setup.sh
echo "## A: Zuweisungen GROSSNAME=\$(... SOT-Leser ...) ausserhalb von local"
grep -nE '^[[:space:]]*(export[[:space:]]+)?[A-Z_][A-Z0-9_]*=\$\((prod_env_default|lancache_sot_value|lancache_sot_list|lancache_release_rows|runtime_defaults_list|lancache_channel_words|lancache_image_ref_vars|lancache_channel_source_branches)' "$B" | cut -c1-150
echo "rc=$?"
echo "## B: Caches/Sperren der Form [[ -n \"\${X:-}\" ]] (einmal-Werte)"
grep -nE '\[\[ -n "\$\{[A-Z_][A-Z0-9_]*:-\}" \]\] && return' "$B" | cut -c1-150
echo "rc=$?"
echo "## C: _NAME-Caches mit SOT-Leser"
grep -nE '_[A-Z][A-Z0-9_]*=\$\((prod_env_default|lancache_sot_value)' "$B" | cut -c1-150
echo "rc=$?"
echo "## D: Neu gesetzt beim Wechsel (load_script_dir_sot 10331-10340, cmd_secondary 9975-9985)"
sed -n '10331,10340p;9975,9985p' "$B"
