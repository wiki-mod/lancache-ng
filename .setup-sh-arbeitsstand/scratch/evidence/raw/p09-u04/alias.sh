#!/bin/bash
S="$1"; R=/w/src; mkdir -p "$R/.github/yaml" "$R/deploy/prod" /w/pri
cp /p/sot.yml "$R/.github/yaml/build-manifest.yml"; cp /p/prod-compose.yml "$R/deploy/prod/docker-compose.yml"; cp "$S" "$R/setup.sh"
chmod -R a+rX /w
for c in "--secondary --name s1" "--reconfigure /w/pri" "reconfigure /w/pri" "install-requirements-primary" "install-requirements-secondary" "--secondary --help" "reconfigure --help" "gibtsnicht" ""; do
  out=$(timeout 20 su -s /bin/bash nobody -c "cd /w/src && bash setup.sh $c </dev/null" 2>&1); rc=$?
  printf '%-34s rc=%-3s | %s\n' "[$c]" "$rc" "$(printf '%s' "$out" | grep -m1 -v '^$' | cut -c1-110)"
done
