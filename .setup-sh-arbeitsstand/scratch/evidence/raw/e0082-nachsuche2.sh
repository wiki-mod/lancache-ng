# C008 Nachsuche 2: Vorrang Shell/Datei, Rust effective, Aufrufpfade von get_env_var vor Docker, Compose-Versionsprüfung
B=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0078-sotprobe/cur/setup.sh
R=/opt/lancache_ng/tmp/lng.rs
s() { printf '\n$ %s\n' "$1"; bash -c "$1" | sed 's/[[:space:]]*$//'; printf '[rc=%s]\n' "${PIPESTATUS[0]}"; }
export B R
s 'grep -n "shell_or_env_value" "$B" | cut -c1-160'
s 'sed -n "3525,3600p" "$R"'
s 'grep -n "fn writable" -A14 "$R" | head -20'
s 'sed -n "1410,1440p" "$B"'
s 'grep -n "config --environment\|config --variables\|--environment" "$B" "$R" | cut -c1-160'
s 'awk "/^[A-Za-z_][A-Za-z0-9_]*\\(\\) \\{/ {f=\$1} /get_env_var|env_or_sot_default|shell_or_env_value|env_raw_assignments/ && !/^[[:space:]]*#/ {c[f]++} END {for (k in c) print c[k], k}" "$B" | sort -k2'
s 'grep -n "^main()\|^cmd_[a-z_]*() {" "$B" | cut -c1-120'
