#!/bin/bash
# Vergleicht Funktionstest und .env-Leser zweier Fassungen.
v="$1"; cd /w || exit 9
n=$(grep -n '^# What: maps old command spellings' "setup_$v.sh" | cut -d: -f1)
head -n $((n-1)) "setup_$v.sh" > /tmp/setup.sh; source /tmp/setup.sh; SCRIPT_DIR=/w; load_script_dir_sot
_UPDATE_STACK_DIR=/s _UPDATE_ENV_FILE=/s/.env
wanted_stack_services() { local -n w=$1; read -ra w <<< "$WANT"; }
stack_services_into() { [[ $STACK != FEHLER ]] || return 3; local -n w=$1; read -ra w <<< "$STACK"; }
service_published_ips() { echo "ips $3 $4 $5" >&2; case $3 in proxy) [[ $PIP != FEHLER ]] || return 1; echo "$PIP";; *) [[ $DIP != FEHLER ]] || return 1; echo "$DIP";; esac; }
_verify_healthz_endpoint() { echo "healthz $1 $2" >&2; [[ $2 != 9.9.9.9 ]]; }
dns_short_answer() { echo "dig $1" >&2; echo antwort; [[ $1 != 9.9.9.9 ]]; }
command_available() { [[ $1 != dig || $DIG = 1 ]]; }
P=$(prod_env_default PROXY_SERVICE); D=$(prod_env_default DNS_SERVICE); echo "Dienste $P $D"
c=0
for STACK in "$P $D ui" "$P ui" "$D" "ui" FEHLER; do for WANT in "$P $D" "$P" "$D" ""; do for PIP in 1.1.1.1 $'1.1.1.1\n9.9.9.9' "" FEHLER; do for DIP in 2.2.2.2 9.9.9.9 "" FEHLER; do for DIG in 1 0; do
  c=$((c+1)); echo "#$c [$STACK|$WANT|${PIP//$'\n'/,}|$DIP|$DIG]"; ( verify_stack_functional_health ) 2>&1; echo "rc=$?"
done; done; done; done; done
WANT="$P $D" PIP=1.1.1.1 DIP=2.2.2.2 DIG=1 STACK=x; for a in "$P" "$D" ui; do echo "arg $a"; ( verify_stack_functional_health "$a" ) 2>&1; echo "rc=$?"; done
echo "== .env"
export AUS_PROZESS="wert aus prozess" LEER=""
i=0; while IFS= read -r t; do i=$((i+1)); printf '%b' "$t" > /tmp/e; echo "#$i $t"; env_file_parse /tmp/e; echo "rc=$? err=[$_ENV_P_ERROR]"
  for a in _ENV_P_KEY _ENV_P_RAW _ENV_P_VALUE _ENV_P_FIRST _ENV_P_LAST _ENV_P_SET; do declare -n r=$a; echo "$a ${#r[@]} ${r[*]@Q}"; done
  for k in $(printf '%s\n' "${!_ENV_P_MAP[@]}" | sort); do echo "map $k=${_ENV_P_MAP[$k]@Q}"; done; done <<'T'
A=1\nB=2\n
AUS_PROZESS\nX=1\n
UNBEKANNT\nLEER\nY=2
A="x y"\nB='z # k' # kommentar\nC=q # k\n
A="eins\nzwei"\nB=$A\n
A=1\nA=2\nexport C=${A}x\n
A=${A?fehlt\n
A="offen\n
D: wert\nE:\n=x\n
\xef\xbb\xbfA=1\r\nB=2\r\n
A="\\\\n\\\\t\\\\$x"\nB=${NIX:-def}\nC=${NIX?weg}\n
# nur kommentar\n\n
A B=1\n
F="${A" \n
G='a'H=b\n
T
