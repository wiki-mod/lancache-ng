U=http://10.77.0.10:8080
curl -s -c /tmp/c $U/domains > /tmp/p; C=$(grep -oE 'csrf_token" value="[^"]*' /tmp/p | head -1 | sed 's/.*value="//')
post() { r=$1; shift; curl -s -b /tmp/c -o /tmp/r -w "$r %{http_code}\n" -H "Origin: $U" --data-urlencode csrf_token@<(printf %s "$C") "$@" $U$r; }
case $1 in
rec) post /domains/record-add --data-urlencode zone=lancache-ng.lan --data-urlencode name=$2 --data-urlencode record_type=A --data-urlencode content=$3 --data-urlencode ttl=300 ;;
form) curl -s -b /tmp/c $U/dhcp | grep -oE '<form[^>]*>|<(input|select|textarea)[^>]*name="[^"]*"[^>]*>' | sed 's/csrf_token" value="[^"]*/csrf_token" value="-/' | cut -c1-170 | head -70 ;;
esac
