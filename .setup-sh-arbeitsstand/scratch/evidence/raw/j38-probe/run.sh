#!/bin/bash
# Probe: copy_with_attributes (setup-base.sh 5963-5972) mit abweichendem Zielnamen
cd "$(mktemp -d)" || exit 1
printf a > f
copy_with_attributes() {
    local src="$1" dst="$2"
    if [[ -d "$src" ]]; then
        mkdir -p "$dst" || exit 1
        rsync -aH --numeric-ids "$src/" "$dst/"
    else
        mkdir -p "$(dirname "$dst")" || exit 1
        rsync -aH --numeric-ids "$src" "$(dirname "$dst")/"
    fi
}
copy_with_attributes f f.bak; echo "rc .bak=$?"
copy_with_attributes f f.merged; echo "rc .merged=$?"
echo "--- Dateien:"; ls -1
