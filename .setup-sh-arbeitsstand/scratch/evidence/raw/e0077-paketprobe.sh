#!/usr/bin/env bash
# E-0077 Probe: Buildx-Paketnamen und Docker-Abhängigkeiten je Distribution.
# Prüft Paketfakten, auf denen V-10/V-11 beruhen; setup.sh wird nicht ausgeführt.
set -u
run() {
    local img="$1" script="$2" rc=0
    printf '=== %s\n' "$img"
    docker run --rm "$img" sh -c "$script" || rc=$?
    printf -- '--- rc=%s\n' "$rc"
}
# Alpine: welche Buildx-Namen existieren; zieht "docker" Buildx mit; antwortet buildx danach?
run alpine:3.22 '
apk update -q >/dev/null || exit 90
for p in docker-buildx-plugin docker-cli-buildx docker-buildx docker-cli-compose; do
  if apk info -e -q "$p" >/dev/null 2>&1 || apk search -x -q "$p" | grep -qx "$p"; then echo "vorhanden: $p"; else echo "fehlt: $p"; fi
done
echo "Abhaengigkeiten docker:"; apk info -R docker
apk add -q docker >/dev/null || exit 91
docker buildx version >/dev/null 2>&1; echo "docker buildx version nach apk add docker: rc=$?"
docker compose version >/dev/null 2>&1; echo "docker compose version nach apk add docker: rc=$?"'
# Debian trixie: Kandidaten der Buildx-Namen; Abhängigkeiten von docker.io.
run debian:trixie '
apt-get update -qq >/dev/null || exit 92
for p in docker-buildx-plugin docker-buildx docker.io docker-cli docker-compose; do
  c=$(apt-cache policy "$p" | awk "/Candidate:/ {print \$2}")
  echo "$p Kandidat: ${c:-(kein Eintrag)}"
done
apt-cache show docker.io | awk "/^(Depends|Recommends|Suggests):/"
apt-get install -y -qq --no-install-recommends docker.io >/dev/null 2>&1 || exit 93
docker buildx version >/dev/null 2>&1; echo "docker buildx version nach docker.io ohne Recommends: rc=$? (127 = docker-Client fehlt)"
apt-get install -y -qq --no-install-recommends docker-cli >/dev/null 2>&1 || exit 94
command -v docker >/dev/null; echo "docker-Client nach docker-cli: rc=$?"
o=$(docker buildx version 2>&1); echo "docker buildx version nach docker.io + docker-cli: rc=$? ($o)"'
# Fedora: Name des Buildx-Pakets im Distributions-Index (ohne Docker-Repository).
run fedora:41 '
for p in docker-buildx-plugin docker-buildx; do
  if dnf -q list --available "$p" >/dev/null 2>&1; then echo "vorhanden: $p"; else echo "fehlt: $p"; fi
done'
# Debian sid: Version des Altnamens docker-compose (I-0092 erkennt nur ^2[.:-] als Compose v2).
run debian:sid '
apt-get update -qq >/dev/null || exit 95
for p in docker-compose docker-buildx docker.io; do
  c=$(apt-cache policy "$p" | awk "/Candidate:/ {print \$2}")
  echo "$p Kandidat: ${c:-(kein Eintrag)}"
done'
