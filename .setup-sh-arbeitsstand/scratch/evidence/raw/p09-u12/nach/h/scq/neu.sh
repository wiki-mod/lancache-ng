#!/bin/bash
copy_with_attributes() {
    # What: --content copies one file, through any link
    # Why: a .bak must hold the content, not a link to it
    # From: Issue #1683 | PR #2017
    if [[ "$1" = --content ]]; then
        cp -p -- "$2" "$3"
        return
    fi
    local src="$1" dst="$2"
    if [[ -d "$src" ]]; then
        mkdir -p "$dst" || die "Failed to create $dst (exit $?)."
        rsync -aH --numeric-ids "$src/" "$dst/"
    else
        mkdir -p "$(dirname "$dst")" || die "Failed to create the directory of $dst (exit $?)."
        rsync -aH --numeric-ids "$src" "$dst"
    fi
}
ensure_docker_userland_proxy() {
    local file want current new
    file=$(lancache_sot_value docker_daemon_json runtime) || exit $?
    want=$(lancache_sot_value docker_userland_proxy runtime) || exit $?
    current="unset"
    if [[ -f "$file" ]]; then
        current=$(jq -r 'if has("userland-proxy") then ."userland-proxy" | tostring else "unset" end' "$file") \
            || die "Cannot read $file as JSON (exit $?); Docker was not changed."
    fi
    [[ "$current" == "$want" ]] && return 0
    print_step "Docker userland-proxy: ${current} -> ${want}"
    # What: no init to restart Docker leaves it unchanged
    # Why: a file without a restart reads as done next run
    # From: Issue #1683
    if [[ -z "$(host_service_manager)" ]]; then
        print_warn "Neither systemd nor OpenRC runs here, so setup.sh cannot restart Docker; Docker unchanged. Set \"userland-proxy\": ${want} in $file and restart Docker yourself."
        return 0
    fi
    printf "  Docker restarts once; every container on this host restarts with it.\n"
    # What: no terminal leaves Docker as it is
    # Why: install, secondary, update run unattended too
    # From: Issue #1683 | PR #2017
    if ! terminal_available; then
        print_warn "No terminal: Docker unchanged. Run this setup.sh command again in a terminal to apply it."
        return 0
    fi
    confirm "Change it and restart Docker now?" "Y" || {
        print_warn "Skipped; Docker unchanged."
        return 0
    }
    local had_file=0
    mkdir -p -- "${file%/*}" || die "Cannot create ${file%/*} (exit $?)."
    if [[ -f "$file" ]]; then
        had_file=1
        copy_with_attributes --content "$file" "${file}.bak" || die "Cannot back up $file (exit $?)."
        new=$(jq --argjson v "$want" '."userland-proxy" = $v' "$file") \
            || die "Cannot update $file (exit $?); Docker was not changed."
    else
        new=$(jq -n --argjson v "$want" '{"userland-proxy": $v}') \
            || die "Cannot write $file (exit $?)."
    fi
    write_file_atomically "$file" 0644 <<< "$new" || die "Cannot replace $file (exit $?)."
    # What: a failed restart puts the old file back
    # Why: the setting and the running Docker must agree
    # From: Issue #1683
    if ! ( host_unit_action "$DOCKER_UNIT" restart ); then
        if [[ "$had_file" = 1 ]]; then
            copy_with_attributes --content "${file}.bak" "$file" || die "Docker did not restart, and putting ${file}.bak back failed (exit $?)."
        else
            rm -f -- "$file" || die "Docker did not restart, and removing the new $file failed (exit $?)."
        fi
        die "Docker did not restart; $file is as before. Check Docker, then rerun setup.sh."
    fi
    wait_for_docker_daemon "Docker does not answer after the restart; the old file is ${file}.bak"
    print_ok "Docker userland-proxy is ${want}"
}
migrate_legacy_ca() {
    local src env_file="$2" remove="${3:-0}" dest f to ca_file
    src=$(realpath -m "$1")
    [[ -f "$src/ca.crt" ]] || return 0
    dest=$(prod_state_dir_for_key CA_DIR "$env_file") || exit $?
    ca_file=$(prod_env_default CA_CERT_FILE) || exit $?
    mkdir -p "$dest" || die "Failed to create the CA state dir $dest (exit $?)."
    for f in "$src/ca."*; do
        # What: a legacy CA file's name in the SOT layout
        # Why: legacy names are fixed; the SOT owns the new
        # From: Issue #1683 | PR #1858
        case "${f##*/}" in
            ca.crt) to=$ca_file ;;
            ca.key) to=$(prod_env_default CA_KEY_FILE) || exit $? ;;
            ca.srl) to=$(prod_env_default CA_SERIAL_FILE) || exit $? ;;
            *) to=${f##*/} ;;
        esac
        if [[ ! -f "$dest/$ca_file" ]] || [[ ! -e "$dest/$to" ]]; then
            copy_with_attributes --content "$f" "$dest/$to" \
                || die "Failed to copy $f to $dest/$to (exit $?)."
        fi
        # What: the serial counter is not compared
        # Why: the running CA moves it on with each new cert
        # From: Issue #1683 | PR #1858
        if [[ "${f##*/}" = ca.srl ]]; then
            continue
        fi
        cmp -- "$f" "$dest/$to" \
            || die "Postcondition failed: $dest/$to is not the CA file $f; nothing counts as migrated."
    done
    # What: the source goes only after a good update
    # Why: a rollback to the old checkout still mounts it
    # From: Issue #1683 | PR #1858
    [[ "$remove" = 1 ]] || return 0
    rm -f -- "$src/ca."* || die "Failed to remove the legacy CA in $src (exit $?)."
    remove_empty_dirs_up "${src%/*}" "${src##*/}"
    print_ok "CA moved from $src to $dest"
}
merge_retired_ui_settings() {
    local install_dir="$1" env_file="$2" mode="$3" volume name raw seen line key value count=0 rc=0
    if ! command_available docker; then
        print_skip "Reading the old Admin UI settings: docker is not available"
        return 0
    fi
    volume=$(compose_config_value "$install_dir" "$env_file" --volume ui-data) || exit $?
    # What: an absent ui-data volume has nothing to merge
    # Why: a missing volume is no error
    # From: Issue #1683 | PR #2017
    docker_volume_exists "$volume" || rc=$?
    [[ "$rc" -ne 1 ]] || return 0
    [[ "$rc" -eq 0 ]] || die "Cannot check the Docker volume $volume; the old Admin UI settings were not read."
    name=$(prod_env_default UI_SETTINGS_FILE_RETIRED) || exit $?
    name="${name##*/}"
    # What: the file and its copy from the last merge
    # Why: only lines the old ui changed since are new
    # From: Issue #1683 | PR #2017
    raw=$(volume_file "$volume" "$name") \
        || die "Failed to read the old Admin UI settings from Docker volume $volume (exit $?)."
    [[ -n "$raw" ]] || return 0
    seen=$(volume_file "$volume" "$name.merged") \
        || die "Failed to read the last merged Admin UI settings from Docker volume $volume (exit $?)."
    # What: install keeps its answers; update merges
    # Why: "Overwrite? y" means the wizard answers count
    # From: Issue #1683 | PR #2017
    if [[ "$mode" = merge ]]; then
        # What: every value is checked first, then written
        # Why: a stop on a later line must not half-merge
        # From: Issue #1683 | PR #2017
        local -a merge_keys=() merge_values=()
        local i
        while IFS= read -r line; do
            [[ "$line" == *=* ]] || continue
            list_has "$line" "$seen" && continue
            key="${line%%=*}"
            value="${line#*=}"
            # What: old ui key names and the raw PHC hash
            # Why: the .env holds UI_AUTH_* and bars "$"
            # From: Issue #1683 | PR #2017
            case "$key" in
                UI_USER) key=UI_AUTH_USER ;;
                UI_PASSWORD_HASH)
                    key=UI_AUTH_PASSWORD_HASH
                    if [[ "$value" == '$'* ]]; then
                        value=$(phc_env_form "$value") \
                            || die "Failed to encode the Admin UI password hash (exit $?)."
                    fi
                    ;;
            esac
            # What: names the key, not its value, and a fix
            # Why: the old ui file allowed what .env bars
            # From: Issue #1683 | PR #2017
            env_value_is_safe "$value" \
                || die "The Admin UI setting $key holds a character the .env cannot keep (${ENV_UNSAFE_CHARS_TEXT}). Change it in the Admin UI of the running version, then rerun setup.sh update."
            validate_env_value "$key" "$value"
            merge_keys+=("$key")
            merge_values+=("$value")
        done <<< "$raw"
        for i in "${!merge_keys[@]}"; do
            set_env_key "${merge_keys[i]}" "${merge_values[i]}" "$env_file"
            count=$((count + 1))
        done
        [[ "$count" -eq 0 ]] || print_ok "Merged $count Admin UI setting(s) from $name into $env_file"
    fi
    # What: the copy marks this state as merged
    # Why: the next run merges only later changes
    # From: Issue #1683 | PR #2017
    local dir
    dir=$(volume_dir "$volume") || exit $?
    cmp -s "$dir/$name" "$dir/$name.merged" || copy_with_attributes --content "$dir/$name" "$dir/$name.merged" \
        || die "Failed to mark the old Admin UI settings as merged in $volume (exit $?)."
}
switch_channel_dir_and_resume() {
    local install_dir="$1" repo_dir="$2" channel="$3" target="$4" dir link old="" f
    local -a files=("${CHANNEL_STACK_FILES[@]}")
    dir=$(channel_code_dir "$channel") || exit $?
    link=$(channel_active_link) || exit $?
    [[ ! -e "$dir/.git" ]] || old=$(checkout_head "$dir") || exit $?
    print_step "Moving the stack to $dir (channel $channel)"
    # What: old copies of the stack files leave first
    # Why: the running stack owns them; a copy is redone
    # From: Issue #1683 | PR #1858
    for f in "${files[@]}"; do
        rm -f -- "$dir/$PROD_STACK_REL/$f" || die "Failed to remove $dir/$PROD_STACK_REL/$f (exit $?)."
    done
    ensure_channel_checkout "$dir" "$target"
    for f in "${files[@]}"; do
        # What: a .env that is a template stays behind
        # Why: beside it, .env.local would win forever
        # From: Issue #1683 | PR #2020
        [[ "$f" != .env || "$_UPDATE_ENV_FILE" = "$install_dir/.env" ]] || continue
        [[ -f "$install_dir/$f" ]] || continue
        with_env_lock "${_UPDATE_ENV_FILE}" copy_with_attributes --content "${install_dir}/${f}" "${dir}/${PROD_STACK_REL}/${f}" \
            || die "Failed to copy $install_dir/$f to $dir/$PROD_STACK_REL (exit $?)."
    done
    # What: the copied .env names the new channel
    # Why: else the next update moves the stack back
    # From: Issue #1683 | PR #1858
    set_env_key LANCACHE_IMAGE_CHANNEL "$channel" "$dir/$PROD_STACK_REL/${_UPDATE_ENV_FILE##*/}"
    set_active_channel_dir "$dir"
    print_ok "Stack settings copied to $dir; continuing with its setup.sh"
    # What: the switch is undone by the link, not by git
    # Why: the old dir keeps its code; rollback starts it
    # From: Issue #1683 | PR #1858
    export_update_resume_state "$dir" "" ""
    export LANCACHE_UPDATE_SWITCHED_FROM="$repo_dir" LANCACHE_UPDATE_FROM_INSTALL="$install_dir"
    [[ -n "$old" ]] || print_ok "New channel dir $dir"
    exec_setup_sh "$link/setup.sh" "the stack was not changed." update "$link/$PROD_STACK_REL"
}
migrate_env_for_update() (
    # What: keeps a valid tag when preserve_image_tag is 1
    # Why: restore must not re-resolve a rolled-back tag
    # From: Issue #1683 | PR #1858
    local install_dir="$1" preserve_image_tag="${2:-0}" env_file dhcp_enabled dhcp_mode https_on
    local dhcp_proxy_interface dhcp_proxy_router dhcp_ntp_servers dhcp_proxy_domain
    local dhcp_proxy_boot_filename dhcp_proxy_boot_server dhcp_relay_local_addr
    local dhcp_proxy_pxe_boot_server dhcp_proxy_pxe_boot_filename_bios dhcp_proxy_pxe_boot_filename_uefi
    local cache_dir cache_max_gb cache_max_size cache_gb ip_https ui_password ui_password_hash ui_user
    local compose_profiles dhcp_dns_primary dhcp_dns_secondary dhcp_subnet_start ip_http upstream_dhcp_ip
    local state_keys state_key state_sub state_sub_dir legacy_path
    local state_dir ui_session_ttl legacy_ca_root
    local legacy_cache_http legacy_cache_https existing_image_tag
    local required_keys required_key required_value
    local -a required_key_list=()
    local lancache_image_registry lancache_image_prefix lancache_image_channel lancache_image_tag
    env_file=$(runtime_env_file_for_install_dir "$install_dir") || exit $?

    [[ -f "$env_file" ]] \
        || die "Missing $env_file. Cannot update safely because local runtime configuration is not available."
    note_env_overrides "$env_file"

    # What: a failed run puts the original .env back
    # Why: no failed check may leave .env half-written
    # From: Issue #1683 | PR #1858
    migrate_target="$env_file" migrate_done=0 migrate_snapshot_ok=0
    migrate_snapshot=$(mktemp "$(dirname "$env_file")/.$(basename "$env_file").before.XXXXXX") \
        || die "Cannot snapshot $env_file before the update (exit $?)."
    trap migrate_env_restore EXIT
    with_env_lock "${env_file}" copy_with_attributes --content "${env_file}" "${migrate_snapshot}" || die "Cannot snapshot ${env_file} (exit $?)."
    migrate_snapshot_ok=1

    print_step "Checking runtime .env"

    env_key_or_old_name "$env_file" move
    require_env_value_for_update IP_HTTP "$env_file"
    # What: the second LAN IP only with HTTPS mode on
    # Why: HTTPS is optional; HTTP mode runs on one IP
    # From: Issue #1683 | PR #1858
    ip_http=$(get_env_var IP_HTTP "${env_file}" last only) || exit $?
    https_on=$(get_env_var HTTPS_ENABLED "${env_file}" last only) || exit $?
    https_on=$(bool_word HTTPS_ENABLED "${https_on}") || exit $?
    if [[ "${https_on}" = 1 ]]; then
        require_env_value_for_update IP_HTTPS "$env_file"
        ip_https=$(get_env_var IP_HTTPS "${env_file}" last only) || exit $?
        require_separate_lan_ips "$ip_http" "$ip_https"
    fi

    # What: resolves and checks the image tag first
    # Why: a platform failure leaves other keys untouched
    # From: Issue #1683 | PR #1858
    lancache_image_registry=$(resolve_lancache_image_registry "$env_file") || exit $?
    lancache_image_prefix=$(resolve_lancache_image_prefix "$env_file") || exit $?
    lancache_image_channel=$(resolve_lancache_image_channel "$env_file") || exit $?
    existing_image_tag=$(get_env_var LANCACHE_IMAGE_TAG "${env_file}" last only) || exit $?
    # What: a short v0.3 sha- pin leaves .env, not the run
    # Why: AG-REL-015 needs 40 hex; the channel picks images
    # From: Issue #1683
    if [[ "$existing_image_tag" == sha-* ]] && ! is_commit_image_tag "$existing_image_tag"; then
        remove_env_key LANCACHE_IMAGE_TAG "$env_file"
        print_warn "Dropped the short image pin LANCACHE_IMAGE_TAG=$existing_image_tag; the channel picks the images."
        existing_image_tag=""
    fi
    local lancache_image_refs="" keep_image_refs=0 archived_refs
    archived_refs=$(lancache_image_refs_in_env "$env_file") || exit $?
    local stack_channels
    stack_channels=$(lancache_release_rows channel) || exit $?
    if [[ "$preserve_image_tag" = "1" ]] \
        && { is_commit_image_tag "$existing_image_tag" || is_release_tag "$existing_image_tag"; }; then
        # What: keeps the archived immutable tag as-is
        # Why: re-resolving would pull the bad channel image
        # From: Issue #1683 | PR #1858
        validate_lancache_image_tag "$existing_image_tag"
        lancache_image_tag="$existing_image_tag"
        lancache_image_refs=$(lancache_image_refs_for_tag "$env_file" "$lancache_image_tag") \
            || die "Cannot name the images of ${lancache_image_tag} for ${env_file}; it stays unchanged (exit $?)."
    elif [[ "$preserve_image_tag" = "1" && -n "$existing_image_tag" && -n "$archived_refs" ]] \
        && list_has "$existing_image_tag" "$stack_channels"; then
        # What: a restore keeps archived channel pins
        # Why: re-resolving pulls the current stack
        # From: Issue #1683 | PR #1858
        lancache_image_tag="$existing_image_tag"
        keep_image_refs=1
    else
        # What: re-derives the channel from the tag itself
        # Why: no channel write to .env is needed first
        # From: Issue #1683 | PR #1858
        lancache_expected_image_pins lancache_image_tag lancache_image_refs "$env_file"
    fi
    # What: a restore skips the registry platform check
    # Why: pins were checked once; a rollback needs no GHCR
    # From: Issue #1683 | PR #1858
    if [[ "$preserve_image_tag" != "1" ]]; then
        assert_resolved_image_tag_platform_supported \
            "$lancache_image_registry" "$lancache_image_prefix" "$lancache_image_tag"
    fi
    env_key_fill LANCACHE_IMAGE_REGISTRY "$env_file" empty "$lancache_image_registry"
    env_key_fill LANCACHE_IMAGE_PREFIX "$env_file" empty "$lancache_image_prefix"
    env_key_fill LANCACHE_IMAGE_CHANNEL "$env_file" empty "$lancache_image_channel"
    # What: a former channel name in .env becomes current
    # Why: a former name has no stack tag of its own
    # From: Issue #1683 | PR #1858
    local env_channel current_channel
    env_channel=$(get_env_var LANCACHE_IMAGE_CHANNEL "${env_file}" last only) || exit $?
    current_channel=$(lancache_stack_pointer_channel_for "$env_channel") || exit $?
    if [[ "$current_channel" != "$env_channel" ]]; then
        set_env_key LANCACHE_IMAGE_CHANNEL "$current_channel" "$env_file"
        print_ok "LANCACHE_IMAGE_CHANNEL=$env_channel is now $current_channel in $env_file"
    fi
    set_env_key LANCACHE_IMAGE_TAG "$lancache_image_tag" "$env_file"
    [[ "$keep_image_refs" = "1" ]] || write_lancache_image_refs "$env_file" "$lancache_image_refs"
    adopt_moved_config_prod_keys "$install_dir" "$env_file" copy
    # What: drops NATS, Netdata and cachehamster URL keys.
    # Why: no reader; after the adopt, which copies one in.
    # From: Issue #1683 | PR #2020
    local retired
    for retired in NATS_DNS_REPLICA_USER NATS_DNS_REPLICA_PASSWORD \
        NATS_UI_PASSWORD NATS_DNS_WRITER_PASSWORD NATS_CALLOUT_PASSWORD \
        NATS_SYS_PASSWORD NATS_BIND_IP NATS_ADVERTISE_URL NATS_DATA_DIR \
        NATS_CONF_DIR NETDATA_ALARM_TOKEN CACHEHAMSTER_URLS; do
        remove_env_key "$retired" "$env_file"
    done
    # What: config/prod may bring back SSL_ENABLED
    # Why: the adopted old name moves like any other
    # From: Issue #1683 | PR #1912
    env_key_or_old_name "$env_file" move
    # What: old ui settings merge once names and pins exist
    # Why: the merge asks compose, which needs a full .env
    # From: Issue #1683 | PR #2017
    merge_retired_ui_settings "$install_dir" "$env_file" merge

    # What: validates an operator TTL; default is the SOT
    # Why: .env never repeats a runtime.defaults value
    # From: Issue #1683 | PR #1912
    ui_session_ttl=$(get_env_var UI_SESSION_TTL_SECONDS "$env_file") || exit $?
    [[ -z "$ui_session_ttl" ]] || validate_ui_session_ttl_seconds "$ui_session_ttl" "$env_file"

    # What: an install without the key gets auto-update off
    # Why: the user never agreed; a SOT change must not
    # From: Issue #1683 | PR #1912
    env_key_fill AUTO_UPDATE_ENABLED "$env_file" empty "0"

    state_dir=$(install_state_root "$install_dir" "$env_file") \
        || die "Cannot resolve the state root of $install_dir (exit $?)."
    env_key_fill LANCACHE_STATE_DIR "$env_file" empty "$state_dir"

    # What: CACHE_DIR is the canonical cache path
    # Why: legacy split cache keys must collapse into it
    # From: Issue #1683 | PR #1858
    cache_dir=$(get_env_var CACHE_DIR "${env_file}" last only) || exit $?
    legacy_cache_http=$(get_env_var CACHE_DIR_STANDARD "${env_file}" last only) || exit $?
    legacy_cache_https=$(get_env_var CACHE_DIR_SSL "${env_file}" last only) || exit $?
    if [[ -z "$cache_dir" ]]; then
        if [[ -n "$legacy_cache_http" && -n "$legacy_cache_https" && "$legacy_cache_http" != "$legacy_cache_https" ]]; then
            die "CACHE_DIR_STANDARD and CACHE_DIR_SSL point to different paths in $env_file. Set CACHE_DIR to one shared cache directory before rerunning setup.sh update. The update will not keep two cache directories."
        fi

        cache_dir="${legacy_cache_http:-$legacy_cache_https}"
    fi
    if [[ -z "$cache_dir" ]]; then
        cache_dir=$(prod_state_dir_for_key CACHE_DIR "" "$state_dir") || exit $?
        cache_dir=$(legacy_dir_or_default "$(legacy_state_path cache)" "$cache_dir")
    fi
    set_env_key CACHE_DIR "$cache_dir" "$env_file"
    remove_env_key CACHE_DIR_STANDARD "$env_file"
    remove_env_key CACHE_DIR_SSL "$env_file"

    # What: PDNS_DIR was PDNS_STANDARD_DIR; data stays
    # Why: moving the key must not move the zone data.
    # From: Issue #1683 | PR #1912
    pdns_default=$(prod_state_dir_for_key PDNS_DIR "" "$state_dir") || exit $?
    if [[ -z "$(get_env_var PDNS_DIR "${env_file}" nonempty only)" && -d "${state_dir}/${LEGACY_PDNS_SUBDIR}" && ! -d "${pdns_default}" ]]; then
        set_env_key PDNS_DIR "$state_dir/$LEGACY_PDNS_SUBDIR" "$env_file"
    fi

    # What: derives state dirs from the legacy root
    # Why: one state contract for update and upgrades
    # From: Issue #1683 | PR #1858
    state_keys=$(prod_state_keys) || die "Cannot list the state keys of the SOT (exit $?)."
    while IFS= read -r state_key; do
        state_sub=$(prod_state_subdir "$state_key") \
            || die "Cannot read the default directory of $state_key (exit $?)."
        [[ "$state_key" != CACHE_DIR ]] || continue
        state_sub_dir="$state_dir/$state_sub"
        if list_has "$state_sub" "${LEGACY_STATE_CHILDREN[@]}"; then
            legacy_path=$(legacy_state_path "$state_sub") || exit $?
            state_sub_dir=$(legacy_dir_or_default "$legacy_path" "$state_sub_dir") || exit $?
        fi
        set_optional_env_path_override_if_needed "$state_key" "$state_sub_dir" "$state_dir/$state_sub" "$env_file"
    done <<< "$state_keys"
    # What: the checkout CA becomes the CA state dir
    # Why: the old compose mounted ../../certs
    # From: Issue #1683 | PR #1912
    legacy_ca_root=$(legacy_repo_root "$install_dir") || exit $?
    migrate_legacy_ca "$legacy_ca_root/certs" "$env_file"

    # What: a user cache size fills its missing partner key
    # Why: no size set means the SOT default; none is copied
    # From: Issue #1683 | PR #1912
    cache_max_size=$(get_env_var CACHE_MAX_SIZE "${env_file}" nonempty only) || exit $?
    cache_max_gb=$(get_env_var CACHE_MAX_GB "${env_file}" nonempty only) || exit $?
    if cache_gb=$(cache_size_gb_from_env "${cache_max_size:-$cache_max_gb}"); then
        env_key_fill CACHE_MAX_GB "$env_file" empty "$cache_gb"
    fi
    # What: a broken CACHE_MEM_MB is removed, not replaced
    # Why: the image then takes the SOT default itself
    # From: Issue #1683 | PR #1912
    drop_non_positive_env_key CACHE_MEM_MB "$env_file"
    # What: kept cache days below 1 are removed
    # Why: 0 empties the cache; the setting needs >= 1
    # From: Issue #1683 | PR #2020
    drop_non_positive_env_key CACHE_VALID_DAYS "$env_file"
    migrate_proxy_security_mode_for_update "$env_file"
    migrate_dhcp_mode_for_update "$env_file"
    env_key_fill UI_BIND_IP "$env_file" absent "$ip_http" IP_HTTP

    # What: drops the retired global logging switch
    # Why: the Admin UI holds one switch per service
    # From: Issue #1683 | PR #1912
    remove_env_key LOGGING_ENABLED "$env_file"

    compose_profiles=$(get_env_var COMPOSE_PROFILES "${env_file}" last only) || exit $?
    dhcp_enabled=$(get_env_var DHCP_ENABLED "${env_file}" last only) || exit $?
    dhcp_mode=$(get_env_var DHCP_MODE "${env_file}" last only) || exit $?
    dhcp_mode=${dhcp_mode:-${DHCP_MODE:-}}
    # What: 1.x "1", profiles or DHCP_ENABLED give the mode
    # Why: an empty or unknown value must still converge
    # From: Issue #1683 | PR #1912
    if [[ "${dhcp_mode}" = "1" ]]; then
        dhcp_mode=kea
    elif ! is_valid_dhcp_mode "$dhcp_mode"; then
        if [[ ",$compose_profiles," = *,dhcp-proxy,* ]]; then
            dhcp_mode="dnsmasq-proxy"
        elif [[ ",$compose_profiles," = *,dhcp-kea,* || "$dhcp_enabled" = "1" ]]; then
            dhcp_mode="kea"
        else
            dhcp_mode="off"
        fi
    fi

    set_env_key DHCP_MODE "$dhcp_mode" "$env_file"
    # What: drops the 1.x Kea switch after it was read
    # Why: DHCP_MODE owns the choice; nothing reads the key
    # From: Issue #1683 | PR #1912
    remove_env_key DHCP_ENABLED "$env_file"
    dhcp_subnet_start=$(get_env_var DHCP_SUBNET_START "${env_file}" last only) || exit $?
    dhcp_dns_primary=$(get_env_var DHCP_DNS_PRIMARY "${env_file}" last only) || exit $?
    dhcp_dns_secondary=$(get_env_var DHCP_DNS_SECONDARY "${env_file}" last only) || exit $?
    upstream_dhcp_ip=$(get_env_var UPSTREAM_DHCP_IP "${env_file}" last only) || exit $?
    dhcp_relay_local_addr=$(get_env_var DHCP_RELAY_LOCAL_ADDR "${env_file}" last only) || exit $?
    dhcp_proxy_interface=$(get_env_var DHCP_PROXY_INTERFACE "${env_file}" last only) || exit $?
    dhcp_proxy_router=$(get_env_var DHCP_PROXY_ROUTER "${env_file}" last only) || exit $?
    dhcp_ntp_servers=$(get_env_var DHCP_NTP_SERVERS "${env_file}" last only) || exit $?
    dhcp_proxy_domain=$(get_env_var DHCP_PROXY_DOMAIN "${env_file}" last only) || exit $?
    dhcp_proxy_boot_filename=$(get_env_var DHCP_PROXY_BOOT_FILENAME "${env_file}" last only) || exit $?
    dhcp_proxy_boot_server=$(get_env_var DHCP_PROXY_BOOT_SERVER "${env_file}" last only) || exit $?
    dhcp_proxy_pxe_boot_server=$(get_env_var DHCP_PROXY_PXE_BOOT_SERVER "${env_file}" last only) || exit $?
    dhcp_proxy_pxe_boot_filename_bios=$(get_env_var DHCP_PROXY_PXE_BOOT_FILENAME_BIOS "${env_file}" last only) || exit $?
    dhcp_proxy_pxe_boot_filename_uefi=$(get_env_var DHCP_PROXY_PXE_BOOT_FILENAME_UEFI "${env_file}" last only) || exit $?

    case "$dhcp_mode" in
        dnsmasq-proxy)
            # What: an empty subnet start stays empty
            # Why: dnsmasq_conf::proxy_range owns blank
            # From: Issue #1683 | PR #2017
            [[ -z "$dhcp_subnet_start" ]] || is_dnsmasq_subnet_start "$dhcp_subnet_start" \
                || die "DHCP_MODE=dnsmasq-proxy has an invalid DHCP_SUBNET_START in $env_file. Set a network address ending in .0, or leave it empty for the LAN of IP_HTTP, then rerun setup.sh update."
            # What: an empty primary/secondary stays empty
            # Why: dhcp::dns_addrs owns the rule for empty
            # From: Issue #1683 | PR #1912
            [[ -z "$dhcp_dns_primary" ]] || is_valid_ipv4 "$dhcp_dns_primary" \
                || die "DHCP_MODE=dnsmasq-proxy has invalid DHCP_DNS_PRIMARY in $env_file. Set a valid IPv4 address or leave it empty (the services then use IP_HTTP)."
            [[ -z "$dhcp_dns_secondary" ]] || is_valid_ipv4 "$dhcp_dns_secondary" \
                || die "DHCP_MODE=dnsmasq-proxy has invalid DHCP_DNS_SECONDARY in $env_file. Set a valid IPv4 address or leave it empty (then clients get only the primary DNS)."
            # What: optional fields are checked when set
            # Why: empty means the option is not used
            # From: Issue #1683 | PR #1858
            [[ -z "$dhcp_proxy_interface" ]] || is_valid_dhcp_proxy_interface "$dhcp_proxy_interface" \
                || die "DHCP_PROXY_INTERFACE in $env_file must be a valid interface name (letters, digits, '.', '-', '_') or empty."
            [[ -z "$dhcp_proxy_router" ]] || is_valid_ipv4 "$dhcp_proxy_router" \
                || die "DHCP_PROXY_ROUTER in $env_file must be a valid IPv4 address or empty."
            [[ -z "$dhcp_ntp_servers" ]] || is_valid_dhcp_ntp_list "$dhcp_ntp_servers" \
                || die "DHCP_NTP_SERVERS in $env_file must be a comma-separated list of IPv4 addresses or host names."
            [[ -z "$dhcp_proxy_domain" ]] || is_valid_dns_name "$dhcp_proxy_domain" \
                || die "DHCP_PROXY_DOMAIN in $env_file must be a valid DNS domain name or empty."
            [[ -z "$dhcp_proxy_boot_filename" ]] || is_valid_dhcp_proxy_boot_filename "$dhcp_proxy_boot_filename" \
                || die "DHCP_PROXY_BOOT_FILENAME in $env_file must not contain whitespace, commas, or other characters unsafe in a .env value (${ENV_UNSAFE_CHARS_TEXT})."
            [[ -z "$dhcp_proxy_boot_server" ]] || is_valid_ipv4 "$dhcp_proxy_boot_server" \
                || die "DHCP_PROXY_BOOT_SERVER in $env_file must be a valid IPv4 address or empty."
            [[ -z "$dhcp_proxy_pxe_boot_server" ]] || is_valid_ipv4 "$dhcp_proxy_pxe_boot_server" \
                || die "DHCP_PROXY_PXE_BOOT_SERVER in $env_file must be a valid IPv4 address or empty."
            [[ -z "$dhcp_proxy_pxe_boot_filename_bios" ]] || is_valid_dhcp_proxy_boot_filename "$dhcp_proxy_pxe_boot_filename_bios" \
                || die "DHCP_PROXY_PXE_BOOT_FILENAME_BIOS in $env_file must not contain whitespace, commas, or other characters unsafe in a .env value (${ENV_UNSAFE_CHARS_TEXT})."
            [[ -z "$dhcp_proxy_pxe_boot_filename_uefi" ]] || is_valid_dhcp_proxy_boot_filename "$dhcp_proxy_pxe_boot_filename_uefi" \
                || die "DHCP_PROXY_PXE_BOOT_FILENAME_UEFI in $env_file must not contain whitespace, commas, or other characters unsafe in a .env value (${ENV_UNSAFE_CHARS_TEXT})."
            # What: PXE needs both server and filename
            # Why: update is unattended; never clears input
            # From: Issue #1683 | PR #1858
            if [[ -n "$dhcp_proxy_pxe_boot_server" ]] \
                && ! pxe_boot_pointer_answers_are_complete "$dhcp_proxy_pxe_boot_server" "$dhcp_proxy_pxe_boot_filename_bios" "$dhcp_proxy_pxe_boot_filename_uefi"; then
                die "DHCP_PROXY_PXE_BOOT_SERVER is set in $env_file but neither DHCP_PROXY_PXE_BOOT_FILENAME_BIOS nor DHCP_PROXY_PXE_BOOT_FILENAME_UEFI is; PXE boot-pointer support needs at least one boot filename to activate. Set one of them, or clear DHCP_PROXY_PXE_BOOT_SERVER, then re-run update."
            elif [[ -z "$dhcp_proxy_pxe_boot_server" && ( -n "$dhcp_proxy_pxe_boot_filename_bios" || -n "$dhcp_proxy_pxe_boot_filename_uefi" ) ]]; then
                die "A DHCP_PROXY_PXE_BOOT_FILENAME_* value is set in $env_file but DHCP_PROXY_PXE_BOOT_SERVER is empty; PXE boot-pointer support needs a boot server to activate. Set DHCP_PROXY_PXE_BOOT_SERVER, or clear both boot filename values, then re-run update."
            fi
            ;;
        dnsmasq-relay)
            # What: needs upstream IP; empty local IP kept
            # Why: dnsmasq_conf::render owns the blank case
            # From: Issue #1683 | PR #2017
            [[ -z "$dhcp_relay_local_addr" ]] || is_valid_ipv4 "$dhcp_relay_local_addr" \
                || die "DHCP_MODE=dnsmasq-relay has an invalid DHCP_RELAY_LOCAL_ADDR in $env_file. Set this relay's own IPv4 on the client network, or leave it empty for IP_HTTP, then rerun setup.sh update."
            is_valid_ipv4 "$upstream_dhcp_ip" \
                || die "DHCP_MODE=dnsmasq-relay requires the upstream DHCP server IPv4 in UPSTREAM_DHCP_IP in $env_file. Set it, then rerun setup.sh update."
            ;;
        *)
            is_valid_ipv4 "$dhcp_subnet_start" || dhcp_subnet_start=""
            is_valid_ipv4 "$dhcp_dns_primary" || dhcp_dns_primary=""
            is_valid_ipv4 "$dhcp_dns_secondary" || dhcp_dns_secondary=""
            is_valid_ipv4 "$upstream_dhcp_ip" || upstream_dhcp_ip=""
            ;;
    esac

    set_env_key DHCP_SUBNET_START "$dhcp_subnet_start" "$env_file"
    set_env_key DHCP_DNS_PRIMARY "$dhcp_dns_primary" "$env_file"
    set_env_key DHCP_DNS_SECONDARY "$dhcp_dns_secondary" "$env_file"
    set_env_key UPSTREAM_DHCP_IP "$upstream_dhcp_ip" "$env_file"
    set_env_key DHCP_RELAY_LOCAL_ADDR "$dhcp_relay_local_addr" "$env_file"
    set_env_key DHCP_PROXY_INTERFACE "$dhcp_proxy_interface" "$env_file"
    set_env_key DHCP_PROXY_ROUTER "$dhcp_proxy_router" "$env_file"
    set_env_key DHCP_NTP_SERVERS "$dhcp_ntp_servers" "$env_file"
    set_env_key DHCP_PROXY_DOMAIN "$dhcp_proxy_domain" "$env_file"
    set_env_key DHCP_PROXY_BOOT_FILENAME "$dhcp_proxy_boot_filename" "$env_file"
    set_env_key DHCP_PROXY_BOOT_SERVER "$dhcp_proxy_boot_server" "$env_file"
    set_env_key DHCP_PROXY_PXE_BOOT_SERVER "$dhcp_proxy_pxe_boot_server" "$env_file"
    set_env_key DHCP_PROXY_PXE_BOOT_FILENAME_BIOS "$dhcp_proxy_pxe_boot_filename_bios" "$env_file"
    set_env_key DHCP_PROXY_PXE_BOOT_FILENAME_UEFI "$dhcp_proxy_pxe_boot_filename_uefi" "$env_file"

    # What: generates empty or placeholder SOT secrets
    # Why: real operator values are preserved
    # From: Issue #1683 | PR #1858
    secret_rows=$(managed_secret_rows stack) || exit $?
    while read -r secret_key _; do
        ensure_secret_env_key "$secret_key" "$env_file" stack
    done <<< "$secret_rows"

    # What: role profile in, retired project profiles out
    # Why: old installs lack the role, list dhcp-kea, ntp
    # From: Issue #1683 | PR #1912
    set_compose_profiles "$install_dir" "$env_file"

    # What: UI auth is user-chosen; user needs a password
    # Why: unset user and password mean insecure UI
    # From: Issue #1683 | PR #1858
    env_key_fill UI_AUTH_USER "$env_file" absent ""
    env_key_fill UI_AUTH_PASSWORD_HASH "$env_file" absent ""
    ui_user=$(get_env_var UI_AUTH_USER "${env_file}" last only) || exit $?
    ui_password=$(get_env_var UI_AUTH_PASSWORD "${env_file}" last only) || exit $?
    ui_password_hash=$(get_env_var UI_AUTH_PASSWORD_HASH "${env_file}" last only) || exit $?

    # What: an install without UI login keeps running open
    # Why: an open install stays open; others use the SOT
    # From: Issue #1683 | PR #1912
    if [[ -z "$ui_user" && -z "$ui_password" && -z "$ui_password_hash" ]]; then
        env_key_fill ALLOW_INSECURE_UI "$env_file" absent true
    fi

    # What: every SOT-required key holds a value by now
    # Why: an empty required key breaks the stack at up
    # From: Issue #1683 | PR #1912
    required_keys=$(lancache_sot_value setup_required_repairs validation) || exit $?
    list_items_into required_key_list "$required_keys"
    for required_key in "${required_key_list[@]}"; do
        required_value=$(get_env_var "$required_key" "$env_file") || exit $?
        [[ -n "$required_value" ]] \
            || die "Required key $required_key is still empty in $env_file after the update."
    done

    print_ok ".env is complete for the current deploy/prod template"
    migrate_done=1
    adopt_moved_config_prod_keys "$install_dir" "$env_file" drop
)
