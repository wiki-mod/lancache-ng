#!/bin/bash
# U-02 Funktionsproben; $1 = setup.sh unter Test
set -uo pipefail
S="$1"; R=/w/src
mkdir -p "$R/.github/yaml" "$R/deploy/prod"
cp /p/sot.yml "$R/.github/yaml/build-manifest.yml"
cp /p/prod-compose.yml "$R/deploy/prod/docker-compose.yml"
n=$(grep -n '^ensure_default_install_dir$' "$S" | head -1 | cut -d: -f1)
head -n "$n" "$S" > "$R/lib.sh"
cd "$R" || exit 1
L() { bash -c 'source /w/src/lib.sh; set +e; "$@"' _ "$@"; }
E=/w/t; mkdir -p "$E"
h() { sha256sum "$1" | cut -c1-16; }

echo "=== P1 V-5: 20 parallele set_env_key desselben neuen Schlüssels"
printf 'A=1\n' > $E/p1.env
for i in $(seq 1 20); do L set_env_key NEWK "v$i" $E/p1.env 2>/dev/null & done; wait
echo "Zeilen NEWK: $(grep -c '^NEWK=' $E/p1.env)"
printf 'A=1\n' > $E/p1b.env
for i in $(seq 1 20); do L set_env_key "K$i" "v$i" $E/p1b.env 2>/dev/null & done; wait
echo "verschiedene Schlüssel: $(grep -c '^K' $E/p1b.env) von 20"

echo "=== P2 J-02: Schlüssel nur in .env.local"
printf 'A=1\n' > $E/p2.env; printf 'NEWK=fromlocal\n' > $E/p2.env.local
l0=$(h $E/p2.env.local)
L env_key_fill NEWK $E/p2.env empty "def" 2>&1 | sed 's/^/  /'
echo "  .env: $(tr '\n' ' ' < $E/p2.env)  .local gleich: $([[ $(h $E/p2.env.local) = "$l0" ]] && echo ja || echo NEIN)"
printf 'A=1\n' > $E/p2b.env; printf 'IP_STANDARD=192.0.2.7\n' > $E/p2b.env.local
L env_key_or_old_name $E/p2b.env move 2>&1 | sed 's/^/  /'
echo "  move: .env: $(tr '\n' ' ' < $E/p2b.env)  .local: $(tr '\n' ' ' < $E/p2b.env.local)"

echo "=== P3 J-03: .env.local übersteuert den zu schreibenden Schlüssel"
printf 'IP_HTTP=192.0.2.1\n' > $E/p3.env; printf 'IP_HTTP=192.0.2.9\n' > $E/p3.env.local
e0=$(h $E/p3.env)
L set_env_key IP_HTTP 192.0.2.2 $E/p3.env 2>&1 | sed 's/^/  /'; echo "  rc=${PIPESTATUS[0]}"
echo "  .env gleich: $([[ $(h $E/p3.env) = "$e0" ]] && echo ja || echo NEIN) -> $(tr '\n' ' ' < $E/p3.env)"

echo "=== P4 J-41: exportierte Variable gegen .env"
printf 'UI_PORT=8080\n' > $E/p4.env
echo "  get_env_var: $(UI_PORT=9999 L get_env_var UI_PORT $E/p4.env)"
printf 'UI_PORT=8080\n' > $E/p4b.env; printf 'UI_PORT=8181\n' > $E/p4b.env.local
echo "  mit .local: $(L get_env_var UI_PORT $E/p4b.env)"
printf 'X=a\nUI_PORT="80 # 81"\n' > $E/p4c.env
echo "  Anführungszeichen+#: [$(L get_env_var UI_PORT $E/p4c.env)]"

echo "=== P5 J-01: Bundle-Schwärzung"
cat > $E/p5.env <<'X'
UI_AUTH_PASSWORD="geheimA b"
export PDNS_API_KEY=geheimB
DNS_TSIG_SECRET=geheimC # kommentar
  MY_TOKEN=geheimD
OTHER_PASSWORD='geheimE'
DUP_SECRET=geheimF1
DUP_SECRET=geheimF2
X_PASSWORD=ab$$cd
X
printf 'LOCAL_SECRET="geheimG"\n' > $E/p5.env.local
L bash -c 'source /w/src/lib.sh; set +e; sf=$(mktemp); logbundle_collect_secret_values "$1" "$1.local" > "$sf"; for f in "$1" "$1.local"; do logbundle_redact_env_file "$f" | logbundle_redact_stream "$sf"; done' _ $E/p5.env > $E/p5.out 2>&1
for s in geheimA geheimB geheimC geheimD geheimE geheimF1 geheimF2 'ab$$cd' 'ab$cd' geheimG; do
  grep -qF -- "$s" $E/p5.out && echo "  LECK $s" || echo "  ok   $s"
done
echo "--- p5.out"; sed 's/^/  /' $E/p5.out
