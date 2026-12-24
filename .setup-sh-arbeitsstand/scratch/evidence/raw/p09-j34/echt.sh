#!/bin/bash
# J-34: Registrierung am echten UI-Programm, --network none. $1 = Arbeitsordner mit stack/.env, ui2.env; $2 = Worktree
W="$1"; WT="$2"; I=ghcr.io/wiki-mod/lancache-ng/ui:nightly
docker inspect --format 'Image {{index .RepoDigests 0}} revision {{index .Config.Labels "org.opencontainers.image.revision"}}' $I
rm -rf "$W/nginx"; cp -r "$WT/services/ui/nginx" "$W/nginx"
{ echo '// ===BEGIN ICANN DOMAINS==='; for i in $(seq 1 12000); do echo "a$i"; done; printf 'com\nnet\norg\nco.uk\nde\n'; echo '// ===END ICANN DOMAINS==='; echo '// ===BEGIN PRIVATE DOMAINS==='; echo '// ===END PRIVATE DOMAINS==='; } > "$W/nginx/public_suffix_list.dat"
K=0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef
C=$(docker run -d --rm --network none ${DNS_DA:+--add-host dns:127.0.0.1 --add-host proxy:127.0.0.1} --memory 600m --tmpfs /run --tmpfs /var/run/services-api --env-file "$W/ui2.env" -e SECONDARY_REGISTRATION_TOKEN=probe-token-0123456789 -e SNMP_COMMUNITY=$K -e PDNS_API_KEY=$K -e KEA_CTRL_TOKEN=$K -e DDNS_TSIG_KEY=MDEyMzQ1Njc4OWFiY2RlZjAxMjM0NTY3ODlhYmNkZWY= -v "$W/stack:/stack" -v "$W/nginx:/usr/share/lancache/nginx:ro" -v "$WT/services/dns/cdn-domains.txt:/usr/share/lancache/cdn-domains.txt:ro" -v "$WT/services/ui/src/templates:/templates:ro" -v "$WT/services/ui/src/lang:/lang:ro" -v "$WT/services/ui/src/static:/static:ro" $I 2>/dev/null)
[[ -z "${DNS_DA:-}" ]] || docker exec -d $C sh -c 'while :; do printf "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: 2\r\nConnection: close\r\n\r\n[]" | nc -l -p 8081 >/dev/null 2>&1; done'
sleep 12; docker exec $C netstat -ltn | tail -3
post() { local t0=$SECONDS; echo "--- $1"; docker exec $C wget -qO- -T ${FRIST:-20} --header 'Content-Type: application/json' --post-data "$2" http://127.0.0.1:8080/api/secondary/register 2>&1 | cut -c1-200 | sed -E 's/"(pdns_api_key|tsig_secret)":"[^"]*"/"\1":"…"/g'; echo; echo "  nach $((SECONDS-t0)) s"; echo "  .env: $(grep DNS_SECONDARIES "$W/stack/.env" || echo 'kein DNS_SECONDARIES')"; }
T='"token":"probe-token-0123456789"'
post "Vorschau" "{$T,\"name\":\"zwei\",\"preview\":true}"
post "Registrierung zwei 192.0.2.20" "{$T,\"name\":\"zwei\",\"address\":\"192.0.2.20\"}"
post "zweite Secondary drei 192.0.2.30" "{$T,\"name\":\"drei\",\"address\":\"192.0.2.30\"}"
post "zwei erneut, gleiche Adresse" "{$T,\"name\":\"zwei\",\"address\":\"192.0.2.20\"}"
post "zwei erneut, neue Adresse" "{$T,\"name\":\"zwei\",\"address\":\"192.0.2.21\"}"
post "falscher Token" "{\"token\":\"x\",\"name\":\"vier\",\"address\":\"192.0.2.40\"}"
docker logs $C 2>&1 | grep -v 'ui: stats' | tail -8 | cut -c1-300
docker stop -t 3 $C > /dev/null
