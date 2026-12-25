# f2.sh <ip>: Geheimnissuche, R14 restore, R6 update mit anderem Image, R7 Rückweg
. /root/lib.sh
A=$(ls -t /var/backups/lancache-ng/*issue-logs*.tar.zst | head -1); command -v zstd >/dev/null || apt-get install -y -qq zstd >/dev/null 2>&1 || apk add -q zstd; mkdir -p /root/x && zstd -dc "$A" | tar -xf - -C /root/x && echo "Dateien im Archiv: $(find /root/x -type f | wc -l)"
n=0; for k in $(grep -oE '^[A-Z_]*(TOKEN|KEY|PASSWORD|SECRET|HASH)[A-Z_]*' $E); do v=$(sed -n "s/^$k=//p" $E | tr -d "'\""); [ ${#v} -ge 8 ] || continue; n=$((n+1)); grep -rqF -- "$v" /root/x && echo "GEHEIMNIS $k im Archiv"; done; echo "gesucht: $n Geheimnisse"; rm -r /root/x
ls -t /var/backups/lancache-ng | head -5
B=$(ls -td /var/backups/lancache-ng/*config* /var/backups/lancache-ng/*backup* 2>/dev/null | head -1); echo "Sicherung $B"
cp $E /root/env.vor; sed -i 's/^CACHE_MAX_GB=.*/CACHE_MAX_GB=77/' $E; grep '^CACHE_MAX_GB' $E
f "R14 restore" $S restore "$B" ; cmp $E /root/env.vor && echo ".env wieder wie gesichert"; grep '^CACHE_MAX_GB' $E; echo "gesund $(g)"
ALT=$(docker buildx imagetools inspect ghcr.io/wiki-mod/lancache-ng/ui:latest --format '{{.Manifest.Digest}}'); NEU=$(sed -n 's/^LANCACHE_IMAGE_REF_UI=//p' $E); echo "neu ${NEU##*@}"; echo "alt $ALT"
sed -i "s|^LANCACHE_IMAGE_REF_UI=.*|LANCACHE_IMAGE_REF_UI=ghcr.io/wiki-mod/lancache-ng/ui@$ALT|" $E
f "R6 update auf anderes Image" $S update; [ "$(sed -n 's/^LANCACHE_IMAGE_REF_UI=//p' $E)" = "$NEU" ] && echo "Pin ist wieder nightly"; echo "gesund $(g)"
echo FERTIG
