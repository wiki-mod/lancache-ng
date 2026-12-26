# Lädt alle Funktionen aus setup.sh ($1), ein- und mehrzeilig; bricht ab, wenn das SOT nicht lesbar ist
S0=$1
cd "$(dirname "$1")" || exit 9
awk '/^[a-z_0-9]+\(\) *\{.*\}$/{print;next} /^[a-z_0-9]+\(\) [({]$/{f=1} f{print} /^[})]$/{f=0}' "$1" > /tmp/f.sh; . /tmp/f.sh
RED= YELLOW= RESET= GREEN= BOLD= CYAN= SCRIPT_DIR=$PWD LANCACHE_SOT=.github/yaml/build-manifest.yml
declare -F die print_error lancache_channel_words >/dev/null || { echo "PROBE UNGÜLTIG: Funktionen fehlen"; exit 9; }
eval "$(sed -n "/^readonly -a STACK_COMPOSE_UNSET_NAMES/,/)/p" "$S0")"; _ENV_P_KEY=() _ENV_P_RAW=() _ENV_P_VALUE=() _ENV_P_FIRST=() _ENV_P_LAST=() _ENV_P_SET=() _ENV_S_RAW=() _ENV_S_VALUE=() _ENV_S_PICK=-1 _ENV_P_ERROR= _ENV_P_LOOKUP= _ENV_P_PROC= _ENV_P_VALUE_OUT=; declare -A _ENV_P_MAP=()
load_script_dir_sot
w=$(lancache_channel_words) && [[ $w == *latest* && $w == *nightly* ]] || { echo "PROBE UNGÜLTIG: SOT nicht gelesen: $w"; exit 9; }
