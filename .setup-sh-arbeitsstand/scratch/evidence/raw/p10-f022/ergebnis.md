## J-05/J-06 Vorgaben gehoeren nicht als Kopie in die .env
Muster: `env_or_sot_default|same as (the )?default|drop.*default|default_env|append_env_line|_env_keys_set_locked|set_env_key`
setup.sh (38, Basis 50): env_flag, set_compose_profiles×2, append_env_line_locked, set_env_key, set_env_key_unless_default×2, set_env_assignment_locked, env_key_fill, set_optional_env_path_override_if_needed, migrate_quickstart_install×2, set_ui_password_hash, env_or_sot_default, ensure_secret_env_key, env_change_exit, write_lancache_image_refs, migrate_env_restore, migrate_env_for_update×6, wanted_stack_services, rollback_stack_update, switch_channel_dir_and_resume, merge_retired_ui_settings, reset_kea_to_last_known_good_config×2, _env_keys_set_locked, rollback_env_keys, apply_env_change_gated, cmd_reset_sign_in×2, cmd_configure_upstream_dns×3
andere: .github/yaml/build-manifest.yml×1, services/ui/src/static/admin.css×1

## J-09 Plattform vor Aenderung pruefen
Muster: `uname -m|dpkg --print-architecture|aarch64|x86_64|linux/(amd64|arm64)|build_matrix|platform_supported`
setup.sh (14, Basis 14): install_docker_apt_repo, ensure_stack_requirements_installed, assert_prebuilt_image_platform_supported×2, host_arch_and_platform, host_image_platform×2, assert_resolved_image_tag_platform_supported, migrate_env_for_update, perform_stack_update_flow, cmd_update_ip, cmd_secondary×2, (Ablauf)
andere: .github/scripts/ci.sh×18, .github/yaml/build-manifest.yml×6, docs/ci-2.0-architecture.md×6, docs/combined-release-and-checklist.md×4, AGENTS.md×1, CHANGELOG.md×1, README.md×1

## J-10 Kanal gegen Tag: Widerspruch melden
Muster: `require_one_code_choice|LANCACHE_SETUP_GIT_REF|contradict|disagree|lancache_tag_kind`
setup.sh (22, Basis 17): channel_ref_commit, lancache_channel_of, lancache_tag_kind, lancache_channel_code_ref, channel_follows_images, lancache_direct_image_tag, resolve_lancache_image_tag, print_command_help×2, require_one_code_choice×4, require_local_source_fits, channel_code_checkout×2, update_code_plan, cmd_auto_update, lancache_repo_file_text, run_setup_of_ref, cmd_secondary×2
andere: AGENTS.md×6, .github/scripts/ci.sh×5, README.md×2, docs/combined-release-and-checklist.md×2, LICENSE×1, docs/policy/howto-audit-documentation.md×1, docs/threat-model.md×1, services/ui/src/templates/domains.html×1

## J-16 eine IPv4-Regel
Muster: `is_valid_ipv4|\[0-9\]\{1,3\}|\\\.\[0-9\]|25\[0-5\]|octet|ipv4_in_cidr|inet_aton|ip_to_int`
setup.sh (39, Basis 49): is_valid_ipv4×3, is_dnsmasq_subnet_start, is_valid_dhcp_ntp_server, ipv4_cidr_split, ip_value_form×2, ipv4_in_cidr×2, is_loopback_ip, detect_lan_ip×2, choose_bind_ip, require_lan_ip, migrate_env_for_update×8, cmd_update_ip×2, cmd_secondary×2, (Ablauf)×12
andere: .github/scripts/ci.sh×8, .github/scripts/ci.bats×2, .github/yaml/build-manifest.yml×2, services/lancache-ng/src/lancache-ng.rs×2, services/ui/nginx/nginx.conf×2

## J-20 zweite Pruefstelle meldet den Text des Owners
Muster: `_problem\b|is_offered_channel|require_stack_env_file|Not a (valid|channel)|Invalid `
setup.sh (58, Basis 47): ask_list, dns_upstream_server_problem, dns_forward_zone_problem×2, dns_upstream_zone_problem, lan_domain_problem, is_lan_domain, prompt_dns_upstream×3, choose_bind_ip, choose_lancache_channel, is_offered_channel, validate_env_assignment, moved_config_file_problem, adopt_moved_config_prod_keys, derive_release_archive_image_tag, migrate_env_for_update, require_stack_env_file, cmd_backup, cmd_update, reset_kea_to_last_known_good_config, reset_stack_to_last_known_good_config, reset_dns_to_last_known_good_config, cmd_reset_sign_in, cmd_update_ip×3, cmd_configure_upstream_dns, read_secondary_kit, cmd_secondary×6, (Ablauf)×22
andere: .github/scripts/ci.sh×1, services/ui/src/lang/en.json×1

## J-25 Archiv mit Rechten entpacken
Muster: `\btar (-|--)|unpack|extract|same-owner|numeric-owner|same-permissions|xattrs`
setup.sh (17, Basis 5): keep_tracked_env×3, backup_compose_volumes, unpack_tar×2, restore_compose_volumes, _tar_through, check_unpacked_backup×2, cmd_restore×7
andere: services/lancache-ng/src/lancache-ng.rs×41, .github/scripts/ci.sh×20, AGENTS.md×2, .github/yaml/build-manifest.yml×1, CONTRIBUTING.md×1, LICENSE×1, docs/README.md×1

## J-27 .env.local nie schreiben
Muster: `env\.local`
setup.sh (13, Basis 26): (Ablauf), has_settings_file, keep_tracked_env×4, _rename_lone_env_local_locked, restore_move_unarchived_files_aside, cmd_restore×3, print_command_help, cmd_create_logs_for_issue
andere: README.md×15, docs/README.md×7, docs/threat-model.md×4, .github/scripts/ci.sh×3, docs/architecture-ng.md×2, .github/yaml/build-manifest.yml×1, .gitignore×1, docs/combined-release-and-checklist.md×1, docs/design-plannings/capability-inventory.md×1

## J-31a Art eines Image-Tags
Muster: `is_release_tag|is_commit_image_tag|is_fixed_image_tag|sha-\*|v\[0-9\]|tag_final|tag_prerelease|tag_commit`
setup.sh (16, Basis 18): is_release_tag×3, is_commit_image_tag×2, is_fixed_image_tag×2, validate_lancache_image_tag×2, derive_release_archive_image_tag×2, lancache_tag_kind, lancache_channel_ref_pass, migrate_env_for_update×2, cmd_update
andere: .github/scripts/ci.sh×14, .github/yaml/build-manifest.yml×5, docs/combined-release-and-checklist.md×4, README.md×1, docs/README.md×1

## J-31b Code und Images passen zusammen
Muster: `require_images_fit|channel_images_commit|channel_stack_commit|channel_ref_commit|image\.revision|opencontainers`
setup.sh (13, Basis 6): require_images_fit×2, sync_repo_to_code_ref×2, channel_ref_commit×2, channel_images_commit×2, channel_stack_commit×2, require_local_source_fits, update_code_plan, prepare_code_move
andere: .github/scripts/ci.sh×13, docs/combined-release-and-checklist.md×2

## J-33 Installation ueber Installation: Kopie und Rueckweg
Muster: `install_exit|SETTINGS_COMPLETE|settings_copy|kept_files|previous settings|put.* back|cp -a`
setup.sh (16, Basis 10): (Ablauf)×3, ensure_docker_userland_proxy, copy_volume_to_dir, settings_exit×2, env_change_exit, cmd_secondary×6, secondary_start_failed×2
andere: .github/scripts/ci.sh×5, services/lancache-ng/src/lancache-ng.rs×4, README.md×3, AGENTS.md×1, services/ui/src/lang/en.json×1, services/ui/src/templates/base.html×1

## J-35 Root- und Rollenpruefung
Muster: `EUID|id -u|require_root|require_primary_dir|install_dir_is|COMMAND_CHANGES_HOST|need.*root`
setup.sh (41, Basis 30): (Ablauf)×4, require_root×2, require_root_for_command×3, require_primary_dir×2, hold_operation_lock_for_start, stack_role_name, install_state_root, install_dir_is, stack_compose, deploy_prod_repo_input_paths, adopt_moved_config_prod_keys, backup_compose_volumes, check_unpacked_backup×2, cmd_restore×3, update_code_plan, update_pending_reasons, perform_stack_update_flow×4, cmd_update, cmd_auto_update, cmd_reset_sign_in, cmd_update_ip, cmd_configure_upstream_dns, lancache_ref_file_download, same_secondary, assert_primary_host_free, own_secondary_dir×2, cmd_secondary
andere: .github/scripts/ci.sh×3, docs/architecture-ng.md×2, CONTRIBUTING.md×1, docs/combined-release-and-checklist.md×1

## J-38 Datei unter neuem Namen sichern
Muster: `\.bak|copy_file|backup_file|cp (-|--)|install -m|\.old\b|-rolledback`
setup.sh (7, Basis 10): install_docker_apt_repo, ensure_docker_userland_proxy×3, copy_volume_to_dir, copy_with_attributes, copy_local_source
andere: .github/scripts/ci.sh×5, .github/yaml/build-manifest.yml×1

## J-39 Ablaufsperre, Units ueberleben Docker-Stop
Muster: `flock|operation_lock|run_without_operation_lock|let_units_start|STACK_STOPPED_BY_DOCKER|WantedBy`
setup.sh (43, Basis 14): (Ablauf)×3, holds_operation_lock, try_operation_lock×6, note_operation_lock, hold_operation_lock×2, hold_operation_lock_for_start×2, let_units_start×4, run_without_operation_lock×2, ensure_stack_requirements_installed, with_env_lock×2, start_post, stop, write_lancache_systemd_units×3, host_unit_action×2, begin_stack_change, package_name_for_tool×2, cmd_backup, cmd_restore, cmd_update, cmd_compose, cmd_auto_update, cmd_converge_tick×2, cmd_update_ip, cmd_secondary
andere: .github/scripts/ci.sh×9, .github/yaml/build-manifest.yml×3, .gitignore×1, README.md×1, docs/architecture-ng.md×1, services/lancache-ng/src/lancache-ng.rs×1

## J-40 Archiv vor dem Anhalten pruefen
Muster: `tar -t|archive_is|verify.*archive|check.*archive|listing|restore_(check|verify|test)`
setup.sh (14, Basis 15): lancache_release_archive_tag_or_empty, check_unpacked_backup×2, cmd_restore, print_command_help×2, logbundle_named_volume_listing×2, logbundle_host_path_listing, cmd_create_logs_for_issue×5
andere: .github/scripts/ci.sh×55, services/lancache-ng/src/lancache-ng.rs×11, README.md×3, docs/README.md×3, AGENTS.md×1, docs/architecture-ng.md×1, docs/combined-release-and-checklist.md×1

## J-42 Buildx pruefen und installieren
Muster: `buildx`
setup.sh (33, Basis 26): (Ablauf)×4, install_docker_apt×8, docker_buildx_packages_into, install_docker_parts×6, ensure_stack_requirements_installed×2, docker_buildx_version×2, require_docker_buildx×4, assert_resolved_image_tag_platform_supported×3, image_digest_into, lancache_channel_image_refs, channel_images_commit
andere: .github/scripts/ci.sh×36, .github/yaml/build-manifest.yml×4, docs/combined-release-and-checklist.md×2, docs/ci-2.0-architecture.md×1

## J-48 nur eigene Schluessel zuruecksetzen
Muster: `env_keys_snapshot|_ENV_CHANGED|_env_keys_set_locked|rollback_env_keys|migrate_snapshot`
setup.sh (29, Basis 13): (Ablauf)×2, note_env_key_change×2, env_change_exit, migrate_env_restore×10, migrate_env_for_update×6, env_keys_snapshot, _env_keys_set_locked, rollback_env_keys×2, apply_env_change_gated×3, check_dns_upstream_or_restore
andere: 

## J-49 alte Daten finden
Muster: `LEGACY_|legacy_|dir_first_entry|old data|/srv/lancache`
setup.sh (62, Basis 58): (Ablauf)×5, apt_has_compose_v2, rpm_legacy_docker_package_list, rpm_conflicting_docker_packages×2, legacy_state_path×4, legacy_dir_holds_data×2, legacy_state_root_has_known_children×4, legacy_dir_or_default×7, install_state_root×3, dir_first_entry, copy_volume_to_dir, prod_state_dir_for_key, migrate_legacy_ca, restore_quickstart_mounts, migrate_quickstart_install, legacy_repo_root, adopt_moved_config_prod_keys, migrate_env_for_update×16, backup_manifest×5, perform_stack_update_flow×4
andere: docs/README.md×6, services/lancache-ng/src/lancache-ng.rs×4, .github/scripts/ci.sh×2, .github/yaml/build-manifest.yml×1, CHANGELOG.md×1

## J-50 alte Konfigurationsdatei nur gueltig uebernehmen
Muster: `config/prod|legacy_config|merge_.*env|retired_ui|old_config|\.env\.d`
setup.sh (11, Basis 17): adopt_moved_config_prod_keys×3, config_prod_edited_files×2, migrate_env_for_update, channel_checkout_target, update_pending_reasons, merge_retired_ui_settings×2, (Ablauf)
andere: .gitignore×1, AGENTS.md×1

## J-54 lokale Quelle statt zweitem Klon
Muster: `git .*clone|has_local_source|has_usable|rev-parse --git|require_usable_checkout|insteadOf`
setup.sh (14, Basis 7): env_key_has_usable_secret, get_or_generate_secret, require_usable_checkout×2, ensure_ui_password_hash, derive_release_archive_image_tag, clone_code×2, has_local_source, channel_code_checkout×2, update_code_plan, (Ablauf)×2
andere: README.md×1

## A-1/C-1 Primary und Secondary schliessen sich aus
Muster: `assert_(primary|secondary)_host_free|same_secondary|host_stack_dirs|dns_container_into`
setup.sh (18, Basis 7): same_secondary, host_stack_dirs, dns_container_into, assert_primary_host_free×3, assert_secondary_host_free×6, own_secondary_dir, cmd_secondary×2, remove_moved_secondary_settings, (Ablauf)×2
andere: 

## A-2 current erst direkt vor dem Start
Muster: `turn_current|set_active_channel_dir|channel_active_link|ln -s`
setup.sh (17, Basis 12): stack_bind_rows, rollback_stack_update×2, channel_active_link, channel_active_stack, set_active_channel_dir×3, turn_current_when_ready×2, link_top_setup_sh, channel_code_checkout, install_repo_follow_channel, switch_channel_dir_and_resume, perform_stack_update_flow, cmd_secondary, secondary_start_failed
andere: .github/scripts/ci.sh×4, services/proxy/Dockerfile×1

## A-3 <Wurzel>/setup.sh
Muster: `link_top_setup_sh|setup\.sh" "|ln -s`
setup.sh (12, Basis 8): stack_bind_rows, set_active_channel_dir×2, link_top_setup_sh×2, install_repo_follow_channel, remove_root_checkout, switch_channel_dir_and_resume, update_code_plan, update_repo_and_resume, (Ablauf)×2
andere: .github/scripts/ci.sh×4, services/proxy/Dockerfile×1

## A-8 kranker Start ist ein Fehler
Muster: `health_gate|wait_for_stack_health|wait-healthy|install_healthy|restart_stack_healthy`
setup.sh (23, Basis 20): ensure_stack_requirements_installed, install_health_gate_tools, rollback_quickstart_migration, compose_stack_start, wait_for_stack_health, wait_for_whole_stack, started_stack_health_gate, apply_stack_update_ordered×2, perform_stack_update_flow, restart_stack_healthy×2, stack_up, rollback_env_keys, apply_env_change_gated, cmd_secondary, (Ablauf)×7
andere: docs/combined-release-and-checklist.md×1

## A-9 Bindeadressen ohne Terminal pruefen
Muster: `choose_(lan_)?bind|stack_binds_into|taken_binds|ss -|port_is_|terminal_available`
setup.sh (22, Basis 14): terminal_available, require_terminal, ensure_host_ipv4, stack_binds_into, port_holders_into, choose_bind_ip×2, own_binds_into, choose_lan_binds×3, ensure_docker_userland_proxy, secondary_https_bind×2, print_command_help, cmd_update_ip×2, cmd_secondary×3, (Ablauf)×2
andere: .github/scripts/ci.sh×2, docs/policy/setup-sh-audit.md×2, .github/issue-checklist-response-template.md×1, README.md×1, docs/ci-2.0-architecture.md×1, docs/combined-release-and-checklist.md×1, services/dns/cdn-domains.txt×1

## C-2 Secondary-Einstellungen in <Wurzel>/secondary
Muster: `SECONDARY_SETTINGS_NAME|secondary_settings_dir|stack_settings_dir|stack_dir_of_settings`
setup.sh (26, Basis 0): (Ablauf), stack_bind_rows, secondary_settings_dir×3, stack_settings_dir×2, stack_dir_of_settings×3, install_dir_is, runtime_env_file_for_install_dir, rename_lone_env_local, stack_compose, prod_state_dir_for_key, prod_state_role_sub, secondary_name_of, resolve_stack_dir, backup_manifest, restore_move_unarchived_files_aside×2, assert_primary_host_free, assert_secondary_host_free, own_secondary_dir, cmd_secondary×2
andere: docs/architecture-ng.md×2

## C-3 neuer Code neben dem alten
Muster: `\.new\b|try_out|tryout|beside|STACK_SETUP_SH|compose .*config -q`
setup.sh (5, Basis 7): stack_compose×2, rollback_stack_update, prepare_code_move, old_secondary_act
andere: services/lancache-ng/src/lancache-ng.rs×9, .github/scripts/ci.sh×6, .github/yaml/build-manifest.yml×4, README.md×3, .github/workflows/ci.yml×2, ROADMAP.md×2, AGENTS.md×1, GOVERNANCE.md×1, docs/README.md×1

## C-6 Dienste erst nach gesundem Start
Muster: `enable_stack_units|start_stack_units|host_unit_action|reconcile_auto_update`
setup.sh (29, Basis 28): ensure_docker_userland_proxy×2, ensure_stack_requirements_installed×2, refresh_host_services, enable_stack_units×2, start_stack_units×2, host_unit_action, pause_convergence×3, resume_convergence×2, reconcile_auto_update_timer_state×5, cmd_converge_tick, cmd_converge_reconcile, cmd_secondary×2, (Ablauf)×5
andere: 

## C-7 Adresse gehoert keinem anderen Geraet
Muster: `arping|address_is|ip neigh|ipv4_link_state|duplicate address`
setup.sh (7, Basis 0): lan_ip_state_into×5, package_name_for_tool×2
andere: README.md×1

## BF-035 Repo-Pfade, die Compose nennt
Muster: `deploy_prod_repo_input_paths|SOT_[A-Z_]+|\.\./\.\./|backup_manifest`
setup.sh (8, Basis 11): deploy_prod_repo_input_paths×2, sot_compose_env, sot_values_at, backup_manifest×2, cmd_backup, load_script_dir_sot
andere: deploy/prod/docker-compose.yml×75, .github/scripts/ci.sh×19, docs/policy/naming-conventions-policy.md×3, docs/architecture-ng.md×2, docs/README.md×1, docs/threat-model.md×1, services/lancache-ng/src/lancache-ng.rs×1

## J-44 kein set -e, Fehler ausdruecklich
Muster: `set -e|errexit|yes_no_or_die|\|\| true|2>/dev/null`
setup.sh (8, Basis 11): terminal_available, keep_tracked_env, setup_sh_defines, yes_no_or_die, git_ref_exists, channel_images_commit, restore_move_unarchived_files_aside, cmd_restore
andere: .github/scripts/ci.sh×6, docs/policy/setup-sh-audit.md×3, AGENTS.md×2, .github/agent-dispatch-checklist.md×1, .github/yaml/build-manifest.yml×1, services/proxy/Dockerfile×1

