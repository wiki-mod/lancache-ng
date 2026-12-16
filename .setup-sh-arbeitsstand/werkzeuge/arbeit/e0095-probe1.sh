# E-0095 Probe 1: Vorrang Umgebung vor Secret-Datei beim Registrierungs-Token (ui-Image, ohne Netz, Testwerte)
set -u
D=/tmp/sec; mkdir -p "$D"; F="$D/secondary-registration-token"
run() { printf '%s: ' "$1"; shift; env "$@" SECRETS_DIR="$D" lancache-ng ui registration-token 2>&1 | tail -1; }
echo "binary: $(command -v lancache-ng)"
printf 'probe-file-1\n' > "$F"
run "Fall 1 Datei, keine Umgebung" -u SECONDARY_REGISTRATION_TOKEN
run "Fall 2 Datei und Umgebung" SECONDARY_REGISTRATION_TOKEN=probe-env-1
rm -f "$F"
run "Fall 3 Datei geloescht (wie renew_token), Umgebung gesetzt" SECONDARY_REGISTRATION_TOKEN=probe-env-1
printf 'Fall 3 Datei danach vorhanden: '; [ -e "$F" ] && echo ja || echo nein
run "Fall 4 Datei geloescht, Umgebung leer" SECONDARY_REGISTRATION_TOKEN=
printf 'Fall 4 Datei danach vorhanden: '; [ -e "$F" ] && echo "ja, Laenge $(tr -d '\n' < "$F" | wc -c)" || echo nein
