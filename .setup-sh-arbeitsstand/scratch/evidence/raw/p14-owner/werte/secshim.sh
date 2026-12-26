# Shims für cmd_secondary: Netz, Images und Start entfallen; Registrierung wird protokolliert
STACK=/w/repo/deploy/prod
ensure_stack_requirements_installed() { :; }; assert_secondary_host_free() { :; }; install_missing_tools() { :; }
install_repo_follow_channel() { CHANNEL_CODE_DIR=/w/repo; CHANNEL_CODE_IN_PLACE=1; }
own_secondary_dir() { [[ -f $STACK/.env ]] && echo $STACK; return 0; }
secondary_register_post() { local -n o=$1; [[ "$6" = true ]] || echo "REGISTRIERT listen=$5" >> /w/log; o='{"primary_https":"'$PHTTPS'","image_registry":"ghcr.io","image_prefix":"wiki-mod/lancache-ng","image_channel":"nightly","image_tag":"nightly","pdns_api_key":"k1","tsig_name":"t1","zones":["lan"],"tsig_secret":"s1","primary":"'${PIP:-192.0.2.20}'","dns_local_reverse_zones":"1"}'; }
lancache_expected_image_pins() { local -n t=$1 r=$2; t=nightly; r=$(lancache_image_ref_vars | awk '{print $1"=ghcr.io/x/"$2":n"}'); }
assert_resolved_image_tag_platform_supported() { :; }; assert_prebuilt_image_platform_supported() { :; }
stack_up() { echo STACK_UP >> /w/log; }; started_stack_health_gate() { return 0; }; write_lancache_host_services() { HOST_SERVICES_AVAILABLE=0; }
channel_follows_images() { return 0; }
eval "real_$(declare -f stack_compose)"
stack_compose() { case " $* " in *" pull "*) return 0;; esac; real_stack_compose "$@"; }
export LANCACHE_IMAGE_CHANNEL=nightly
sec() { : > /w/log; ( set -e; cmd_secondary --primary http://192.0.2.20:8080 --token t --name sec1 "$@" ) > /w/o 2>&1 < /dev/null; echo "rc=$?"; strip < /w/o | grep -v level=warning | tail -${N:-3}; echo "Protokoll: $(tr '\n' ';' < /w/log)  .env: $([[ -f $STACK/.env ]] && echo geschrieben || echo keine)"; }
