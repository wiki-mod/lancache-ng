# E-0095 Probe 2: Woher liest der ui-Daemon ALLOW_INSECURE_UI beim Start (open_allowed, lng.rs 21807)? ui-Image, ohne Netz, Testwerte.
set -u
F=/tmp/stack.env
fall() { name="$1"; shift; printf '%s\n' "$FILE" > "$F"; printf '%s | Datei: %s | ' "$name" "$(tr '\n' ' ' < "$F")";
  out=$(env "$@" LANCACHE_SETTINGS_FILE="$F" timeout 5 lancache-ng ui 2>&1); rc=$?
  printf 'rc=%s | %s\n' "$rc" "$(printf '%s' "$out" | grep -v '^$' | tail -1 | cut -c1-160)"; }
FILE=$(printf 'UI_AUTH_PASSWORD_HASH=\nALLOW_INSECURE_UI=true')
fall "A Datei true, Umgebung fehlt" -u ALLOW_INSECURE_UI
fall "B Datei true, Umgebung leer" ALLOW_INSECURE_UI=
fall "C Datei true, Umgebung false" ALLOW_INSECURE_UI=false
fall "D Datei true, Umgebung true" ALLOW_INSECURE_UI=true
fall "E Datei true, Umgebung 1" ALLOW_INSECURE_UI=1
FILE=$(printf 'UI_AUTH_PASSWORD_HASH=\nALLOW_INSECURE_UI=false')
fall "F Datei false, Umgebung true" ALLOW_INSECURE_UI=true
FILE=$(printf 'UI_AUTH_PASSWORD_HASH=\nALLOW_INSECURE_UI=')
fall "G Datei leer, Umgebung fehlt" -u ALLOW_INSECURE_UI
