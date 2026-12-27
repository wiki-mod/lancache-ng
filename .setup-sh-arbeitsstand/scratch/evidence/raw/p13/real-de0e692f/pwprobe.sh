D=/opt/lancache-ng/nightly/deploy/prod; cd $D
IP=$(sed -n 's/^IP_HTTP=//p' .env); U=http://$IP:8080
code() { curl -s -o /dev/null -w '%{http_code} ' "$@"; }
hash_im_container() { docker exec LanCache-NG-ui sh -c 'tr "\0" "\n" < /proc/1/environ' | sed -n 's/^UI_AUTH_PASSWORD_HASH=//p' | cut -c1-9; }
zeige() { echo "$1: ohne/falsch/richtig: $(code $U/)$(code -u admin:falsch $U/)$(code -u admin:Probe-Klartext-77 $U/)| Hash in .env: $(sed -n 's/^UI_AUTH_PASSWORD_HASH=//p' .env | cut -c1-9) | im Container: $(hash_im_container) | Start: $(docker inspect -f '{{.State.StartedAt}}' LanCache-NG-ui | cut -c1-19)"; }
grep -E '^(UI_AUTH_USER|ALLOW_INSECURE_UI)=' .env
zeige vorher
sed -i '/^UI_AUTH_PASSWORD_HASH=/d;/^UI_AUTH_USER=/d;/^UI_AUTH_PASSWORD=/d' .env
printf 'UI_AUTH_USER=admin\nUI_AUTH_PASSWORD=Probe-Klartext-77\n' >> .env
/opt/lancache-ng/setup.sh update > /u.log 2>&1; echo "update Exit $?"
sed 's/Probe-Klartext-77/<geheim>/g' /u.log | grep -aE '✓|✗|⚠|▶' | cut -c1-150
zeige nachher
