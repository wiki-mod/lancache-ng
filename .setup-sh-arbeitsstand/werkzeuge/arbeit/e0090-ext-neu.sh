#!/bin/bash
# Schreibt die in E-0090 zitierten externen Zeilenbereiche als Rohdateien (nur lesend).
set -u
SHA=37921576e8fef2ac73365dc2116e254d421c20f8
M=/opt/lancache_ng/maincheckout_current_dev_do_NOT_work_here
R=/opt/lancache_ng/scratch/setup.sh/evidence/raw
L=/opt/lancache_ng/tmp/lng.rs
rng() { awk -v a="$1" -v b="$2" 'NR>=a && NR<=b {print NR": "$0}'; }
{
  echo "## Quelle /opt/lancache_ng/tmp/lng.rs, byte-gleich mit $SHA:services/lancache-ng/src/lancache-ng.rs (siehe e0089-ext-lng-map.txt)"
  sha256sum "$L"
  cmp <(git -C "$M" show "$SHA:services/lancache-ng/src/lancache-ng.rs") "$L" && echo "cmp gleich"
  for r in 6914:6945 8016:8064 9128:9145 10414:10431 17786:17875 19292:19312 19440:19560; do
    echo "### lng.rs ${r%%:*}-${r##*:}"; rng "${r%%:*}" "${r##*:}" < "$L"
  done
} > "$R/e0090-ext-lng.txt"
{
  echo "## Quelle origin/current_dev = $SHA (git -C maincheckout show $SHA:<pfad>)"
  while read -r p a b; do
    echo "### $p $a-$b"; git -C "$M" show "$SHA:$p" | rng "$a" "$b"
  done <<'L'
deploy/prod/docker-compose.yml 1 8
deploy/prod/docker-compose.yml 286 342
services/ui/src/templates/domains.html 615 640
docs/threat-model.md 46 52
docs/threat-model.md 600 630
README.md 322 358
L
  echo "### git ls-tree $SHA (Wurzel, Filter compose)"; git -C "$M" ls-tree --name-only "$SHA" | grep -i compose || echo "(keine Compose-Datei in der Wurzel)"
  echo "### git grep registration_token (ohne *.rs)"; git -C "$M" grep -n -E 'registration_token' "$SHA" -- ':!*.rs'
  echo "### reflog origin/current_dev"; git -C "$M" reflog show --date=iso origin/current_dev | head -3
} > "$R/e0090-ext-repo.txt"
