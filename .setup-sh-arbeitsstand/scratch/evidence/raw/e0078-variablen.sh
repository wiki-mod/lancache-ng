# Schreiber/Leser der C004-Schnittstellenvariablen mit umschließender Funktion (Kommentare ausgenommen)
for v in LOCK_REPO CHANNEL_CODE_DIR CHANNEL_CODE_OLD CHANNEL_CODE_IN_PLACE LANCACHE_CHANNEL_PINS 'LANCACHE_UPDATE_[A-Z_]*'; do
  printf '\n### %s\n' "$v"
  awk -v re="$v" '/^[a-z_][a-z0-9_]*\(\) *\{/{f=$1} /^\}/{f="(top)"} !/^[[:space:]]*#/ && $0 ~ ("(^|[^A-Za-z0-9_])" re "([^A-Za-z0-9_]|$)") {s=$0; sub(/^[ \t]+/,"",s); printf "%5d %-34s %s\n", NR, f, substr(s,1,120)}' baseline/setup.sh
done
