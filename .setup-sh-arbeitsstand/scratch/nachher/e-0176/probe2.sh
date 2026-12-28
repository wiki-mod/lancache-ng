#!/bin/bash
# probe2.sh: .env über env_file eines leeren Dienstes lesen, auch mit alten Compose-Versionen
cd /tmp && mkdir w && cd w
printf '%s\n' 'A=1' 'export B=zwei' 'C = drei' 'D="vier # nicht Kommentar" # Kommentar' "E='fünf \$X'" 'F=${A}-x' 'G=${FEHLT:-ersatz}' 'H="zeile1' 'zeile2"' 'L=' > .env
printf 'A=lokal\n' > .env.local; printf 'A="offen\n' > kaputt
lies() { local c="$1"; shift; printf 'services: {x: {image: x, env_file: [%s]}}\n' "$2" | env ${3:-} "$c" ${1:+--env-file "$1"} -f - config --format json; }
for c in /cv/c-v2.17.3 /cv/c-v2.26.1 "docker-compose-neu"; do
    if [[ "$c" = docker-compose-neu ]]; then printf '#!/bin/sh\nexec docker compose "$@"\n' > /usr/local/bin/$c; chmod +x /usr/local/bin/$c; fi
    echo "######## $($c version --short)"
    printf 'services: {}\n' | $c --env-file .env -f - config --environment > e.txt 2>&1; echo "--environment: rc=$? $(head -1 e.txt)"
    lies $c .env ".env, .env.local" > j.txt 2> err.txt; echo "env_file: rc=$? $(head -c 200 err.txt)"; jq -c '.services.x.environment' j.txt
    lies $c "" kaputt > /dev/null 2> err.txt; echo "defekt: rc=$? $(head -c 160 err.txt)"
done
echo "== Dauer 10x mit 2.26.1"; time (for _ in 1 2 3 4 5 6 7 8 9 10; do lies /cv/c-v2.26.1 .env .env > /dev/null; done)
