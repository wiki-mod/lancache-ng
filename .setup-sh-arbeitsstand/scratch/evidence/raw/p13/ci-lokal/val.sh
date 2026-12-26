# validate der CI ohne Anmeldung: Images des Kanals nightly, Stack aus diesem Baum
export CI_VALIDATE_SHARED_DIR=/opt/lancache_ng/tmp/val
load() { . .github/scripts/"$1"; }
load ci.sh; _ci_cmd_time_init; _ci_tmp_init; _ci_proxy_init; _ci_git_trust_init; ci_require_manifest; _ci_sot_load; _ci_debug_init
_ci_validate_host_tools || exit 2
cand=""; for s in $(ci_services); do d=$(_ci_channel_readback "$s" nightly) || exit 3; cand+="${cand:+$'\n'}$s=$d"; done
echo "KANDIDAT $cand"
_ci_validate_run "$cand"; echo "VALIDATE rc=$?"
