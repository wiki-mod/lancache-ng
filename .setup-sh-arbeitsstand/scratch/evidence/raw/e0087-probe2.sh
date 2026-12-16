# C013 Probe 2 (Advisor-Runde 4, Punkt 1): Löst Compose ein Projektverzeichnis über einen Symlink-Pfad anders auf als über den
# realen Pfad? Minimale Compose-Datei mit relativer Bind-Quelle wie deploy/prod 450-452; Compose der Host-CLI im Container ohne Netz
# und ohne Docker-Socket (nur "config", kein Daemon nötig).
O=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0087-probe2
mkdir -p -- "$O/real/stack/x"
printf '%s\n' 'name: p' 'services:' '  a:' '    image: busybox' '    volumes:' '      - ./x:/x:ro' > "$O/real/stack/docker-compose.yml"
docker run --rm --network none -v "$O:/o" \
  -v /usr/bin/docker:/usr/bin/docker:ro -v /lib/ld-musl-x86_64.so.1:/lib/ld-musl-x86_64.so.1:ro -v /usr/libexec/docker/cli-plugins:/usr/libexec/docker/cli-plugins:ro \
  debian:trixie bash -c '
    ln -s /o/real /link
    docker compose version
    for p in /o/real/stack /link/stack; do
      echo "=== $p"
      docker compose -f "$p/docker-compose.yml" config | grep -E "source:|working_dir" ; echo "rc=$?"
      docker compose -f "$p/docker-compose.yml" config --hash "*"; echo "rc=$?"
    done
    echo "=== realpath /link/stack: $(realpath -m /link/stack)"
  '
