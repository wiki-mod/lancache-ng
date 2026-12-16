#!/bin/bash
# What: runs the S02-S13 commands of the audit draft
# Why: E-0121 records each command with its output
set -uo pipefail
out="${1:?Ausgabeordner}"
inv="${2:?inventory.tsv}"
mkdir -p -- "$out"
for f in ref:/opt/lancache_ng/tmp/setup-ref-0277c046.sh base:/opt/lancache_ng/tmp/setup-base.sh; do
    tag="${f%%:*}" file="${f#*:}"
    {
        printf '### %s %s sha256 %s\n' "$tag" "$file" "$(sha256sum -- "$file" | cut -d' ' -f1)"
        printf '\n## S02 Funktionsdefinitionen (Spalte 0)\n'
        grep -c -E '^[a-z_][a-z0-9_]*\(\) *\{' "$file"
        printf '## S02 alle Funktionsdefinitionen (auch eingerueckt)\n'
        grep -c -E '^\s*[A-Za-z_][A-Za-z0-9_]*\(\) *\{' "$file"
        printf '\n## S05 Namen mit Grossbuchstaben (Namensschnitt)\n'
        grep -n -E '^\s*[A-Za-z_][A-Za-z0-9_]*\(\) *\{' "$file" | sed -E 's/\(\).*//' | grep -E '[A-Z]'
        printf 'exit=%s\n' "$?"
        printf '## S05 Schluesselwort function\n'
        grep -n -E '^\s*function [A-Za-z_]' "$file"
        printf '\n## S06 echo -e\n'
        grep -c -E '\becho -e\b' "$file"
        printf '## S06 Backticks (Zeilen)\n'
        grep -n -E '`[^`]+`' "$file" | cut -c1-140
        printf '\n## S07 What-Zeilen\n'
        grep -c '^[[:space:]]*# What:' "$file"
        printf '\n## S08 read (ohne Kommentare)\n'
        grep -n -E '\bread\b' "$file" | grep -v -E '^[0-9]+:\s*#' | cut -c1-140
        printf '## S08 Farbcodes\n'
        grep -n -E '\\033|\$'"'"'\\e|\$\{(BOLD|RED|GREEN|YELLOW|CYAN|RESET)\}' "$file" | cut -c1-140
        printf '## S08 Terminalerkennung\n'
        grep -n -E '/dev/tty|-t [012]' "$file" | cut -c1-140
        printf '\n## S09 Dispatcher-case\n'
        grep -n -E '^case "\$setup_command"' "$file"
        printf '\n## S12 Unterdrueckungen\n'
        grep -n -E 'shellcheck +(disable|source)=' "$file"
        printf 'exit=%s\n' "$?"
    } > "$out/$tag.txt" 2>&1
done
python3 -I - "$inv" /opt/lancache_ng/tmp/setup-base.sh > "$out/s13-base.txt" <<'EOF'
import sys
rows=[l.rstrip("\n").split("\t") for l in open(sys.argv[1],encoding="utf-8")][1:]
n=sum(1 for _ in open(sys.argv[2],encoding="utf-8"))
cov=[0]*(n+1)
used=0
for r in rows:
    if r[5].strip() not in ("","-"):
        continue
    if r[2].isdigit() and r[3].isdigit():
        used+=1
        for i in range(int(r[2]),int(r[3])+1): cov[i]+=1
miss=[i for i in range(1,n+1) if cov[i]==0]
dup=[i for i in range(1,n+1) if cov[i]>1]
print("zeilen",n,"zeilen_genutzt",used,"fehlend",len(miss),miss[:40],"doppelt",len(dup),dup[:40])
EOF
