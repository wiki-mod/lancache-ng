# Probe C027 (E-0101 s4a): env_key_fill absent mit Quellschlüssel (2298) und set_optional_env_path_override_if_needed (2430/2436),
# Funktionen unverändert aus kopf.sh; Aufrufe wie I-0291@5569 und @5543. debian:trixie, --network none.
W=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0082-probe
cmp <(head -n 10358 "$W/setup.sh") "$W/kopf.sh" && echo "kopf.sh = head -n 10358 baseline"
sed -n 5569p "$W/setup.sh"; sed -n 5543p "$W/setup.sh"
docker run --rm --network none -v "$W:/r:ro" debian:trixie bash -c '
cd /r; set -- help; source ./kopf.sh >/dev/null 2>&1 || { echo "[kopf rc=$?]"; exit 1; }
d=/opt/t; f=$d/.env
zeige(){ echo "  .env:"; sed "s/^/    /" "$f"; }
echo "A: IP_HTTP nur in .env.local, UI_BIND_IP fehlt; Aufruf wie 5569 mit ip_http aus get_env_var (5396)"
rm -rf $d; mkdir -p $d; printf "%s\n" X=1 > "$f"; printf "%s\n" IP_HTTP=192.0.2.10 > "$f.local"
ip_http=$(get_env_var IP_HTTP "$f"); echo "  ip_http=[$ip_http]"
( env_key_fill UI_BIND_IP "$f" absent "$ip_http" IP_HTTP ) 2>&1 | sed "s/^/  out: /"; zeige
echo "B: PDNS_DIR=/srv/pdns nur in .env.local; Aufruf wie 5543 mit abweichendem Wunschpfad"
rm -rf $d; mkdir -p $d; printf "%s\n" X=1 > "$f"; printf "%s\n" PDNS_DIR=/srv/pdns > "$f.local"
( set_optional_env_path_override_if_needed PDNS_DIR /var/lib/x/pdns /var/lib/x/pdns "$f" ) 2>&1 | sed "s/^/  out: /"; zeige
echo "C: Gegenprobe B ohne .env.local"
rm -f "$f.local"; printf "%s\n" X=1 > "$f"
( set_optional_env_path_override_if_needed PDNS_DIR /var/lib/x/pdns /var/lib/x/pdns "$f" ) 2>&1 | sed "s/^/  out: /"; zeige
' 2>&1
