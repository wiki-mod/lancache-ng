## EG-011 (U-06) Nachweis E-0057
Verhalten: J-12
Owner: I-0154 · I-0154 `resolve_stack_dir_checked` 2512–2521
Zu ändernde Stellen (12):
- S1: I-0155 `install_dir_is` 2541
- S2: I-0159 `stack_compose` 2599
- S3: I-0174 `resolve_stack_dir` 2936-2938
- S4: I-0176 `migrate_quickstart_install` 3212
- S5: I-0295 `backup_manifest` 5807
- S6: I-0299 `compose_stack_available` 5872
- S7: I-0355 `channel_code_checkout` 7520
- S8: I-0367 `cmd_update` 7967
- S9: I-0381 `cmd_converge_reconcile` 8330
- S10: I-0435 `assert_secondary_host_free` 9721
- S11: I-0437 `own_secondary_dir` 9792
- S12: I-0445 `(Install: Einleitung und Voraussetzungen)` 10476
Bleibt (retain): I-0154
Abweichungen: I-0155: Liest fest $2/.env statt der Datei aus runtime_env_file_for_install_dir (I-0156); Fehler i / I-0159: Liest .local doppelt (get_env_var ohne only liest .local schon mit; 2630 erneut) – .local- / I-0174: Literal docker-compose.yml neben PROD_COMPOSE_REL (Duplikat-Hypothese; statisch) / I-0176: [ENTKRÄFTET, E-0018: leere SOT-Liste → die in lancache_sot_read 4884, Abbruch bei 3041 vor / I-0295: Zwei Abbruchformen nebeneinander: '// exit $?' (5803, 5811) und '// die' (5819-5825). Auss / I-0299: Literal docker-compose.yml (wie I-0174, I-0295); stack_compose I-0159 nutzt zusätzlich ove / I-0355: Ergebnis über drei Globale statt über Ausgabe oder Nameref (vgl. I-0324). Prüfung 'eigener / I-0367: resolve_stack_dir statt resolve_stack_dir_checked (wie I-0320; I-0366 prüft später). Befeh / I-0381: Eigene Prüfung 'Stack vorhanden' per Literal docker-compose.yml neben compose_stack_availa / I-0435: Kandidatenliste DEFAULT_INSTALL_DIR/{'',current,<Kanal>}/PROD_STACK_REL wird hier und in I / I-0437: Kandidatenliste wie I-0435 (Duplikat-Verdacht). Treffer aus dem alten Layout werden über e / I-0445: Hinweistexte mit Literalen './setup.sh update/debug/update-ip/--help' (Befehlsform, vgl. I

## EG-013 (U-06) Nachweis E-0058
Verhalten: nein
Owner: I-0190 · I-0190 `deploy_prod_repo_root` 3548–3555
Zu ändernde Stellen (6):
- S1: I-0152 `install_state_root` 2485
- S2: I-0155 `install_dir_is` 2536
- S3: I-0156 `runtime_env_file_for_install_dir` 2563
- S4: I-0172 `secondary_name_of` 2877
- S5: I-0308 `is_same_channel_install` 6038-6039
- S6: I-0439 `old_secondary_act` 10277-10279
Bleibt (retain): I-0190
Abweichungen: I-0152: Wert aus .env wird nicht auf absoluten Pfad geprüft, SOT-Default schon (statisch) / I-0155: Liest fest $2/.env statt der Datei aus runtime_env_file_for_install_dir (I-0156); Fehler i / I-0156: Lesend benannte Auflösefunktion verschiebt Dateien als Nebeneffekt, auch in $(...) (Auftra / I-0172: Liest fest $1/.env (wie I-0155), nicht die aufgelöste Datei aus I-0156 (statisch) / I-0190: Tiefe 2 fest kodiert, implizit an PROD_STACK_REL (deploy/prod) gekoppelt (Duplikat-Hypothe / I-0308: Prüft nicht, ob beide Wurzeln zur selben Installation gehören; zwei unabhängige Kanal-Layo / I-0439: Prod-Verzeichnis: stop und rm tun nichts und melden 0; der Aufrufer I-0438 geht danach von

## EG-014 (U-06) Nachweis E-0059
Verhalten: nein
Owner: I-0349 · I-0349 `CHANNEL_STACK_FILES` 7454–7458
Zu ändernde Stellen (5):
- S1: I-0159 `stack_compose` 2611
- S2: I-0192 `deploy_prod_repo_input_paths` 3577
- S3: I-0295 `backup_manifest` 5805-5807
- S4: I-0319 `restore_clear_stale_env_local_if_unarchived` 6291-6296
- S5: I-0357 `remove_root_checkout` 7597
Bleibt (retain): I-0349
Abweichungen: I-0159: Liest .local doppelt (get_env_var ohne only liest .local schon mit; 2630 erneut) – .local- / I-0192: Compose-Quellen per Textmuster statt compose config; I-0175 ermittelt Bind-Quellen per sta / I-0295: Zwei Abbruchformen nebeneinander: '// exit $?' (5803, 5811) und '// die' (5819-5825). Auss / I-0319: utc_stamp steht ungeprüft in einer String-Zuweisung (statisch, gering) / I-0349: Überlappt mit der Liste .env/.env.local/.env.lock in I-0357 (7597) und mit den override-Da / I-0357: Löscht .env, .env.local und .env.lock des Root-Stacks, ohne selbst zu prüfen, dass sie vor

## EG-015 (U-07) Nachweis E-0059
Verhalten: nein
Owner: I-0179 · I-0179 `write_lancache_host_services` 3275–3292
Zu ändernde Stellen (5):
- S1: I-0182 `stack_unit_install_dir` 3320,3326
- S2: I-0183 `write_lancache_openrc_services` 3342,3353,3359,3374-3375
- S3: I-0184 `write_lancache_systemd_units` 3405,3415-3417,3434-3435,3460-3461
- S4: I-0372 `cmd_openrc_loop` 8117-8120
- S5: I-0439 `old_secondary_act` 10279
Bleibt (retain): I-0179
Abweichungen: I-0179: Rückgabe von host_service_manager ungeprüft (3281; statisch) / I-0182: Zuweisung mit zwei Substitutionen (3325): '// exit' sieht nur den Status der letzten, ein  / I-0183: Befehlsstring '<setup_sh> compose <Stack-Dir>' auch in I-0184 gebaut und in I-0182 zurückg / I-0184: Literale timers.target und multi-user.target lokal, alle anderen Werte aus SOT/Konstanten  / I-0372: Fehler von timespan_seconds in den Zuweisungen 8090/8091/8098/8100 brechen nur über set -e / I-0439: Prod-Verzeichnis: stop und rm tun nichts und melden 0; der Aufrufer I-0438 geht danach von

## EG-018 (U-07) Nachweis E-0060
Verhalten: nein
Owner: I-0233 · I-0233 `host_unit_command` 4330–4347
Zu ändernde Stellen (1):
- S1: I-0231 `host_unit_action` 4305-4314
Bleibt (retain): I-0233
Abweichungen: I-0231: Befehlsformen auch als Text in I-0233 (Duplikat-Hypothese) / I-0233: Befehlsformen doppelt zu I-0231 (Duplikat-Hypothese). Ohne Manager wird der systemctl-Text

## EG-032 (U-07) Nachweis E-0063
Verhalten: J-14
Owner: I-0318 · I-0318 `backup_cleanup` 6205–6223
Zu ändernde Stellen (13):
- S1: I-0027 `ask_checked` 274
- S2: I-0198 `ensure_public_suffix_list` 3683
- S3: I-0214 `write_file_atomically` 4029
- S4: I-0236 `start_update_convergence_pause` 4401
- S5: I-0241 `pause_convergence_until_exit` 4472
- S6: I-0291 `migrate_env_for_update` 5385
- S7: I-0317 `cmd_backup` 6200-6201,6224
- S8: I-0320 `cmd_restore` 6359
- S9: I-0321 `restore_cleanup` 6354-6357
- S10: I-0357 `remove_root_checkout` 7590
- S11: I-0366 `perform_stack_update_flow` 7841,7900,7907
- S12: I-0393 `cmd_create_logs_for_issue` 8623-8624,8638
- S13: I-0394 `logbundle_cleanup` 8629–8637
Bleibt (retain): I-0318
Abweichungen: I-0027: Temp-Datei bleibt bei exit in Normalize/Check/ask liegen (kein trap im Element); Check läu / I-0198: Schreibt in den Checkout; ist die Zieldatei git-getrackt, meldet git_tracked_changes danac / I-0214: Zielverzeichnis wird nicht angelegt, mktemp scheitert dann (statisch; Pass 2: Aufrufer). c / I-0236: Ersetzt einen vorhandenen EXIT-Trap ohne Verkettung (statisch; Trap-Setzer: I-0214, I-0236 / I-0241: Ersetzt den EXIT-Trap auch dann, wenn ein äußeres Update pausiert hat (UPDATE_CONVERGENCE_ / I-0291: Prüfung nach Mutation außerhalb des Snapshots: migrate_legacy_ca (5549) schreibt ins CA-St / I-0317: realpath (6183), utc_stamp (6192) und archive_compressor best (6197) stehen in Zuweisungen / I-0318: Rückgabe von resume_convergence_for_command ungeprüft (statisch). Befehlsstring 'setup.sh  / I-0320: Entpacken mit tar -xf ohne Prüfung des Dekompressors; archive_compressor command wird nich / I-0321: Gleiche Aufgabe wie I-0318 (Neustart nach Stopp, Konvergenz fortsetzen, Arbeitsverzeichnis / I-0357: Löscht .env, .env.local und .env.lock des Root-Stacks, ohne selbst zu prüfen, dass sie vor / I-0366: Mutationen vor Guard, Sicherung und Baseline: Quickstart-Migration (7820), ensure_docker_u / I-0393: Dritter Owner des Musters Subshell + umask 077 + EXIT-Trap-Cleanup mit Arbeitsverzeichnis, / I-0394: Löschfehler ändern den Rückgabestatus nicht ([AG-INT-002], statisch). Dritter Cleanup-Owne

## EG-039 (U-06) Nachweis E-0065
Verhalten: nein
Owner: I-0350 · I-0350 `channel_active_link` 7459–7465
Zu ändernde Stellen (3):
- S1: I-0174 `resolve_stack_dir` 2936-2937
- S2: I-0435 `assert_secondary_host_free` 9697
- S3: I-0437 `own_secondary_dir` 9774
Bleibt (retain): I-0350
Abweichungen: I-0174: Literal docker-compose.yml neben PROD_COMPOSE_REL (Duplikat-Hypothese; statisch) / I-0435: Kandidatenliste DEFAULT_INSTALL_DIR/{'',current,<Kanal>}/PROD_STACK_REL wird hier und in I / I-0437: Kandidatenliste wie I-0435 (Duplikat-Verdacht). Treffer aus dem alten Layout werden über e

## EG-040 (U-06) Nachweis E-0065
Verhalten: nein
Owner: I-0348 · I-0348 `channel_code_dir` 7445–7453
Zu ändernde Stellen (3):
- S1: I-0352 `is_channel_layout_repo` 7483-7484
- S2: I-0435 `assert_secondary_host_free` 9709-9712
- S3: I-0437 `own_secondary_dir` 9779-9782
Bleibt (retain): I-0348
Abweichungen: I-0352: Gleichheit mit der Wurzel ist zweimal ausprogrammiert: hier und in I-0351 (Duplikat-Hypoth / I-0435: Kandidatenliste DEFAULT_INSTALL_DIR/{'',current,<Kanal>}/PROD_STACK_REL wird hier und in I / I-0437: Kandidatenliste wie I-0435 (Duplikat-Verdacht). Treffer aus dem alten Layout werden über e

## EG-042 (U-06) Nachweis E-0066
Verhalten: nein
Owner: I-0296 · I-0296 `path_is_inside` 5837–5846
Zu ändernde Stellen (11):
- S1: I-0191 `legacy_repo_root` 3563
- S2: I-0311 `guard_project_is_own` 6078-6083
- S3: I-0312 `guard_restore_shared_project_volumes` 6100
- S4: I-0351 `is_channel_root_dir` 7471
- S5: I-0352 `is_channel_layout_repo` 7479-7482
- S6: I-0356 `install_repo_follow_channel` 7555
- S7: I-0359 `update_code_plan` 7669
- S8: I-0366 `perform_stack_update_flow` 7942
- S9: I-0435 `assert_secondary_host_free` 9716,9721
- S10: I-0438 `cmd_secondary` 9986
- S11: I-0446 `(Install: Kanal, bestehende Installation)` 10535
Bleibt (retain): I-0296
Abweichungen: I-0296: Rückgabe von realpath wird nicht geprüft; scheitern beide Aufrufe, sind beide Pfade leer u / I-0311: Nur working_dir wird normalisiert, $2 nicht; Gleichheit hängt davon ab, wie der Aufrufer $ / I-0312: Vergleich $1 ≠ $2 als Text ohne Normalisierung und ohne is_same_channel_install, anders al / I-0351: Rückgaben von realpath ungeprüft; scheitern beide, ist der Vergleich wahr (wie I-0296, sta / I-0352: Gleichheit mit der Wurzel ist zweimal ausprogrammiert: hier und in I-0351 (Duplikat-Hypoth / I-0356: SCRIPT_DIR und Link werden als Text verglichen, ohne Normalisierung (statisch) / I-0359: Die Planfunktion hat über pin_channel_stack (I-0280, export LANCACHE_CHANNEL_PINS) einen S / I-0366: Mutationen vor Guard, Sicherung und Baseline: Quickstart-Migration (7820), ensure_docker_u / I-0435: Kandidatenliste DEFAULT_INSTALL_DIR/{'',current,<Kanal>}/PROD_STACK_REL wird hier und in I / I-0438: Sehr große Funktion mit Argumentprüfung, Assistent, Neustart im Kanal, Registrierung, .env / I-0446: Unit-Besitzer und INSTALL_DIR als Text verglichen, ohne Normalisierung (vgl. I-0356) (stat

## EG-049 (U-06) Nachweis E-0067
Verhalten: Parameter
Owner: I-0369 · I-0369 `stack_up` 8006–8049
Zu ändernde Stellen (4):
- S1: I-0178 `rollback_quickstart_migration` 3267-3272
- S2: I-0300 `compose_stack_start` 5890-5893
- S3: I-0418 `rollback_env_keys` 9283-9288
- S4: I-0420 `cmd_reset_sign_in` 9368-9369
Bleibt (retain): I-0369
Abweichungen: I-0178: Rückgabe von utc_stamp ungeprüft (3252), leerer stamp ergäbe Dir.rolledback- (statisch, ge / I-0300: Befehlsstring 'setup.sh compose <dir>' an einer weiteren Stelle (vgl. I-0182, I-0183, I-01 / I-0369: Rückgabecodes 1/2 (Gate) und 3 (up gescheitert) als eigener Vertrag; Leser I-0300, I-0318  / I-0418: Siehe I-0417: Zurückschreiben im '//'-Kontext ohne set -e ([AG-VAL-030], statisch). Rückga / I-0420: '! env_raw_assignments … // die': ein Fehler der Prüfung zählt als 'nicht gesetzt' ([AG-IN

## EG-051 (U-06) Nachweis E-0068
Verhalten: nein
Owner: I-0341 · I-0341 `apply_stack_update_ordered` 7317–7362
Zu ändernde Stellen (1):
- S1: I-0338 `wait_for_whole_stack` 7181–7195
Bleibt (retain): I-0341@7346-7353
Abweichungen: I-0341: Der Schritt 'ganzer Stack gesund' wartet nur wait_services; wait_for_whole_stack I-0338 su

## EG-061 (U-06) Nachweis E-0070
Verhalten: nein
Owner: I-0172 · I-0172 `secondary_name_of` 2870–2883
Zu ändernde Stellen (2):
- S1: I-0160 `role_env_into` 2654
- S2: I-0437 `own_secondary_dir` 9795
Bleibt (retain): I-0172
Abweichungen: I-0172: Liest fest $1/.env (wie I-0155), nicht die aufgelöste Datei aus I-0156 (statisch) / I-0437: Kandidatenliste wie I-0435 (Duplikat-Verdacht). Treffer aus dem alten Layout werden über e

## EG-081 (U-07) Nachweis E-0074
Verhalten: nein
Owner: I-0227 · I-0227 `openrc_service_for_unit` 4220–4231
Zu ändernde Stellen (3):
- S1: I-0182 `stack_unit_install_dir` 3325
- S2: I-0183 `write_lancache_openrc_services` 3343,3368-3370
- S3: I-0228 `host_unit_exists` 4248-4249
Bleibt (retain): I-0227
Abweichungen: I-0182: Zuweisung mit zwei Substitutionen (3325): '// exit' sieht nur den Status der letzten, ein  / I-0183: Befehlsstring '<setup_sh> compose <Stack-Dir>' auch in I-0184 gebaut und in I-0182 zurückg

## EG-094 (U-06) Nachweis E-0076
Verhalten: J-41
Owner: NATIVE:compose-config-variables · –
Zu ändernde Stellen (2):
- S1: I-0159 `stack_compose` 2643
- S2: I-0340 `rollback_stack_update` 7283
Bleibt (retain): –
Abweichungen: I-0159: Liest .local doppelt (get_env_var ohne only liest .local schon mit; 2630 erneut) – .local- / I-0340: Nimmt die dem Namen nach neueste config-Sicherung in BACKUP_ROOT, nicht die in diesem Lauf

## EG-103 (U-06) Nachweis E-0076
Verhalten: nein
Owner: I-0073 · I-0073 `compose_profiles_for` 1068–1096
Zu ändernde Stellen (2):
- S1: I-0072 `set_compose_profiles` 1056-1061
- S2: I-0159 `stack_compose` 2628-2633
Bleibt (retain): I-0073
Abweichungen: I-0073: Liste ausgefilterter Profile als Literal (Duplikat-Hypothese gegenüber Compose/SOT); Trim  / I-0159: Liest .local doppelt (get_env_var ohne only liest .local schon mit; 2630 erneut) – .local-

## EG-113 (U-06) Nachweis E-0086 (meiste Treffer)
Verhalten: nein
Owner: I-0111 · I-0111 `_docker_info_round` 1764–1770
Zu ändernde Stellen (3):
- S1: I-0114 `ensure_stack_requirements_installed` 1878
- S2: I-0435 `assert_secondary_host_free` 9732
- S3: I-0437 `own_secondary_dir` 9801
Bleibt (retain): I-0111; I-0112
Abweichungen: I-0114: Werkzeuglisten über mehrere install_missing_tools-Aufrufe verteilt, curl und jq doppelt (1 / I-0435: Kandidatenliste DEFAULT_INSTALL_DIR/{'',current,<Kanal>}/PROD_STACK_REL wird hier und in I / I-0437: Kandidatenliste wie I-0435 (Duplikat-Verdacht). Treffer aus dem alten Layout werden über e

## EG-114 (U-06) Nachweis E-0086 (meiste Treffer)
Verhalten: nein
Owner: I-0299 · I-0299 `compose_stack_available` 5866–5878
Zu ändernde Stellen (4):
- S1: I-0312 `guard_restore_shared_project_volumes` 6094-6097
- S2: I-0320 `cmd_restore` 6397-6399
- S3: I-0378 `merge_retired_ui_settings` 8218-8221
- S4: I-0391 `logbundle_named_volume_listing` 8552-8555
Bleibt (retain): I-0299
Abweichungen: I-0299: Literal docker-compose.yml (wie I-0174, I-0295); stack_compose I-0159 nutzt zusätzlich ove / I-0312: Vergleich $1 ≠ $2 als Text ohne Normalisierung und ohne is_same_channel_install, anders al / I-0320: Entpacken mit tar -xf ohne Prüfung des Dekompressors; archive_compressor command wird nich / I-0378: Jede seit dem letzten Abgleich geänderte UI-Zeile überschreibt den Wert in der .env, auch  / I-0391: Jeder Fehlerpfad schreibt Text in die Ausgabedatei und gibt 0 zurück; der Fehler wird zu B

## EG-125 (U-06) Nachweis E-0089 (meiste Treffer)
Verhalten: nein
Owner: I-0155 · I-0155 `install_dir_is` 2522–2545
Zu ändernde Stellen (2):
- S1: I-0073 `compose_profiles_for` 1078-1081
- S2: I-0171 `prod_state_role_sub` 2861-2866
Bleibt (retain): I-0155
Abweichungen: I-0073: Liste ausgefilterter Profile als Literal (Duplikat-Hypothese gegenüber Compose/SOT); Trim  / I-0155: Liest fest $2/.env statt der Datei aus runtime_env_file_for_install_dir (I-0156); Fehler i

## EG-135 (U-06) Nachweis E-0085 (meiste Treffer)
Verhalten: nein
Owner: I-0159 · I-0159 `stack_compose` 2593–2645
Zu ändernde Stellen (1):
- S1: I-0439 `old_secondary_act` 10279
Bleibt (retain): I-0159@2604-2605
Abweichungen: I-0159: Liest .local doppelt (get_env_var ohne only liest .local schon mit; 2630 erneut) – .local- / I-0439: Prod-Verzeichnis: stop und rm tun nichts und melden 0; der Aufrufer I-0438 geht danach von

## EG-138 (U-06) Nachweis E-0086 (meiste Treffer)
Verhalten: J-34
Owner: I-0335 · I-0335 `wanted_stack_services` 7082–7103
Zu ändernde Stellen (1):
- S1: I-0439 `old_secondary_act` 10302-10306
Bleibt (retain): I-0335
Abweichungen: I-0335: Regel 'DHCP-Service bei Modus off nicht starten' auch in der Profilwahl (set_compose_profi / I-0439: Prod-Verzeichnis: stop und rm tun nichts und melden 0; der Aufrufer I-0438 geht danach von

## EG-140 (U-06) Nachweis E-0087 (meiste Treffer)
Verhalten: nein
Owner: I-0310 · I-0310 `remove_containers_of_dir` 6053–6066
Zu ändernde Stellen (1):
- S1: I-0439 `old_secondary_act` 10294
Bleibt (retain): I-0310
Abweichungen: I-0310: Zwei Fehlerformen in einer Funktion: exit (über die in I-0309) und print_error plus Rückga / I-0439: Prod-Verzeichnis: stop und rm tun nichts und melden 0; der Aufrufer I-0438 geht danach von

## EG-141 (U-06) Nachweis E-0087 (meiste Treffer)
Verhalten: nein
Owner: I-0309 · I-0309 `container_compose_dirs` 6041–6052
Zu ändernde Stellen (4):
- S1: I-0310 `remove_containers_of_dir` 6061
- S2: I-0311 `guard_project_is_own` 6074
- S3: I-0435 `assert_secondary_host_free` 9740
- S4: I-0439 `old_secondary_act` 10288
Bleibt (retain): I-0309
Abweichungen: I-0309: Trennzeichen '/' (wie I-0175); ein Arbeitsverzeichnis mit '/' wird falsch getrennt (statis / I-0310: Zwei Fehlerformen in einer Funktion: exit (über die in I-0309) und print_error plus Rückga / I-0311: Nur working_dir wird normalisiert, $2 nicht; Gleichheit hängt davon ab, wie der Aufrufer $ / I-0435: Kandidatenliste DEFAULT_INSTALL_DIR/{'',current,<Kanal>}/PROD_STACK_REL wird hier und in I / I-0439: Prod-Verzeichnis: stop und rm tun nichts und melden 0; der Aufrufer I-0438 geht danach von

## EG-142 (U-06) Nachweis E-0087 (meiste Treffer)
Verhalten: nein
Owner: I-0174 · I-0174 `resolve_stack_dir` 2926–2944
Zu ändernde Stellen (10):
- S1: I-0173 `migrate_legacy_ca` 2890
- S2: I-0176 `migrate_quickstart_install` 3091,3102
- S3: I-0190 `deploy_prod_repo_root` 3554
- S4: I-0317 `cmd_backup` 6183
- S5: I-0320 `cmd_restore` 6379
- S6: I-0393 `cmd_create_logs_for_issue` 8610
- S7: I-0435 `assert_secondary_host_free` 9702,9704
- S8: I-0437 `own_secondary_dir` 9794
- S9: I-0438 `cmd_secondary` 9877
- S10: I-0448 `(Install: Daten, Cache, Auto-Update)` 10614
Bleibt (retain): I-0174
Abweichungen: I-0173: Fehlt nur das Ziel-Zertifikat und liegt ein abweichender Ziel-Key vor: ca.crt wird kopiert / I-0174: Literal docker-compose.yml neben PROD_COMPOSE_REL (Duplikat-Hypothese; statisch) / I-0176: [ENTKRÄFTET, E-0018: leere SOT-Liste → die in lancache_sot_read 4884, Abbruch bei 3041 vor / I-0190: Tiefe 2 fest kodiert, implizit an PROD_STACK_REL (deploy/prod) gekoppelt (Duplikat-Hypothe / I-0317: realpath (6183), utc_stamp (6192) und archive_compressor best (6197) stehen in Zuweisungen / I-0320: Entpacken mit tar -xf ohne Prüfung des Dekompressors; archive_compressor command wird nich / I-0393: Dritter Owner des Musters Subshell + umask 077 + EXIT-Trap-Cleanup mit Arbeitsverzeichnis, / I-0435: Kandidatenliste DEFAULT_INSTALL_DIR/{'',current,<Kanal>}/PROD_STACK_REL wird hier und in I / I-0437: Kandidatenliste wie I-0435 (Duplikat-Verdacht). Treffer aus dem alten Layout werden über e / I-0438: Sehr große Funktion mit Argumentprüfung, Assistent, Neustart im Kanal, Registrierung, .env / I-0448: Datenordner wird vor den übrigen Fragen angelegt, obwohl spätere Abschnitte Host-Änderunge

## EG-143 (U-07) Nachweis E-0088 (meiste Treffer)
Verhalten: Parameter
Owner: I-0379 · I-0379 `reconcile_auto_update_timer_state` 8289–8308
Zu ändernde Stellen (1):
- S1: I-0458 `(Install: Pull und Start)` 11346,11353,11358-11359
Bleibt (retain): I-0379
Abweichungen: I-0458: Scheitert der Pull, ist die .env ohne Passwort-Hash geschrieben und das angezeigte generie

## EG-144 (U-07) Nachweis E-0088 (meiste Treffer)
Verhalten: J-34
Owner: I-0179 · I-0179 `write_lancache_host_services` 3275–3292
Zu ändernde Stellen (6):
- S1: I-0176 `migrate_quickstart_install` 3188
- S2: I-0183 `write_lancache_openrc_services` 3336
- S3: I-0184 `write_lancache_systemd_units` 3392
- S4: I-0366 `perform_stack_update_flow` 7944
- S5: I-0438 `cmd_secondary` 9979-9980,10253-10256
- S6: I-0456 `(Install: .env schreiben, Verzeichnisse, Host-Services)` 11230
Bleibt (retain): I-0179
Abweichungen: I-0176: [ENTKRÄFTET, E-0018: leere SOT-Liste → die in lancache_sot_read 4884, Abbruch bei 3041 vor / I-0179: Rückgabe von host_service_manager ungeprüft (3281; statisch) / I-0183: Befehlsstring '<setup_sh> compose <Stack-Dir>' auch in I-0184 gebaut und in I-0182 zurückg / I-0184: Literale timers.target und multi-user.target lokal, alle anderen Werte aus SOT/Konstanten  / I-0366: Mutationen vor Guard, Sicherung und Baseline: Quickstart-Migration (7820), ensure_docker_u / I-0438: Sehr große Funktion mit Argumentprüfung, Assistent, Neustart im Kanal, Registrierung, .env / I-0456: chown nutzt die SOT-gid als uid und gid, die Meldung nennt uid (statisch). chown-Fehler nu

## EG-145 (U-07) Nachweis E-0088 (meiste Treffer)
Verhalten: nein
Owner: I-0181 · I-0181 `start_stack_units` 3303–3310
Zu ändernde Stellen (2):
- S1: I-0180 `enable_stack_units` 3298-3301
- S2: I-0458 `(Install: Pull und Start)` 11352
Bleibt (retain): I-0181
Abweichungen: I-0180: Rückgabe von host_unit_action ungeprüft, print_ok folgt unbedingt (statisch; kein Defekt,  / I-0181: Rückgabe von host_unit_action ungeprüft (statisch, wie I-0180) / I-0458: Scheitert der Pull, ist die .env ohne Passwort-Hash geschrieben und das angezeigte generie

## EG-177 (U-07) Nachweis E-0103 (meiste Treffer)
Verhalten: J-14
Owner: I-0318 · I-0318 `backup_cleanup` 6205–6223
Zu ändernde Stellen (5):
- S1: I-0238 `resume_lancache_convergence_after_failed_update` 4434-4445
- S2: I-0242 `rollback_update_after_env_failure` 4480
- S3: I-0290 `migrate_env_restore` 5344
- S4: I-0321 `restore_cleanup` 6322
- S5: I-0394 `logbundle_cleanup` 8630
Bleibt (retain): I-0318@6206
Abweichungen: I-0238: Warnt 'Update failed' auch bei exit 0, wenn COMPLETED nicht gesetzt wurde (statisch, gerin / I-0318: Rückgabe von resume_convergence_for_command ungeprüft (statisch). Befehlsstring 'setup.sh  / I-0321: Gleiche Aufgabe wie I-0318 (Neustart nach Stopp, Konvergenz fortsetzen, Arbeitsverzeichnis / I-0394: Löschfehler ändern den Rückgabestatus nicht ([AG-INT-002], statisch). Dritter Cleanup-Owne

## EG-179 (U-07) Nachweis E-0103 (meiste Treffer)
Verhalten: J-39
Owner: I-0235 · I-0235 `pause_lancache_convergence_for_update` 4358–4393
Zu ändernde Stellen (10):
- S1: I-0234 `(Konvergenz-Pausenstatus)` 4348–4357
- S2: I-0236 `start_update_convergence_pause` 4394–4404
- S3: I-0237 `resume_lancache_convergence_after_update` 4405–4429
- S4: I-0238 `resume_lancache_convergence_after_failed_update` 4430–4445
- S5: I-0239 `pause_convergence_for_command` 4446–4457
- S6: I-0240 `resume_convergence_for_command` 4458–4466
- S7: I-0241 `pause_convergence_until_exit` 4467–4474
- S8: I-0246 `convergence_resume_command` 4518–4532
- S9: I-0438 `cmd_secondary` 10236-10260
- S10: I-0458 `(Install: Pull und Start)` 11338-11367
Bleibt (retain): I-0235
Abweichungen: I-0235: Ein zweiter Aufruf setzt die Flags auf 0 und findet den Timer schon gestoppt; der Resume s / I-0236: Ersetzt einen vorhandenen EXIT-Trap ohne Verkettung (statisch; Trap-Setzer: I-0214, I-0236 / I-0238: Warnt 'Update failed' auch bei exit 0, wenn COMPLETED nicht gesetzt wurde (statisch, gerin / I-0241: Ersetzt den EXIT-Trap auch dann, wenn ein äußeres Update pausiert hat (UPDATE_CONVERGENCE_ / I-0246: Ein aktiv gewesener Service fehlt im Text, I-0237 startet ihn mit true (statisch, gering) / I-0438: Sehr große Funktion mit Argumentprüfung, Assistent, Neustart im Kanal, Registrierung, .env / I-0458: Scheitert der Pull, ist die .env ohne Passwort-Hash geschrieben und das angezeigte generie

