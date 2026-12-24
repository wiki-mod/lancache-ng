#!/bin/bash
[ -e /.dockerenv ] || { echo "nur im Container starten"; exit 9; }
# H18: resolve_lancache_image_tag über alle Kombinationen, $1 = Fassung
V=/w/$1.sh; T=/t; mkdir -p $T/repo/.github/yaml $T/repo/deploy/prod; cp /w/build-manifest.yml $T/repo/.github/yaml/; cp $V $T/repo/setup.sh; cp /w/dc.yml $T/repo/deploy/prod/docker-compose.yml
n=$(grep -n '^setup_command="${1:-}"' $V | cut -d: -f1); head -n $((n-4)) $V > $T/repo/lib.sh
cat > /t/run.sh <<'X'
. /t/repo/lib.sh; SCRIPT_DIR=/t/repo; load_script_dir_sot
S=sha-0123456789abcdef0123456789abcdef01234567
w=("" latest nightly pinned edge dev quatsch v0.4.0 v0.5.0 "$S" sha-abc)
for ref in '$Format:%D$' v0.5.0; do LANCACHE_ARCHIVE_REF=$ref
for uk in "" nightly pinned edge; do for ut in "" latest nightly v0.4.0 quatsch; do for ek in "" latest nightly pinned edge quatsch; do for et in "${w[@]}"; do
  : > /t/env; [[ -z $ek ]] || echo "LANCACHE_IMAGE_CHANNEL=$ek" >> /t/env; [[ -z $et ]] || echo "LANCACHE_IMAGE_TAG=$et" >> /t/env
  o=$(LANCACHE_IMAGE_CHANNEL=$uk LANCACHE_IMAGE_TAG=$ut resolve_lancache_image_tag /t/env 2>&1); echo "$ref|$uk|$ut|$ek|$et -> $? ${o//$'\n'/ / }"
done; done; done; done; done
X
cd /t/repo && bash /t/run.sh 2>&1
