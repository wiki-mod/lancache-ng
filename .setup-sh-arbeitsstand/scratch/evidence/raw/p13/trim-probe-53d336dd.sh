#!/bin/bash
set -uo pipefail
declare -A P
# extrahiert Funktionen aus $1 und druckt Ergebnisse
lauf() (
  f="$1"; die() { echo "DIE $*"; exit 1; }
  for n in trim_blanks bool_word secret_value_is_placeholder _env_process_value _env_interpolate _env_unescape env_file_parse; do
    src=$(awk -v n="$n" '$0 ~ "^"n"\\(\\) *[({]" {p=1} p {print} p && /^[)}]$/ {exit}' "$f"); [ -z "$src" ] || eval "$src"
  done
  for v in 1 " 1" $'\t yes \r' $'\v\foff\f' "" "  " $'on\n' "a b" $' TRUE\r\n' "0 0"; do r=$(bool_word K "$v"); echo "bool $? [$r]"; done
  for v in "" " " $' CHANGE_ME_x\r' $'\t<x>\v' "lancache_a_secret " " real key " $'\r\n' "your_x" $'\u00a0' ; do secret_value_is_placeholder "$v"; echo "ph $?"; done
  i=0
  for t in $'A=1\nB = 2 \r\nC: x y \t\n' $' export  K =v # c\n' $'A="x  \n  y"  \nB=2' $'A=\'q \' # z\nB=3 \f' $'A B=1' $'BARE \nX=' $'A=  \nB=#x\nC= #x' $'=1' $'A="u' $'A=\v v \v\r\nB="\\t e"\t C=4' $'\xef\xbb\xbfA=1 ' $'K\t=\t"a"b ' $'A=x\u00a0\nB=2'; do
    i=$((i+1)); printf '%s' "$t" > /tmp/e; env_file_parse /tmp/e; rc=$?
    echo "env$i rc=$rc err=${_ENV_P_ERROR}"; for j in "${!_ENV_P_KEY[@]}"; do printf '  %q|%q|%q|%s-%s|%s\n' "${_ENV_P_KEY[j]}" "${_ENV_P_RAW[j]}" "${_ENV_P_VALUE[j]}" "${_ENV_P_FIRST[j]}" "${_ENV_P_LAST[j]}" "${_ENV_P_SET[j]}"; done
  done
)
lauf /p/alt.sh > /tmp/a 2>&1; lauf /p/neu.sh > /tmp/n 2>&1
wc -l /tmp/a /tmp/n; diff /tmp/a /tmp/n && echo "alt = neu"; command cat /tmp/n
