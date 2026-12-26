#!/bin/bash
# legt je Fassung ein vollständiges Verzeichnis an: alt/ und neu/
cd /opt/lancache_ng/tmp/u0810 || exit 1
W=/opt/lancache_ng/worktree/setup_sh_u08_u10
for v in alt neu; do
  mkdir -p $v/repo/.github/yaml $v/repo/deploy/prod
  cp $W/.github/yaml/build-manifest.yml $v/repo/.github/yaml/; cp $W/deploy/prod/docker-compose.yml $v/repo/deploy/prod/
done
cp setup-alt.sh alt/repo/setup.sh; cp ${NEU:-$W/setup.sh} neu/repo/setup.sh
