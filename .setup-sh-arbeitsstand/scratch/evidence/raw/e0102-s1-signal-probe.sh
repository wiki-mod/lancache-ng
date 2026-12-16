#!/bin/bash
# Probe: runs the EXIT trap of bash with set -euo pipefail on SIGINT/SIGTERM?
# Cases: main shell with foreground child; subshell function ( ) like cmd_backup.
run() {  # $1 signal, $2 variant
    local out=/tmp/out.$1.$2
    if [[ "$2" = main ]]; then
        setsid bash -c 'set -euo pipefail; trap "echo trap-ran rc=\$? >>'"$out"'" EXIT; sleep 30; echo after-sleep >>'"$out"'' &
    else
        setsid bash -c 'set -euo pipefail; f() ( trap "echo sub-trap-ran rc=\$? >>'"$out"'" EXIT; sleep 30 ); f; echo after-f >>'"$out"'' &
    fi
    local pid=$!; sleep 1
    kill "-$1" -- "-$pid"          # whole process group, like Ctrl-C / service stop
    wait "$pid"; local rc=$?
    printf '%s %s: bash-rc=%s | %s\n' "$1" "$2" "$rc" "$(tr '\n' ' ' < "$out" 2>/dev/null || echo 'keine Ausgabe')"
}
bash --version | head -1
for s in INT TERM HUP; do for v in main sub; do run "$s" "$v"; done; done
