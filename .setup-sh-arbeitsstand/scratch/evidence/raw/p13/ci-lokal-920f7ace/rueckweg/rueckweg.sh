#!/bin/bash
# s21 aus p09-c3/c2.sh, dazu ein ln, das "current" nicht auf nightly zurückstellt
eval "$(sed '/^stack secondary; units; echo/,$d' /p/p09-c3/c2.sh)"
printf '#!/bin/bash\nif [[ -e /w/lnfail && "$*" == *" nightly "*"/current" ]]; then echo "ln: PROBE Fehler: $*" >&2; exit 1; fi\nexec /bin/ln "$@"\n' > /w/shim3/ln; chmod 755 /w/shim3/ln
stack secondary; units; touch /w/upfail /w/einmal /w/lnfail
sek "Rückweg, current lässt sich nicht zurückstellen" latest --rotate
echo "--- Ende der Ausgabe"; sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /w/a.txt | grep -n 'ln:\|✗\|⚠' | cut -c1-300
echo "--- Docker nach dem gescheiterten Start"; sed 's/^[0-9.]* //' /w/docker.log | sed -n '/ up latest/,$p' | cut -c1-200
