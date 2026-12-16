#!/usr/bin/env bash
set -euo pipefail
f() { [[ "${1:-}" == x ]]; }
g() { printf '%s\n' "${1:-}"; }
die() { printf '%s\n' "$*" >&2; exit 1; }
# A: Zuweisung aus Befehlssubstitution mit ||
out=$(g a) || die "g (exit $?)"
# B: Funktion in Befehlssubstitution im if
if out=$(g b); then printf '%s\n' "${out}"; fi
# C: Gruppierung
if { f x; }; then :; fi
# D: Subshell
if (f x); then :; fi
# E: Indirektion ueber Variable
pred=f
if "${pred}" x; then :; fi
# F: Indirektion ueber "$@"-Helfer
run() { "$@"; }
if run f x; then :; fi
