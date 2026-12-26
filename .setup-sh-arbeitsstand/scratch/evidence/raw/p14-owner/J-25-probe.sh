# Probe J-25: Rechte und Besitzer nach dem Entpacken als root, mit und ohne -p
umask 077; mkdir -p /q/d; echo a > /q/a; chmod 666 /q/a; chmod 2775 /q/d; echo s > /q/s; chmod 4755 /q/s; chown 1234:4321 /q/a
tar -C /q -cpf /q.tar .
tar --version 2>&1 | head -1
for o in -xf -xpf; do mkdir -p /z$o; tar -C /z$o $o /q.tar; echo "$o: $(cd /z$o && stat -c '%n %a %u:%g' a d s | tr '\n' ' ')"; done
