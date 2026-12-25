#!/bin/bash
# bats.sh <Worktree>: Bats in einer beschreibbaren Kopie; drei Tests legen deploy/prod/.env an
T=/opt/lancache_ng/tmp/batskopie; M=/opt/lancache_ng/maincheckout_current_dev_do_NOT_work_here/.git
[ ! -e "$T" ] || { echo "$T gibt es schon"; exit 9; }
cp -a "${1:?}" "$T" && cd "$T" || exit 9
docker run --rm --network none --memory 1500m -v "$T":"$T" -v $M:$M:ro -w "$T" -e GITHUB_REPOSITORY=wiki-mod/lancache-ng -e GIT_CONFIG_COUNT=1 -e GIT_CONFIG_KEY_0=safe.directory -e GIT_CONFIG_VALUE_0='*' 6457440c39ff timeout 500 bats .github/scripts/ci.bats 2>&1; rc=$?
cd .. && rm -r -- batskopie; exit $rc
