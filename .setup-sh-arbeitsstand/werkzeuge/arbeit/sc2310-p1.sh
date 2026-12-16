#!/usr/bin/env bash
set -euo pipefail
f() { return 1; }
if f; then echo a; fi
f || echo b
rc=0; f || rc=$?
set +e; f; rc=$?; set -e
f && echo c
! f
rc=0
f; rc=$?
echo "$rc"
