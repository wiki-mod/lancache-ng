U=http://10.77.0.10:8080; curl -s -c /tmp/c $U/dhcp > /tmp/p; C=$(grep -oE 'csrf_token" value="[^"]*' /tmp/p | head -1 | sed 's/.*value="//')
[ -n "$C" ] || { echo "kein CSRF-Wert"; exit 1; }
if [ "$1" = felder ]; then python3 -c 1 2>/dev/null; awk '/action="\/dhcp\/static-add"/,/<\/form>/' /tmp/p | grep -oE 'name="[a-z_]*"|<option value="[^"]*"' | tr '\n' ' '; echo; exit; fi
curl -s -b /tmp/c -o /tmp/r -w "static-add %{http_code} %{redirect_url}\n" -H "Origin: $U" --data-urlencode csrf_token@<(printf %s "$C") "$@" $U/dhcp/static-add
