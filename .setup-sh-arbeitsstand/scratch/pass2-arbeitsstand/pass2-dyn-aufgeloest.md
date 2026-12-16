# Pass 2 Schritt (1): dynamische Aufrufe -> Kandidatenmengen (Arbeitsstand, noch nicht Evidence)
Basis: baseline/setup.sh (blob 42d75578), inventory.tsv 1da3a772, AST `shfmt -ln bash --to-json` (.arbeit/tmp/ast.json),
SOT = origin/current_dev:.github/yaml/build-manifest.yml (37921576). Aufrufstellen: pass2-wrapper-stellen.txt.

| Stelle | Wrapper | Kandidaten | Herkunft | &-Einträge |
|---|---|---|---|---|
| ?normalize@281 | ask_checked (Arg 7) | dns_name_normalized, dhcp_mode_normalized, lower_case (2); "" bei ask_list | 38 Aufrufe, AST Args[7] | alle vorhanden |
| ?check@283 | ask_checked (Arg 4) | 18 Prüffunktionen (is_valid_ipv4 17×, …, _list_answer_ok) | 38 Aufrufe, AST Args[4] | 42/42 Wörter (Wortzeile) vorhanden |
| ?check@302 | _list_answer_ok <- ask_list (check nach Optionen) | dns_upstream_server_problem@736, dns_upstream_zone_problem@747/@755, lan_domain_problem@10688 | 4 ask_list-Aufrufe; Optionen --none/--optional verschieben den Index | vorhanden |
| ?manager@1332 | install_packages | dnf, yum (case-Zweig `dnf\|yum`) | lokal | extern |
| ?cmd@1754 | poll_until | _docker_info_round, _stack_health_round, _dns_upstream_conf_round | 3 Aufrufe | vorhanden |
| ?cmd@2051 | secret_generator_output | `openssl rand -hex 32`, `openssl rand -base64 32` | SOT runtime.secret_generators (hex32, base64_32) | extern |
| ?cmd@2155, ?cmd@2169 | with_env_lock | append_env_line_locked, rewrite_env_key_locked, _env_keys_restore_locked, write_file_atomically (2×) | 5 Aufrufe | vorhanden |
| ?"$@"@4048 | write_file_atomically (nach `--`) | gzip (3640), _tar_through (6155), render_initial_env (11185); übrige 7 Aufrufe ohne `--` (stdin) | 10 Aufrufe | vorhanden bzw. extern |
| ?$@@6164 | _tar_through | zstd -T0 -q -c, bzip2 -c, gzip -c | SOT runtime.archive_compressors über archive_compressor | extern |
| ?rollback[@]@7360 | apply_stack_update_ordered | rollback_stack_update (Default 7324), rollback_quickstart_migration (3180), rollback_env_keys (9317); 7926 ohne Rollback-Argument -> Default | 3 Aufrufe | vorhanden |
| ?$@@7374 | stack_update_step | stack_up (7347, 7351), wait_for_stack_health (7349, 7353) | 4 Aufrufe | vorhanden |
| ?script@7739 | exec_setup_sh | `$link/setup.sh` (7564, 7650), `$repo_dir/setup.sh` (7716) = setup.sh einer anderen Checkout-Fassung | 3 Aufrufe | Selbstaufruf, Fassung extern |
| ?$SCRIPT_DIR/setup.sh@8118, @8120 | cmd_openrc_loop | setup.sh selbst (Dispatcher) | lokal | Selbstaufruf |
| ?$@@8520 | logbundle_capture | stack_compose (8673, 8677, 8699) | 3 Aufrufe | vorhanden |

Prüffragen für Pass 2 (Verdacht, noch kein Befund):
- generate_secret_value: Art argon2id (UI_AUTH_PASSWORD_HASH) hat keinen SOT-Generator; Zweig `*` würde sterben -> prüfen, ob argon2id nur über set_ui_password_hash läuft.
- exec_setup_sh/8118: Kandidat ist eine andere setup.sh-Fassung -> Vertrag „Unterbefehle/Argumente stabil über Versionen“ in 12-compatibility.

Abfragefehler dieser Vorbereitung (selbst gefunden, kein Inventarfehler):
- Zeile des CallExpr statt des Worts verwendet (is_offered_channel/lower_case erfasst @1198, nicht @1197).
- Feste Indexierung bei ask_list trotz Optionen; Zeile 10688 als 10689 verzählt.
