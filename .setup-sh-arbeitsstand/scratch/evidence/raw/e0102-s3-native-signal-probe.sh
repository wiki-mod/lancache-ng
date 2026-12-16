#!/bin/bash
# Probe C029 (E-0102 s3): native bash. A) signal trap set once at script top,
# EXIT trap inside a ( ) function body like cmd_restore: inherited? status seen?
# B) signal trap set inside the subshell next to the EXIT trap.
run() {  # $1 signal, $2 variant
    local out=/tmp/o.$1.$2 body
    case "$2" in
        top) body='trap "exit 130" INT; trap "exit 143" TERM; trap "exit 129" HUP
                   f() ( c() { local s=$?; echo "cleanup status=$s" >>'"$out"'; trap - EXIT; return "$s"; }; trap c EXIT; sleep 30 ); f' ;;
        sub) body='f() ( c() { local s=$?; echo "cleanup status=$s" >>'"$out"'; trap - EXIT; return "$s"; }; trap c EXIT
                   trap "exit 130" INT; trap "exit 143" TERM; trap "exit 129" HUP; sleep 30 ); f' ;;
    esac
    env --default-signal=INT setsid bash -c "set -euo pipefail; $body" >/dev/null 2>&1 &
    local pid=$!; sleep 1
    kill "-$1" -- "-$pid"; wait "$pid"; local rc=$?
    printf '%s %s: rc=%s | %s\n' "$1" "$2" "$rc" "$(tr '\n' ' ' < "$out" 2>/dev/null || echo 'keine Ausgabe')"
}
bash --version | head -1
for s in INT TERM HUP; do for v in top sub; do run "$s" "$v"; done; done
