# Probe J-25: unpack_tar als root und als nobody; Rechte abweichend von der umask
. /funktionen.sh /w/setup.sh
mkdir -p /q/d; echo a > /q/a; chmod 666 /q/a; chmod 2775 /q/d; echo s > /q/s; chmod 640 /q/s; tar -C /q -cpf /q.tar .; chmod 644 /q.tar
umask 077; mkdir /z; unpack_tar /q.tar /z; echo "root   rc $? $(cd /z && stat -c '%n=%a' a d s | tr '\n' ' ')"
install -d -o nobody /n; export -f unpack_tar; setpriv --reuid=65534 --clear-groups bash -c 'umask 077; unpack_tar /q.tar /n; echo "nobody rc $? $(cd /n && stat -c "%n=%a" a d s | tr "\n" " ")"'
head -c 200 /q.tar > /k.tar; unpack_tar /k.tar /z; echo "kaputt rc $?"
