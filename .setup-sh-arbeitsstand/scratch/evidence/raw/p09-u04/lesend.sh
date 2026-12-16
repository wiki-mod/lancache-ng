#!/bin/bash
S="$1"; R=/w/src; mkdir -p "$R/.github/yaml" "$R/deploy/prod" /w/pri
cp /p/sot.yml "$R/.github/yaml/build-manifest.yml"; cp /p/prod-compose.yml "$R/deploy/prod/docker-compose.yml"; cp "$S" "$R/setup.sh"
chmod -R a+rX /w
for c in "debug /w/pri" "compose /w/pri ps" "create-logs-for-issue /w/pri" "list-prompts"; do
  echo "== $c"; timeout 20 su -s /bin/bash nobody -c "cd /w/src && bash setup.sh $c </dev/null" 2>&1 | tail -2; echo "rc=${PIPESTATUS[0]}"
done
