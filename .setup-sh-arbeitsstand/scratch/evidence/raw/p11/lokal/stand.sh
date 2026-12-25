# stand.sh: Fingerabdruck der Installation, ohne Geheimnisse
P=/opt/lancache-ng
docker ps -a --format '{{.Names}}' | sort | xargs docker inspect -f '{{.Name}} {{slice .Id 0 12}} {{.State.StartedAt}} {{.State.Status}}'
sha256sum $P/current/deploy/prod/.env | cut -c1-16; readlink $P/current; docker volume ls -q | sort | tr '\n' ' '; echo; (systemctl list-unit-files 'lancache*' --no-legend --plain 2>/dev/null || rc-update show default | grep lanc) | sort
