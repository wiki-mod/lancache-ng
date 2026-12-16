set -uo pipefail
mkdir -p /w/src/d && echo x > /w/src/d/f && chmod 0640 /w/src/d/f && chmod 0750 /w/src/d && chown -R 1234:2345 /w/src
umask 022
tar -C /w/src -cf /w/a.tar d
mkdir -p /w/x /w/xp && chown 1000:1000 /w/x /w/xp
echo "Archiv:"; tar -tvf /w/a.tar
echo "--- als root: -xf (6360) vs -xpf (6028)"
mkdir -p /w/r1 /w/r2; tar -C /w/r1 -xf /w/a.tar; tar -C /w/r2 -xpf /w/a.tar
stat -c '%n %a %u:%g' /w/r1/d /w/r1/d/f /w/r2/d /w/r2/d/f
echo "--- als uid 1000 (Nicht-root, umask 077): -xf vs -xpf"
setpriv --reuid 1000 --regid 1000 --clear-groups bash -c 'umask 077; tar -C /w/x -xf /w/a.tar; tar -C /w/xp -xpf /w/a.tar'
stat -c '%n %a %u:%g' /w/x/d /w/x/d/f /w/xp/d /w/xp/d/f
