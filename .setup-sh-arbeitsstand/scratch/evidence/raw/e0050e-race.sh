#!/usr/bin/env bash
# Misst, wie oft ein Erzeuger in eine Pipe schreibt, deren Leser nichts liest, und dabei rc 141 (SIGPIPE) bekommt.
# Ohne pruef-stderr.sh: Gegenstand ist der rc der Pipe; ein ERR-Trap mit -E liefe in jeder gemessenen Subshell mit.
# Jeder Befehl ausser der Messung ist eingebaut (Zaehlschleife, Arithmetik); der rc des Skripts ist der rc der Ausgabe.
set -uo pipefail
n=0; rcs=""; r=""
for ((i = 1; i <= 3000; i++)); do
  rc=0; r=$(echo | { if [[ -t 0 ]]; then echo tty; else echo kein-tty; fi; }) || rc=$?
  if [[ ${rc} -ne 0 ]]; then n=$((n+1)); rcs+=" ${rc}"; fi
done
echo "fehlschlaege=${n} von 3000, rc:${rcs} letztes=${r}"
