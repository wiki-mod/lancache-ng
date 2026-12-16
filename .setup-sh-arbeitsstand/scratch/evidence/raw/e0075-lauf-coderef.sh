#!/usr/bin/env bash
# E-0075 Probe zu EG-092: kann lancache_channel_code_ref leer zurückgeben? Funktionen per sed aus baseline/setup.sh (Blob 42d7557),
# SOT echt (/opt/lancache_ng/tmp/sot.yml aus origin/current_dev 37921576), set -euo pipefail wie das Skript.
# Fälle: Tag leer, Kanalwort, sha-<40 hex>, genau "sha-", "v1x"; dazu validate_lancache_image_tag auf "sha-".
set -euo pipefail
B=baseline/setup.sh
fn() { local s; s=$(grep -n "^$1() *{" "$B" | cut -d: -f1); [[ -n "$s" ]] || { echo "FEHLT $1" >&2; exit 1; }; sed -n "${s},/^}/p" "$B"; }
eval "$(sed -n '86,106p' "$B")"
for f in list_has lancache_sot_read lancache_sot_value lancache_release_rows lancache_channel_words lancache_tag_kind \
         lancache_stack_pointer_channel_for lancache_channel_source_branches lancache_channel_code_ref \
         is_release_tag is_commit_image_tag validate_lancache_image_tag; do
    eval "$(fn "$f")"
done
LANCACHE_SOT=.github/yaml/build-manifest.yml
LANCACHE_SOT_TEXT=$(cat /opt/lancache_ng/tmp/sot.yml)
sha40=0123456789abcdef0123456789abcdef01234567
for tag in "" latest "sha-$sha40" "sha-" "v1x"; do
    kind=$(lancache_tag_kind "$tag")
    if ref=$(lancache_channel_code_ref latest "$tag"); then rc=0; else rc=$?; fi
    printf 'tag=[%s] kind=[%s] rc=%s ref=[%s]\n' "$tag" "$kind" "$rc" "$ref"
done
if out=$( (validate_lancache_image_tag "sha-") 2>&1 ); then rc=0; else rc=$?; fi
printf 'validate_lancache_image_tag sha- rc=%s: %s\n' "$rc" "$out"
