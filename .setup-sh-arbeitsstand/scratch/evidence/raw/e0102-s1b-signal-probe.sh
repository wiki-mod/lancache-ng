#!/bin/bash
# Probe 2: handler in setup.sh style (local rc=$?; trap - EXIT; ...; exit "$rc"),
# as resume_lancache_convergence_after_failed_update 4430-4441 and
# rollback_update_after_env_failure 4479-4490. SIGINT reset with env --default-signal.
run() {  # $1 signal, $2 variant
    local out=/tmp/out.$1.$2 body
    case "$2" in
        main) body='h() { local rc=$?; trap - EXIT; echo "handler rc=$rc" >>'"$out"'; exit "$rc"; }; trap h EXIT; sleep 30; echo after-sleep >>'"$out" ;;
        sub)  body='f() ( b() { local s=$?; echo "sub-handler status=$s" >>'"$out"'; trap - EXIT; return "$s"; }; trap b EXIT; sleep 30 ); f; echo after-f >>'"$out" ;;
    esac
    env --default-signal=INT setsid bash -c "set -euo pipefail; $body" &
    local pid=$!; sleep 1
    kill "-$1" -- "-$pid"
    wait "$pid"; local rc=$?
    printf '%s %s: bash-rc=%s | %s\n' "$1" "$2" "$rc" "$(tr '\n' ' ' < "$out" 2>/dev/null || echo 'keine Ausgabe')"
}
bash --version | head -1
for s in INT TERM HUP; do for v in main sub; do run "$s" "$v"; done; done 2>/dev/null
