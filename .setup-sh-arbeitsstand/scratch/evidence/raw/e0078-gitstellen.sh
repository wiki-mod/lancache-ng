# Alle git-Aufrufe der Baseline mit umschließender Funktion (Kommentarzeilen ausgenommen)
awk '/^[a-z_][a-z0-9_]*\(\) *\{/{f=$1} /^\}/{f="(top)"} !/^[[:space:]]*#/ && /(^|[^a-z_.-])git( |$)/{sub(/^[ \t]+/,""); s=substr($0,1,110); sub(/[ \t]+$/,"",s); printf "%5d %-34s %s\n", NR, f, s}' baseline/setup.sh
