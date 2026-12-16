#!/bin/bash
# Probe C029 (E-0102 s2): real restore_cleanup (setup.sh 6318-6358, R 37921576)
# under SIGINT/SIGTERM after the stack was stopped, against a die in the body.
# kopf.sh = head -n 10358 baseline; stubs only record what would happen.
cd /w || exit 1
run() {  # $1 = fail | INT | TERM
    local out=/tmp/out.$1
    : > "$out"
    env --default-signal=INT setsid bash -c '
        set -- help; source ./kopf.sh >/dev/null 2>&1 || { echo "[kopf rc=$?]"; exit 1; }
        compose_stack_start() { echo "compose_stack_start $*" >> '"$out"'; }
        convergence_resume_command() { echo "systemctl start lancache-converge.timer"; }
        resume_convergence_for_command() { echo "resume_convergence_for_command PAUSED=${COMMAND_PAUSED_CONVERGENCE:-}" >> '"$out"'; }
        print_recovery_help() { :; }
        COMMAND_PAUSED_CONVERGENCE=1
        probe_restore() (
            install_dir=/srv/x; tmp=$(mktemp -d); stack_stopped=1; stack_was_running=1
            eval "$(sed -n "6318,6358p" ./setup.sh)"
            trap restore_cleanup EXIT
            true
            if [[ "'"$1"'" = fail ]]; then die "simulated restore failure"; fi
            sleep 30                  # stands for tar/rsync of the restore
        )
        probe_restore
    ' > "$out.console" 2>&1 &
    local pid=$!; sleep 3
    [[ "$1" = fail ]] || kill "-$1" -- "-$pid"
    wait "$pid"; local rc=$?
    printf '%s: rc=%s\n  calls: %s\n  console: %s\n' "$1" "$rc" "$(tr '\n' '|' < "$out")" "$(tr '\n' '|' < "$out.console" | sed 's/\x1b\[[0-9;]*m//g')"
}
for c in fail INT TERM; do run "$c"; done
