#!/bin/bash
# E-0099 Probe 2 (H11): restore host without zstd; GNU tar -xf on .tar.zst
set -u
for t in zstd bzip2 gzip tar; do printf '%s=%s\n' "$t" "$(command -v "$t" || echo missing)"; done
mkdir -p /work/src/d && echo x > /work/src/d/f
# archive built with an explicit compressor stream, like write_compressed_tar
if command -v zstd >/dev/null; then tar -C /work/src -cf - d | zstd -q -c > /work/a.tar.zst; fi
# fake .zst payload when zstd is missing: header of a real zstd frame is needed, so use the magic bytes
[ -f /work/a.tar.zst ] || printf '\x28\xb5\x2f\xfd' > /work/a.tar.zst
mkdir -p /work/out && tar -C /work/out -xf /work/a.tar.zst; echo "rc=$?"
