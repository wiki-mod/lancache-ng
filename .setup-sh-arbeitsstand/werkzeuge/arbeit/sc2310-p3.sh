#!/usr/bin/env bash
set -euo pipefail
status_of() {
  local -n status_of_rc=$1
  shift
  local had_e=0
  [[ $- == *e* ]] && had_e=1
  set +e
  "$@"
  status_of_rc=$?
  if (( had_e == 1 )); then set -e; fi
  return 0
}
f() { false; echo "nach false in f, rc=$?"; return 3; }
rc=0
status_of rc f
echo "rc=${rc}"
if f; then :; else echo "if-Form rc=$?"; fi
echo "set -e noch aktiv: ${-//[^e]/}"
