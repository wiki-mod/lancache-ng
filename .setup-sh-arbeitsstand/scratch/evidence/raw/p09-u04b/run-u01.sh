#!/bin/bash
# U-01 Proben; $1 = setup.sh unter Test
set -uo pipefail
S="$1"; R=/w/src
mkdir -p "$R/.github/yaml" "$R/deploy/prod"
cp /p/sot.yml "$R/.github/yaml/build-manifest.yml"
cp /p/prod-compose.yml "$R/deploy/prod/docker-compose.yml"
n=$(grep -n '^# What: maps old command spellings' "$S" | head -1 | cut -d: -f1)
{ head -n "$((n-1))" "$S"; printf 'load_script_dir_sot\nensure_default_install_dir\n'; } > "$R/lib.sh"; cp "$S" "$R/setup.sh"
cd "$R" || exit 1
LS() { bash -c "source /w/src/lib.sh; set +e; $1"; }
E=/w/t; mkdir -p "$E"
echo "=== J-37 Bool-Wörter (AUTO_UPDATE_ENABLED in .env), Leser wie cmd_auto_update"
for w in 1 0 true false TRUE yes no on off ' on ' maybe ''; do
  printf 'AUTO_UPDATE_ENABLED=%s\n' "$w" > $E/b.env
  if grep -q '^env_flag()' lib.sh; then r=$(LS 'env_flag AUTO_UPDATE_ENABLED /w/t/b.env' 2>&1); else r=$(LS 'env_or_sot_default AUTO_UPDATE_ENABLED /w/t/b.env' 2>&1); fi
  v=$(LS 'v=$(env_or_sot_default AUTO_UPDATE_ENABLED /w/t/b.env); [[ "$v" = 1 ]] && echo an || echo aus' 2>&1)
  if grep -q '^env_flag()' lib.sh; then v=$(LS 'v=$(env_flag AUTO_UPDATE_ENABLED /w/t/b.env) || exit 1; [[ "$v" = 1 ]] && echo an || echo aus' 2>&1); fi
  printf '  [%s] -> %s | %s\n' "$w" "$(tr '\n' ' ' <<<"$r")" "$v"
done
echo "=== J-45 Konfigurations-Backup lässt das Cache-Volume aus"
LS 'compose_stack_available() { return 0; }; runtime_env_file_for_install_dir() { echo /w/t/b.env; }; compose_config_value() { echo cachevol; }; compose_volume_names() { printf "cachevol\nuivol\n"; }; volume_dir() { mkdir -p /w/t/v; echo /w/t/v; }; backup_compose_volumes /w/t /w/t/out config >/w/t/j45.out 2>/w/t/j45.err; echo "  rc=$?"'
echo "  stdout:"; sed 's/^/    /' $E/j45.out; echo "  stderr:"; sed 's/^/    /' $E/j45.err
echo "=== BF-017 stderr in Datei, stdout am Terminal"
python3 -I - <<'PY'
import os, pty, subprocess
m, s = pty.openpty()
err = open('/w/t/bf.err', 'wb')
p = subprocess.Popen(['bash', '-c', 'source /w/src/lib.sh; print_ok gut; print_warn achtung; print_skip weg; print_error schlecht; print_warn umgeleitet >&2'], stdout=s, stderr=err, stdin=s, cwd='/w/src')
os.close(s); out = b''
while True:
    try:
        d = os.read(m, 4096)
    except OSError:
        break
    if not d: break
    out += d
p.wait(); err.close()
e = open('/w/t/bf.err', 'rb').read()
print('  Terminal (stdout) ESC:', b'\x1b' in out, repr(out.decode()))
print('  Datei (stderr) ESC:', b'\x1b' in e, repr(e.decode()))
PY
echo "=== BF-017 beide Kanäle am Terminal"
python3 -I - <<'PY'
import os, pty, subprocess
m, s = pty.openpty()
p = subprocess.Popen(['bash', '-c', 'source /w/src/lib.sh; print_error schlecht'], stdout=s, stderr=s, stdin=s, cwd='/w/src')
os.close(s); out = b''
while True:
    try:
        d = os.read(m, 4096)
    except OSError:
        break
    if not d: break
    out += d
p.wait()
print('  ESC:', b'\x1b' in out, repr(out.decode()))
PY
echo "=== list-prompts (sha256)"
bash setup.sh list-prompts </dev/null 2>&1 | sha256sum | cut -c1-16
echo "=== list-prompts (Anfang, Zeilen)"
{ echo 192.0.2.10; for i in $(seq 1 60); do echo; done; } > $E/answers
bash setup.sh list-prompts $E/answers </dev/null > $E/lp.txt 2>&1; echo "  rc=$? Zeilen=$(wc -l < $E/lp.txt) PROMPT=$(grep -c '^PROMPT' $E/lp.txt) sha=$(sha256sum < $E/lp.txt | cut -c1-16)"; tail -3 $E/lp.txt | sed 's/^/    /'
echo "=== Ergebnis-Banner (stdout Pipe, kein ESC erwartet)"
LS "print_result_banner '0;33' 'Test'" | od -c | grep -c '033' || true
echo "=== Banner und Titel am Terminal"
python3 -I - <<'PY'
import os, pty, subprocess
m, s = pty.openpty()
p = subprocess.Popen(['bash', '-c', 'source /w/src/lib.sh; print_result_banner "0;33" Test; print_title_box Probe'], stdout=s, stderr=s, stdin=s, cwd='/w/src')
os.close(s); out = b''
while True:
    try:
        d = os.read(m, 4096)
    except OSError:
        break
    if not d: break
    out += d
p.wait()
print(repr(out.decode()))
PY
