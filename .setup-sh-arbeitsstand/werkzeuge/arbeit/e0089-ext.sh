#!/bin/bash
# Schreibt die in E-0089 zitierten externen Zeilenbereiche als Rohdateien (nur lesend).
set -u
SHA=37921576e8fef2ac73365dc2116e254d421c20f8
M=/opt/lancache_ng/maincheckout_current_dev_do_NOT_work_here
R=/opt/lancache_ng/scratch/setup.sh/evidence/raw
L=/opt/lancache_ng/tmp/lng.rs
rng() { awk -v a="$1" -v b="$2" 'NR>=a && NR<=b {print NR": "$0}'; }
{
  echo "## Quelle /opt/lancache_ng/tmp/lng.rs"; sha256sum "$L"
  fp=$(grep -n 'fn from_process' "$L" | head -1 | cut -d: -f1)
  es=$(grep -n 'pub fn env_set' "$L" | head -1 | cut -d: -f1)
  for r in 2915:2930 3245:3256 3826:3834 3955:3985 4085:4105 "$((fp-3)):$((fp+95))" "$((es-4)):$((es+3))" 6912:6945 7024:7030 7990:8030 8120:8127 8394:8400 8850:8857 8928:8935 10404:10475 14460:14470 17750:17830 18690:18740 18866:18912 19218:19230 19440:19555 21798:21812; do
    echo "### lng.rs ${r%%:*}-${r##*:}"; rng "${r%%:*}" "${r##*:}" < "$L"
  done
} > "$R/e0089-ext-lng.txt"
{
  echo "## Quelle origin/current_dev = $SHA (git -C maincheckout show $SHA:<pfad>)"
  while read -r p a b; do
    echo "### $p $a-$b"; git -C "$M" show "$SHA:$p" | rng "$a" "$b"
  done <<'L'
.github/yaml/build-manifest.yml 490 495
.github/yaml/build-manifest.yml 700 716
.github/yaml/build-manifest.yml 885 895
.github/yaml/build-manifest.yml 1232 1247
.github/yaml/build-manifest.yml 1360 1364
.github/yaml/build-manifest.yml 1780 1812
.github/yaml/build-manifest.yml 1940 1946
.github/yaml/build-manifest.yml 2005 2009
.github/yaml/build-manifest.yml 2153 2184
.github/yaml/build-manifest.yml 2258 2277
.github/yaml/build-manifest.yml 3375 3392
deploy/prod/docker-compose.yml 1 12
deploy/prod/docker-compose.yml 50 66
deploy/prod/docker-compose.yml 400 412
deploy/prod/docker-compose.yml 430 436
README.md 60 90
README.md 818 828
README.md 955 960
SECURITY.md 86 97
docs/threat-model.md 276 290
docs/design-plannings/capability-inventory.md 368 392
docs/combined-release-and-checklist.md 540 548
AGENTS.md 155 155
services/ui/Dockerfile 85 92
L
  echo "### ci.sh 9428-9442, 14516-14530 und _ci_service_default_rows"
  git -C "$M" show "$SHA:.github/scripts/ci.sh" > /opt/lancache_ng/tmp/ci.sh.out
  sha256sum /opt/lancache_ng/tmp/ci.sh.out
  rng 9428 9442 < /opt/lancache_ng/tmp/ci.sh.out; rng 14516 14530 < /opt/lancache_ng/tmp/ci.sh.out
  n=$(grep -n '^_ci_service_default_rows()' /opt/lancache_ng/tmp/ci.sh.out | cut -d: -f1); rng "$((n-3))" "$((n+60))" < /opt/lancache_ng/tmp/ci.sh.out
  echo "### git ls-tree $SHA deploy/prod/ (Filter .env)"; git -C "$M" ls-tree "$SHA" deploy/prod/ | grep -E '\.env' || echo "(keine .env getrackt)"
  echo "### git grep reset-sign-in -l (nur .sh/.yml/.yaml, setup.sh eingeschlossen)"; git -C "$M" grep -l -E 'reset-sign-in|reset_sign_in' "$SHA" -- '*.sh' '*.yml' '*.yaml'
  echo "### agents.md.out"; sha256sum /opt/lancache_ng/tmp/agents.md.out; cmp <(git -C "$M" show "$SHA:AGENTS.md") /opt/lancache_ng/tmp/agents.md.out && echo "agents.md.out = $SHA:AGENTS.md"
  echo "### reflog origin/current_dev"; git -C "$M" reflog show --date=iso origin/current_dev | head -5
} > "$R/e0089-ext-repo.txt"
{
  echo "## docker image inspect (lokal, ohne Netz), LANCACHE_RUNTIME_DEFAULTS-Zeilen mit ALLOW_INSECURE_UI"
  for i in pc-uif-ui:1 pc-fix8-ui:1; do
    echo "### $i"; docker image inspect --format '{{.Id}} {{.Created}} {{json .Config.Labels}}' "$i"
    docker image inspect --format '{{range .Config.Env}}{{println .}}{{end}}' "$i" | grep '^LANCACHE_RUNTIME_DEFAULTS=' | tr '|' '\n' | grep -n 'ALLOW_INSECURE_UI'
    printf 'Einträge: '; docker image inspect --format '{{range .Config.Env}}{{println .}}{{end}}' "$i" | grep '^LANCACHE_RUNTIME_DEFAULTS=' | tr '|' '\n' | wc -l
  done
} > "$R/e0089-ext-image.txt"
