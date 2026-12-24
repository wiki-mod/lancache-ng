#!/bin/bash
[ -e /.dockerenv ] || { echo "nur im Container starten"; exit 9; }
# H15: Halt im Quickstart-Umzug als Ausschnitt aus dem echten Text, $1 = Fassung
V=/w/$1.sh; T=/t; mkdir -p $T/repo/.github/yaml $T/repo/deploy/prod; cp /w/build-manifest.yml $T/repo/.github/yaml/; cp $V $T/repo/setup.sh; cp /w/dc.yml $T/repo/deploy/prod/docker-compose.yml
n=$(grep -n '^setup_command="${1:-}"' $V | cut -d: -f1); head -n $((n-4)) $V > $T/repo/lib.sh
a=$(grep -n 'Pre-migration backup of' $V | cut -d: -f1); sed -n "$((a+1)),/local i\$/p" $V | grep -v 'local i$' > /t/teil.sh; cat /t/teil.sh
cat > /t/run.sh <<'X'
. /t/repo/lib.sh; old_dir=/old old_env=/old/.env
stack_compose() { echo "AUFRUF $*"; return "$S"; }
for S in 0 5; do ( . /t/teil.sh; echo "geht weiter" ); echo "Stopp-Status $S -> rc $?"; done
X
bash /t/run.sh 2>&1 | sed 's/\x1b\[[0-9;]*m//g'
