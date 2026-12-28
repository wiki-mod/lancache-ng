#!/bin/bash
# probe1.sh: Kann "docker compose config --environment" die .env ohne Docker-Dienst und ohne Projekt lesen?
docker compose version; ls /var/run/docker.sock 2>&1
mkdir -p /w && cd /w
cat > .env <<'X'
A=1
export B=zwei
C = drei
D="vier # nicht Kommentar" # Kommentar
E='fünf $X'
F=${A}-x
G=${FEHLT:-ersatz}
H="zeile1
zeile2"
L=
X
printf 'A=lokal\n' > .env.local
echo "== ohne Projektdatei"; docker compose --env-file .env config --environment 2>&1 | head -3
echo "== leeres Projekt über stdin"; printf 'services: {}\n' | docker compose --env-file .env --env-file .env.local -f - config --environment > aus.txt 2> err.txt; echo "rc=$?"; cat err.txt; grep -E '^([A-L]=|zeile2)' aus.txt
echo "== Prozessumgebung zuerst"; printf 'services: {}\n' | A=prozess docker compose --env-file .env -f - config --environment 2>&1 | grep '^A='
echo "== defekte Datei"; printf 'A="offen\n' > kaputt; printf 'services: {}\n' | docker compose --env-file kaputt -f - config --environment; echo "rc=$?"
echo "== Dauer für 10 Aufrufe"; time (for _ in 1 2 3 4 5 6 7 8 9 10; do printf 'services: {}\n' | docker compose --env-file .env -f - config --environment > /dev/null; done)
