mkdir -p /w; ( source /q/lib.sh )
for V2 in 1; do
script -qec 'bash -c "source /w/repo/fns.sh; print_error E; print_ok O" 2>/w/err' /dev/null > /w/out; echo "stderr Datei: $(cat -v /w/err) | stdout Terminal: $(tr -d '\r' < /w/out | cat -v)"
script -qec 'bash -c "source /w/repo/fns.sh; print_error E; print_ok O" >/w/out' /dev/null > /w/err; echo "stdout Datei: $(cat -v /w/out) | stderr Terminal: $(tr -d '\r' < /w/err | cat -v)"; done
