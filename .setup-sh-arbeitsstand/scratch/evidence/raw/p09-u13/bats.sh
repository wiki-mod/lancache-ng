# $1 = setup.sh-Fassung, $2 = Ausgabe
W=/opt/lancache_ng/worktree/setup_sh_konsolidierung; G=$(git -C $W rev-parse --path-format=absolute --git-common-dir)
docker run --rm --network none --memory 2g -v "$W":/src:ro -v "$G":"$G":ro -v "$1":/neu.sh:ro -e GITHUB_REPOSITORY=wiki-mod/lancache-ng -e GIT_CONFIG_COUNT=1 -e GIT_CONFIG_KEY_0=safe.directory -e GIT_CONFIG_VALUE_0='*' 6457440c39ff sh -c 'cp -a /src /w && cp /neu.sh /w/setup.sh && cd /w && timeout 500 bash .github/scripts/ci.sh check ci-bats setup.sh' > "$2" 2>&1
grep -E '^not ok|^ok' "$2" | awk '{print $1}' | sort | uniq -c; grep -A12 '^not ok' "$2" | cut -c1-260 | head -40
