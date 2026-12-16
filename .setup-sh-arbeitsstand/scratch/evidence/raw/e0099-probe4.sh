#!/usr/bin/env bash
# E-0099 Probe 4: does -p change what tar -c writes? (5994 -cpf vs 6164 -cf)
set -euo pipefail
w=$(mktemp -d "${TMPDIR:?}/e0099p4.XXXXXX")
trap 'rm -r -- "${w:?}"' EXIT
mkdir -p "$w/src/sub"
printf 'a\n' > "$w/src/f1"; chmod 0640 "$w/src/f1"
printf 'b\n' > "$w/src/sub/f2"; chmod 4755 "$w/src/sub/f2"
chmod 0711 "$w/src/sub"
tar --version | head -n 1
for mask in 022 077; do
  ( umask "$mask"
    tar -C "$w/src" -cpf "$w/p-$mask.tar" .
    tar -C "$w/src" -cf "$w/n-$mask.tar" . )
  if cmp -s "$w/p-$mask.tar" "$w/n-$mask.tar"; then echo "umask $mask: -cpf == -cf (byte-equal)"; else echo "umask $mask: DIFFERENT"; fi
done
tar -tvf "$w/n-077.tar"
