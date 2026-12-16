#!/bin/bash
# Probe 1 (C025): tar ownership by name vs numeric across two "hosts".
# Commands as in setup.sh: volume tar 5994 (-cpf), restore 6028 (-xpf);
# outer archive 6164 (tar -cf - | compressor), restore 6359 (tar -xf).
set -euo pipefail
cd /work
# host A: user alpha has uid 1500
useradd -u 1500 -M alpha
mkdir -p vol w/rootfs/state
touch vol/f w/rootfs/state/g
chown 1500:1500 vol/f w/rootfs/state/g
tar -C vol -cpf v.tar .
tar -C . -cf - w | gzip > outer.tar.gz
echo "A vol/f=$(stat -c %u vol/f) rootfs/g=$(stat -c %u w/rootfs/state/g)"
echo "listing: $(tar -tvf v.tar ./f)"
# host B: same name, other uid
userdel alpha
useradd -u 1600 -M alpha
mkdir outv outo
tar -C outv -xpf v.tar
tar -C outo -xf outer.tar.gz
echo "B same-name vol/f=$(stat -c %u outv/f) rootfs/g=$(stat -c %u outo/w/rootfs/state/g)"
# host C: name absent
userdel alpha
mkdir outv2 outo2
tar -C outv2 -xpf v.tar
tar -C outo2 -xf outer.tar.gz
echo "C no-name vol/f=$(stat -c %u outv2/f) rootfs/g=$(stat -c %u outo2/w/rootfs/state/g)"
# control: --numeric-owner on extract, name present again
useradd -u 1600 -M alpha
mkdir outv3
tar -C outv3 --numeric-owner -xpf v.tar
echo "D numeric vol/f=$(stat -c %u outv3/f)"
tar --version | head -1
