# Nachbildung sot.yml Z. 86 (chronyd-Start) unter busybox sh; NTP_ENABLED aus dem Compose-Wert vorbelegt.
f=$1; NTP_ENABLED=$2
x="${NTP_ENABLED:-1}"; v=""; for g in "$f" "$f.local"; do if [ -r "$g" ] && grep -q "^NTP_ENABLED=" "$g"; then v="$(sed -n "s/^NTP_ENABLED=//p" "$g")"; fi; done; if [ -n "$v" ]; then x="${v##*[[:space:]]}"; fi
if [ "$x" = 0 -o "$x" = false ]; then echo "aus (x=$x)"; else echo "AN (x=$x)"; fi
