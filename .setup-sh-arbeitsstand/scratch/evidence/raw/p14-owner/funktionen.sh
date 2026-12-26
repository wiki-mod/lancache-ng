# Lädt alle Funktionen aus setup.sh ($1), ein- und mehrzeilig; bricht ab, wenn das SOT nicht lesbar ist
cd "$(dirname "$1")" || exit 9
awk '/^[a-z_0-9]+\(\) *\{.*\}$/{print;next} /^[a-z_0-9]+\(\) [({]$/{f=1} f{print} /^[})]$/{f=0}' "$1" > /tmp/f.sh; . /tmp/f.sh
RED= YELLOW= RESET= GREEN= BOLD= CYAN= SCRIPT_DIR=$PWD LANCACHE_SOT=.github/yaml/build-manifest.yml
declare -F die print_error lancache_channel_words >/dev/null || { echo "PROBE UNGÜLTIG: Funktionen fehlen"; exit 9; }
load_script_dir_sot
w=$(lancache_channel_words) && [[ $w == *latest* && $w == *nightly* ]] || { echo "PROBE UNGÜLTIG: SOT nicht gelesen: $w"; exit 9; }
