#!/bin/bash
# wartet auf /root/$2 in VM $1; hält die eigene VM an, wenn der Host unter 900 MB frei hat
frei() { free -m | awk 'NR==2{print $7}'; }
bau() { pgrep -c 'rustc|clippy-driver'; }
for _ in $(seq 1 240); do
  if [ "$(frei)" -lt 900 ]; then
    echo "$(date +%T) knapp: frei $(frei) MB, Bau $(bau)"; timeout 60 bash mon.sh "$1" stop </dev/null >/dev/null
    until [ "$(frei)" -gt 2200 ] || [ "$(bau)" = 0 ]; do sleep 15; done
    timeout 60 bash mon.sh "$1" cont </dev/null >/dev/null; echo "$(date +%T) weiter"
  fi
  timeout 60 bash s.sh "$1" "grep ^rc /root/$2" </dev/null && exit 0
  sleep 25
done
echo "nicht fertig"; exit 1
