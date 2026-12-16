#!/usr/bin/env bash
set -uo pipefail
f() { [[ "${1:-}" == x ]]; }
if f x; then :; fi
f y || printf "n\n"
