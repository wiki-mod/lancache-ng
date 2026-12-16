# Probe: Pfad mit Leerzeichen in der OpenRC-Startzeile (Vorlage 3342/3353) und im Rückleser 3326 (sed unverändert aus der Baseline)
docker run --rm --network none alpine:3.22 sh -c '
  d="/opt/my stack"; mkdir -p "$d/deploy/prod"
  printf "#!/bin/sh\necho ARGS: \"\$@\"\n" > "$d/setup.sh"; chmod +x "$d/setup.sh"
  setup_sh="$d/setup.sh"; stack_dir="$d/deploy/prod"
  compose="${setup_sh} compose ${stack_dir}"
  printf "start() {\n\t${compose} up -d\n}\n" > /tmp/init
  echo "--- erzeugte Zeile:"; sed -n 2p /tmp/init
  echo "--- Ausführung wie openrc-run (sh liest die Datei):"; ( . /tmp/init; start ); echo "[rc=$?]"
  echo "--- Rückleser 3326:"; sed -n "s/^[[:space:]]*[^[:space:]]* compose \(.*\) up -d$/\1/p" /tmp/init; echo "[rc=$?]"
  d2="/opt/ohne"; mkdir -p "$d2/deploy/prod"; cp "$d/setup.sh" "$d2/setup.sh"
  printf "start() {\n\t$d2/setup.sh compose $d2/deploy/prod up -d\n}\n" > /tmp/init2
  echo "--- Gegenprobe ohne Leerzeichen, Rückleser:"; sed -n "s/^[[:space:]]*[^[:space:]]* compose \(.*\) up -d$/\1/p" /tmp/init2'
