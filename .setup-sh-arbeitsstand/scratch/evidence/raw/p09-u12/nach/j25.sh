. /fx.sh; . /p/lib.sh
mkdir -p /q/in; cd /q/in; mkdir d; echo x > a; echo y > d/b; chmod 666 a; chmod 2775 d; chmod 640 d/b; tar -cpf /q/a.tar .; chmod 644 /q/a.tar
zeile() { grep -E 'tar -C "\$tmp" -xf|unpack_tar "\$\{?archive\}?" "\$\{?tmp\}?"' "$1" | head -1 | sed 's/ || die.*//;s/^ *//'; }
for f in alt neu; do for u in root nobody; do
 rm -rf /q/o; mkdir /q/o; chmod 777 /q/o; [[ $u = nobody ]] && chown 65534:65534 /q/o
 { echo 'umask 022'; fx /p/$f/setup.sh unpack_tar; zeile /p/$f/setup.sh; } > /q/r.sh
 w=(); [[ $u = nobody ]] && w=(setpriv --reuid=65534 --regid=65534 --clear-groups)
 archive=/q/a.tar tmp=/q/o "${w[@]}" bash /q/r.sh; echo "== $f als $u: rc=$? [$(tail -1 /q/r.sh)]"; (cd /q/o; stat -c '   %a %u:%g %n' a d d/b)
done; done
