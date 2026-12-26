mkdir -p /w; source /q/lib.sh
STACK=/w/repo/deploy/prod; ip link set lo up; ip link add dummy0 type dummy; for a in 31 32; do ip addr add 192.0.2.$a/24 dev dummy0; done; ip link set dummy0 up
ensure_stack_requirements_installed() { :; }; assert_secondary_host_free() { :; }; install_missing_tools() { :; }
install_repo_follow_channel() { CHANNEL_CODE_DIR=/w/repo; CHANNEL_CODE_IN_PLACE=1; }
own_secondary_dir() { [[ -f $STACK/.env ]] && echo $STACK; return 0; }
secondary_register_post() { local -n o=$1; o='{"primary_https":"'$PHTTPS'","image_registry":"ghcr.io","image_prefix":"wiki-mod/lancache-ng","image_channel":"nightly","image_tag":"nightly","pdns_api_key":"k1","tsig_name":"t1","zones":["lan"],"tsig_secret":"s1","primary":"192.0.2.20","dns_local_reverse_zones":"1"}'; }
lancache_expected_image_pins() { local -n t=$1 r=$2; t=nightly; r=$(lancache_image_ref_vars | awk '{print $1"=ghcr.io/x/"$2":n"}'); }
assert_resolved_image_tag_platform_supported() { :; }; assert_prebuilt_image_platform_supported() { :; }
stack_up() { :; }; started_stack_health_gate() { return 0; }; write_lancache_host_services() { HOST_SERVICES_AVAILABLE=0; }
channel_follows_images() { return 0; }
eval "real_$(declare -f stack_compose)"
stack_compose() { case " $* " in *" pull "*) return 0;; esac; real_stack_compose "$@"; }
export LANCACHE_IMAGE_CHANNEL=nightly
fall() { echo "=== $1"; shift
 ( set -e; cmd_secondary --primary http://192.0.2.20:8080 --token t --name sec1 "$@" ) > /w/o 2>&1 < /dev/null; echo "rc=$?"; strip < /w/o | grep -iE 'error|warn|not |invalid|✗' | head -5
 [[ -f $STACK/.env ]] && { grep -E '^(LISTEN_IP|IP_HTTPS|DNS_HTTPS)' $STACK/.env
 compose_config_value $STACK $STACK/.env '.services.dns.ports[] | "\(.host_ip):\(.published)->\(.target)/\(.protocol)"' --arg x x 2>&1 | grep -v level=warning | sort; }; }
export LISTEN=192.0.2.31
PHTTPS="" fall "Primary ohne HTTPS" --listen-ip 192.0.2.31
PHTTPS="" fall "--rotate derselben Secondary" --rotate --listen-ip 192.0.2.31
sed -i 's/^LISTEN_IP_HTTPS=.*/LISTEN_IP_HTTPS=127.0.0.1/' $STACK/.env; grep -q ^DNS_HTTPS_HOST $STACK/.env || echo DNS_HTTPS_HOST_PORT= >> $STACK/.env
PHTTPS=192.0.2.21 fall "--rotate mit alter .env (127.0.0.1)" --rotate --listen-ip 192.0.2.31
rm $STACK/.env
PHTTPS=192.0.2.21 fall "eigene HTTPS-IP" --listen-ip 192.0.2.31 --listen-ip-https 192.0.2.32
rm $STACK/.env; echo "=== Vergleich: Primary ohne HTTPS"
printf 'DNS_REPLICATION_ROLE=primary\nIP_HTTP=192.0.2.20\nIP_HTTPS=\nLANCACHE_IMAGE_REGISTRY=r\nLANCACHE_IMAGE_PREFIX=p\nLANCACHE_IMAGE_TAG=t\n' > $STACK/.env; lancache_image_ref_vars | awk '{print $1"=x:n"}' >> $STACK/.env
compose_config_value $STACK $STACK/.env '.services.dns.ports[] | "\(.host_ip):\(.published)->\(.target)/\(.protocol)"' --arg x x 2>&1 | grep -v level=warning | sort
