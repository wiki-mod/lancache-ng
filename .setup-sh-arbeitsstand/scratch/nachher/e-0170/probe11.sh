#!/bin/bash
# Standardverzeichnis je Befehl; ganzes Skript, nur die Verzeichnisauflösung ist gestellt
awk '/^setup_command=/ && !x {x=1; print "resolve_stack_dir() { echo \"DIR <$1>\" >&2; exit 9; }; resolve_stack_dir_checked() { resolve_stack_dir \"$1\"; }; try_operation_lock() { echo \"TICK <${stack_dir}>\"; exit 9; }; require_root_for_command() { :; }"} {print}' "$1" > /tmp/w/setup.sh
cd /tmp/w; for c in update auto-update converge-reconcile converge-tick debug update-ip configure-upstream-dns; do for a in - leer /x/y; do case $a in -) set --;; leer) set -- "";; *) set -- "$a";; esac; echo "== $c [$a]"; bash /tmp/w/setup.sh "$c" "$@" 2>&1 | tail -2; done; done
