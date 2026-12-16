# E-0095 Probe 5: EXIT-Trap einer Funktion mit Subshell-Rumpf (wie migrate_env_for_update 5357, cmd_create_logs_for_issue 8600)
# unter set -euo pipefail (setup.sh Zeile 18): bleibt die Kopie liegen bei die, bei verschachteltem Subshell-Trap, bei SIGTERM, bei SIGINT?
set -euo pipefail
die() { printf 'DIE %s\n' "$1" >&2; exit 1; }
inner() ( t=$(mktemp); trap 'rm -f -- "$t"' EXIT; printf x > "$t" )
mig() ( snap=$(mktemp "$TMPDIR/.env.before.XXXXXX"); trap 'rm -f -- "$snap"; echo "trap lief" >&2' EXIT
  printf 'geheim-test\n' > "$snap"; inner; case "$1" in die) die "Abbruch";; term) kill -TERM "$BASHPID"; sleep 1;; int) kill -INT "$BASHPID"; sleep 1;; ok) :;; esac )
for fall in ok die term int; do
  rm -f -- "$TMPDIR"/.env.before.*
  rc=0; ( mig "$fall" ) 2>&1 | sed "s/^/  /" || rc=$?
  printf 'Fall %s: rc=%s, liegengebliebene Kopien=%s\n' "$fall" "$rc" "$(find "$TMPDIR" -name '.env.before.*' | wc -l)"
done
