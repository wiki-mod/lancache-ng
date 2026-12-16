# C007 Nachsuche 10: doppelte Top-Level-Blöcke und doppelte 2-Leerzeichen-Schlüssel in runtime/release/validation der SOT
S=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0078-sotprobe/cur/.github/yaml/build-manifest.yml
s() { printf '\n$ %s\n' "$1"; bash -c "$1" | sed 's/[[:space:]]*$//'; printf '[rc=%s]\n' "${PIPESTATUS[0]}"; }
export S
s 'grep -E "^[a-z_]+:" "$S" | sort | uniq -d'
s 'for b in runtime release validation; do awk -v b="$b:" "\$0==b{f=1;next} f&&/^[^ #]/{exit} f&&/^  [a-z_]+:/{sub(/:.*/,\"\"); print b \$0}" "$S"; done | sort | uniq -d'
s 'for b in runtime release validation; do awk -v b="$b:" "\$0==b{f=1;next} f&&/^[^ #]/{exit} f&&/^  [a-z_]+:/{n++} END{print b, n}" "$S"; done'
