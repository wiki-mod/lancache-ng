mkdir -p /w; source /q/lib.sh; rustc -O --edition 2021 -o /w/rules /q/rs/rules.rs
if declare -F host_port >/dev/null; then for h in ::1 fd00::1 127.0.0.1 kea.lan ::; do echo "$h: Bash $(host_port $h 8000) / Rust $(echo "$h 8000" | /w/rules hp)"; done; fi
K=/w/state; mkdir -p $K; STACK=/w/repo/deploy/prod
install_missing_tools() { :; }; kea_snapshot_host_dir() { echo $K; }; install_state_root() { echo /w; }
curl() { printf '%s\n' "$@" | grep -a http >> /w/log; [[ "$*" = *config-get* ]] ; echo '[{"result":0,"text":"ok"}]'; }
list_kea_snapshot_ids() { echo 1700000000; }; kea_snap() { :; }
awk '/^reset_kea_to_last_known_good_config\(\)/{p=1} p' /p/repo/setup.sh | awk '/^}/{print;exit}{print}' > /w/f.sh; grep -n 'kea_ctrl_url' /w/f.sh
for a in ::1 192.0.2.5 0.0.0.0 ""; do printf 'KEA_CTRL_TOKEN=x\nKEA_CTRL_ADDRESS=%s\n' "$a" > $STACK/.env; [[ -n "$a" ]] || sed -i 2d $STACK/.env
 # Abbruch an der ersten Stelle nach der URL; Wert über trap gelesen
 ( list_kea_snapshot_ids() { echo "KEA_CTRL_ADDRESS='$a' -> $kea_ctrl_url" >&2; exit 1; }; reset_kea_to_last_known_good_config $STACK 1 1 ) 2>&1 | strip | grep ' -> '; done
python3 -I - <<'P'
import http.server,socket,threading
class S(http.server.HTTPServer): address_family=socket.AF_INET6
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(s): s.send_response(200); s.end_headers(); s.wfile.write(b"ok\n")
    def log_message(*a): pass
try:
    s=S(("::1",8000),H); threading.Thread(target=s.serve_forever,daemon=True).start()
    import subprocess
    for u in ("http://::1:8000/","http://[::1]:8000/"):
        r=subprocess.run(["curl","-sS",u],capture_output=True,text=True); print("curl",u,"rc",r.returncode,(r.stdout+r.stderr).strip())
except OSError as e: print("kein IPv6:",e)
P
