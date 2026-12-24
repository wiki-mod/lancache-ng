## EG-004 (U-12) Nachweis E-0053
Verhalten: J-29
Owner: I-0156 · I-0156 `runtime_env_file_for_install_dir` 2546–2569
Zu ändernde Stellen (18):
- S1: I-0142 `env_key_or_old_name` 2329-2332
- S2: I-0153 `stack_env_context` 2501–2511
- S3: I-0155 `install_dir_is` 2531,2539
- S4: I-0172 `secondary_name_of` 2876
- S5: I-0176 `migrate_quickstart_install` 3043
- S6: I-0178 `rollback_quickstart_migration` 3267
- S7: I-0298 `require_stack_env_file` 5855–5865
- S8: I-0319 `restore_clear_stale_env_local_if_unarchived` 6291-6296
- S9: I-0320 `cmd_restore` 6426
- S10: I-0340 `rollback_stack_update` 7296-7297
- S11: I-0358 `switch_channel_dir_and_resume` 7633,7641
- S12: I-0393 `cmd_create_logs_for_issue` 8745
- S13: I-0435 `assert_secondary_host_free` 9718
- S14: I-0437 `own_secondary_dir` 9795
- S15: I-0438 `cmd_secondary` 9907,9985
- S16: I-0440 `secondary_start_failed` 10319
- S17: I-0446 `(Install: Kanal, bestehende Installation)` 10519,10525
- S18: I-0453 `(Install: Beginn der Mutationen)` 10987-10992
Bleibt (retain): I-0156
Abweichungen: I-0142: read eines Schlüssels außerhalb der Paarliste liefert leer ohne Fehler (statisch) / I-0155: Liest fest $2/.env statt der Datei aus runtime_env_file_for_install_dir (I-0156); Fehler i / I-0156: Lesend benannte Auflösefunktion verschiebt Dateien als Nebeneffekt, auch in $(...) (Auftra / I-0172: Liest fest $1/.env (wie I-0155), nicht die aufgelöste Datei aus I-0156 (statisch) / I-0176: [ENTKRÄFTET, E-0018: leere SOT-Liste → die in lancache_sot_read 4884, Abbruch bei 3041 vor / I-0178: Rückgabe von utc_stamp ungeprüft (3252), leerer stamp ergäbe Dir.rolledback- (statisch, ge / I-0319: utc_stamp steht ungeprüft in einer String-Zuweisung (statisch, gering) / I-0320: Entpacken mit tar -xf ohne Prüfung des Dekompressors; archive_compressor command wird nich / I-0340: Nimmt die dem Namen nach neueste config-Sicherung in BACKUP_ROOT, nicht die in diesem Lauf / I-0358: Kopiert mit cp -p, neben copy_with_attributes I-0305 und write_file_atomically (dritter Ko / I-0393: Dritter Owner des Musters Subshell + umask 077 + EXIT-Trap-Cleanup mit Arbeitsverzeichnis, / I-0435: Kandidatenliste DEFAULT_INSTALL_DIR/{'',current,<Kanal>}/PROD_STACK_REL wird hier und in I / I-0437: Kandidatenliste wie I-0435 (Duplikat-Verdacht). Treffer aus dem alten Layout werden über e / I-0438: Sehr große Funktion mit Argumentprüfung, Assistent, Neustart im Kanal, Registrierung, .env / I-0440: env-Datei fest als '$2/.env' statt über die übliche Auflösung (vgl. I-0153) (statisch). pr / I-0446: Unit-Besitzer und INSTALL_DIR als Text verglichen, ohne Normalisierung (vgl. I-0356) (stat / I-0453: .env.local wird verschoben, bevor Images, Pins und Plattform geprüft sind; ein späterer Ab

## EG-012 (U-12) Nachweis E-0058
Verhalten: nein
Owner: I-0400 · I-0400 `compose_config_value` 8876–8910
Zu ändernde Stellen (3):
- S1: I-0175 `restore_quickstart_mounts` 2958
- S2: I-0192 `deploy_prod_repo_input_paths` 3579-3581
- S3: I-0267 `lancache_image_ref_vars` 4860-4862
Bleibt (retain): I-0400
Abweichungen: I-0175: Plan-Einträge mit '/' getrennt, ein Pfad mit '/' würde falsch zerlegt (3014; statisch, ger / I-0192: Compose-Quellen per Textmuster statt compose config; I-0175 ermittelt Bind-Quellen per sta / I-0267: Compose per Textmuster (Familie mit I-0192; Duplikat-Hypothese). Fehler von sed in der Pip / I-0400: Im Filter-Modus ist $1 nach dem shift das erste jq-Argument; die Fehlermeldung 8906 nennt

## EG-033 (U-12) Nachweis E-0064
Verhalten: J-38
Owner: I-0305 · I-0305 `copy_with_attributes` 5959–5972
Zu ändernde Stellen (6):
- S1: I-0113 `ensure_docker_userland_proxy` 1820,1833
- S2: I-0166 `copy_volume_to_dir` 2770
- S3: I-0173 `migrate_legacy_ca` 2906
- S4: I-0291 `migrate_env_for_update` 5386
- S5: I-0358 `switch_channel_dir_and_resume` 7635
- S6: I-0378 `merge_retired_ui_settings` 8286
Bleibt (retain): I-0305
Abweichungen: I-0113: Ohne Terminal bleibt die Abweichung nur mit Warnung bestehen, Rückgabe 0 → Konvergenz im u / I-0166: mapfile <<< ergibt bei leerem Manifest 1 statt 0 Zeilen (2781; statisch, nur falls path_ma / I-0173: Fehlt nur das Ziel-Zertifikat und liegt ein abweichender Ziel-Key vor: ca.crt wird kopiert / I-0291: Prüfung nach Mutation außerhalb des Snapshots: migrate_legacy_ca (5549) schreibt ins CA-St / I-0305: Bei einer Datei landet die Kopie unter dirname($2)/basename($1); weicht basename($2) ab, e / I-0358: Kopiert mit cp -p, neben copy_with_attributes I-0305 und write_file_atomically (dritter Ko / I-0378: Jede seit dem letzten Abgleich geänderte UI-Zeile überschreibt den Wert in der .env, auch

## EG-034 (U-12) Nachweis E-0064
Verhalten: nein
Owner: I-0214 · I-0214 `write_file_atomically` 4013–4053
Zu ändernde Stellen (6):
- S1: I-0099 `install_docker_apt_repo` 1503
- S2: I-0134 `append_env_line_locked` 2194
- S3: I-0175 `restore_quickstart_mounts` 3024-3025
- S4: I-0176 `migrate_quickstart_install` 3075
- S5: I-0183 `write_lancache_openrc_services` 3343,3370
- S6: I-0184 `write_lancache_systemd_units` 3406,3427,3437,3452,3466
Bleibt (retain): I-0214
Abweichungen: I-0099: Paketquelle wird per > nicht atomar geschrieben (statisch) / I-0175: Plan-Einträge mit '/' getrennt, ein Pfad mit '/' würde falsch zerlegt (3014; statisch, ger / I-0176: [ENTKRÄFTET, E-0018: leere SOT-Liste → die in lancache_sot_read 4884, Abbruch bei 3041 vor / I-0183: Befehlsstring '<setup_sh> compose <Stack-Dir>' auch in I-0184 gebaut und in I-0182 zurückg / I-0184: Literale timers.target und multi-user.target lokal, alle anderen Werte aus SOT/Konstanten  / I-0214: Zielverzeichnis wird nicht angelegt, mktemp scheitert dann (statisch; Pass 2: Aufrufer). c

## EG-068 (U-12) Nachweis E-0073
Verhalten: nein
Owner: I-0036 · I-0036 `is_absolute_path` 392–398
Zu ändernde Stellen (3):
- S1: I-0162 `path_manifest` 2678
- S2: I-0176 `migrate_quickstart_install` 3090,3102
- S3: I-0271 `volume_dir` 4913
Bleibt (retain): I-0036
Abweichungen: I-0162: sha256 und stat je Datei als eigener Prozess: bei großen Cache-Volumes sehr lange Laufzeit / I-0176: [ENTKRÄFTET, E-0018: leere SOT-Liste → die in lancache_sot_read 4884, Abbruch bei 3041 vor

## EG-101 (U-12) Nachweis E-0076
Verhalten: J-32, J-48
Owner: I-0416 · I-0416 `env_keys_snapshot` 9238–9253
Zu ändernde Stellen (4):
- S1: I-0290 `migrate_env_restore` 5339–5352
- S2: I-0291 `migrate_env_for_update` 5382-5387
- S3: I-0417 `_env_keys_restore_locked` 9254–9268
- S4: I-0419 `apply_env_change_gated` 9291–9324
Bleibt (retain): I-0416
Abweichungen: I-0291: Prüfung nach Mutation außerhalb des Snapshots: migrate_legacy_ca (5549) schreibt ins CA-St / I-0416: Ein Fehler der exists-Prüfung (z. B. unlesbare Datei) wird als 'Schlüssel fehlt' aufgezeic / I-0417: Rückgaben von set_env_assignment und remove_env_key werden nicht geprüft. Der Aufrufer I-0 / I-0419: Schreiben per set_env_key ohne with_env_lock, das Zurückschreiben in I-0418 dagegen unter

## EG-102 (U-12) Nachweis E-0076
Verhalten: nein
Owner: I-0142 · I-0142 `env_key_or_old_name` 2308–2335
Zu ändernde Stellen (3):
- S1: I-0210 `config_prod_moved_keys` 3889–3908
- S2: I-0291 `migrate_env_for_update` 5471-5475,5504-5520
- S3: I-0378 `merge_retired_ui_settings` 8256-8259
Bleibt (retain): I-0142
Abweichungen: I-0142: read eines Schlüssels außerhalb der Paarliste liefert leer ohne Fehler (statisch) / I-0210: Schlüsselliste als Literal in setup.sh, nicht aus SOT (Duplikat-Hypothese, [AG-CI-006]/[AG / I-0291: Prüfung nach Mutation außerhalb des Snapshots: migrate_legacy_ca (5549) schreibt ins CA-St / I-0378: Jede seit dem letzten Abgleich geänderte UI-Zeile überschreibt den Wert in der .env, auch

## EG-109 (U-12) Nachweis E-0076
Verhalten: J-02, J-41
Owner: I-0120 · I-0120 `env_raw_assignments` 1953–1989
Zu ändernde Stellen (15):
- S1: I-0072 `set_compose_profiles` 1059,1062
- S2: I-0137 `warn_env_key_overridden` 2230-2231
- S3: I-0141 `env_key_fill` 2288,2298
- S4: I-0142 `env_key_or_old_name` 2331
- S5: I-0143 `migrate_proxy_security_mode_for_update` 2343,2345,2348
- S6: I-0144 `migrate_dhcp_mode_for_update` 2358,2361
- S7: I-0149 `set_optional_env_path_override_if_needed` 2430,2436
- S8: I-0157 `note_env_overrides` 2570–2580
- S9: I-0176 `migrate_quickstart_install` 3089,3091
- S10: I-0203 `env_or_sot_default` 3778–3787
- S11: I-0204 `shell_or_env_value` 3788–3798
- S12: I-0211 `adopt_moved_config_prod_keys` 3936
- S13: I-0291 `migrate_env_for_update` 5396,5399,5409,5428,5436,5451-5453,5458,5461,5464,5495,5499,5504-5506,5518,5526-5527,5543,5557,5569,5578,5595,5600-5613,5677-5690
- S14: I-0420 `cmd_reset_sign_in` 9344-9347
- S15: I-0456 `(Install: .env schreiben, Verzeichnisse, Host-Services)` 11210
Bleibt (retain): I-0120
Abweichungen: I-0120: 'KEY = …' oder 'export KEY=…' werden nicht erkannt (statisch) / I-0141: Pfade 'empty' und Quelle lesen ohne Scope only auch $2.local und schreiben den Wert nach $ / I-0142: read eines Schlüssels außerhalb der Paarliste liefert leer ohne Fehler (statisch) / I-0149: Rohwert-Lesen ohne Scope only bezieht .local mit ein (wie I-0141) (statisch) / I-0176: [ENTKRÄFTET, E-0018: leere SOT-Liste → die in lancache_sot_read 4884, Abbruch bei 3041 vor / I-0204: ${!1} liest auch nicht exportierte globale Shell-Variablen von setup.sh gleichen Namens; e / I-0211: Gleicher Schlüssel aus zwei Diensten ohne Ziel (DHCP_NTP_SERVERS: dhcp-proxy, dann dhcp) → / I-0291: Prüfung nach Mutation außerhalb des Snapshots: migrate_legacy_ca (5549) schreibt ins CA-St / I-0420: '! env_raw_assignments … // die': ein Fehler der Prüfung zählt als 'nicht gesetzt' ([AG-IN / I-0456: chown nutzt die SOT-gid als uid und gid, die Meldung nennt uid (statisch). chown-Fehler nu

## EG-126 (U-12) Nachweis E-0079 (meiste Treffer)
Verhalten: J-20
Owner: I-0298 · I-0298 `require_stack_env_file` 5855–5865
Zu ändernde Stellen (2):
- S1: I-0291 `migrate_env_for_update` 5373-5376
- S2: I-0367 `cmd_update` 7969-7970
Bleibt (retain): I-0298
Abweichungen: I-0291: Prüfung nach Mutation außerhalb des Snapshots: migrate_legacy_ca (5549) schreibt ins CA-St / I-0367: resolve_stack_dir statt resolve_stack_dir_checked (wie I-0320; I-0366 prüft später). Befeh

## EG-128 (U-12) Nachweis E-0099 (meiste Treffer)
Verhalten: nein
Owner: I-0146 · I-0146 `legacy_state_path` 2375–2391
Zu ändernde Stellen (2):
- S1: I-0291 `migrate_env_for_update` 5516,5539-5540
- S2: I-0295 `backup_manifest` 5826,5830
Bleibt (retain): I-0145; I-0146
Abweichungen: I-0291: Prüfung nach Mutation außerhalb des Snapshots: migrate_legacy_ca (5549) schreibt ins CA-St / I-0295: Zwei Abbruchformen nebeneinander: '// exit $?' (5803, 5811) und '// die' (5819-5825). Auss

## EG-129 (U-12) Nachweis E-0080 (meiste Treffer)
Verhalten: J-49
Owner: I-0148 · I-0148 `legacy_dir_or_default` 2404–2421
Zu ändernde Stellen (3):
- S1: I-0147 `legacy_state_root_has_known_children` 2392–2403
- S2: I-0170 `prod_state_dir_for_key` 2844-2847
- S3: I-0291 `migrate_env_for_update` 5526-5527
Bleibt (retain): I-0148
Abweichungen: I-0170: Gesetzter Wert aus .env wird nicht geprüft (absolut?) (statisch) / I-0291: Prüfung nach Mutation außerhalb des Snapshots: migrate_legacy_ca (5549) schreibt ins CA-St

## EG-130 (U-12) Nachweis E-0080 (meiste Treffer)
Verhalten: nein
Owner: I-0169 · I-0169 `quickstart_volume_dirs` 2814–2825
Zu ändernde Stellen (1):
- S1: I-0176 `migrate_quickstart_install` 3127,3133
Bleibt (retain): I-0169
Abweichungen: I-0176: [ENTKRÄFTET, E-0018: leere SOT-Liste → die in lancache_sot_read 4884, Abbruch bei 3041 vor

## EG-133 (U-12) Nachweis E-0082 (meiste Treffer)
Verhalten: nein
Owner: I-0291 · I-0291 `migrate_env_for_update` 5353–5735
Zu ändernde Stellen (3):
- S1: I-0176 `migrate_quickstart_install` 3053-3054
- S2: I-0448 `(Install: Daten, Cache, Auto-Update)` 10646
- S3: I-0450 `(Install: DHCP)` 10797-10799,10804,10810,10814-10819,10832-10846
Bleibt (retain): I-0291@5398,5562,5625-5628,5634-5635,5638-5659,5671-5672
Abweichungen: I-0176: [ENTKRÄFTET, E-0018: leere SOT-Liste → die in lancache_sot_read 4884, Abbruch bei 3041 vor / I-0291: Prüfung nach Mutation außerhalb des Snapshots: migrate_legacy_ca (5549) schreibt ins CA-St / I-0448: Datenordner wird vor den übrigen Fragen angelegt, obwohl spätere Abschnitte Host-Änderunge / I-0450: Modusliste als Text im Prompt (10723) neben is_valid_dhcp_mode (Duplikat-Verdacht). Kein A

## EG-134 (U-12) Nachweis E-0084 (meiste Treffer)
Verhalten: J-30
Owner: NATIVE:compose-interpolation · –
Zu ändernde Stellen (3):
- S1: I-0291 `migrate_env_for_update` 5569
- S2: I-0421 `cmd_update_ip` 9461
- S3: I-0454 `render_initial_env` 11156
Bleibt (retain): –
Abweichungen: I-0291: Prüfung nach Mutation außerhalb des Snapshots: migrate_legacy_ca (5549) schreibt ins CA-St / I-0421: Ohne HTTPS-Modus wird IP_HTTPS immer auf leer geschrieben, auch wenn ein Wert vorhanden is / I-0454: Feste Schlüsselliste der Primary-.env neben der .env der Secondary (I-0438 env_text) und d

## EG-139 (U-12) Nachweis E-0087 (meiste Treffer)
Verhalten: nein
Owner: I-0301 · I-0301 `stop_stack_noting_state` 5896–5911
Zu ändernde Stellen (5):
- S1: I-0176 `migrate_quickstart_install` 3164-3165
- S2: I-0317 `cmd_backup` 6190-6191
- S3: I-0318 `backup_cleanup` 6207
- S4: I-0320 `cmd_restore` 6315-6316,6452,6473
- S5: I-0321 `restore_cleanup` 6323,6328
Bleibt (retain): I-0301
Abweichungen: I-0176: [ENTKRÄFTET, E-0018: leere SOT-Liste → die in lancache_sot_read 4884, Abbruch bei 3041 vor / I-0301: stack_was_running und stack_stopped ohne local, Übergabe an den Aufrufer per dynamischem S / I-0317: realpath (6183), utc_stamp (6192) und archive_compressor best (6197) stehen in Zuweisungen / I-0318: Rückgabe von resume_convergence_for_command ungeprüft (statisch). Befehlsstring 'setup.sh  / I-0320: Entpacken mit tar -xf ohne Prüfung des Dekompressors; archive_compressor command wird nich / I-0321: Gleiche Aufgabe wie I-0318 (Neustart nach Stopp, Konvergenz fortsetzen, Arbeitsverzeichnis

## EG-155 (U-12) Nachweis E-0093 (meiste Treffer)
Verhalten: J-19
Owner: RS:dhcp::dns_addrs · –
Zu ändernde Stellen (5):
- S1: I-0210 `config_prod_moved_keys` 3899
- S2: I-0291 `migrate_env_for_update` 5601-5602,5622-5628,5678-5679
- S3: I-0421 `cmd_update_ip` 9402,9404-9406,9463-9471
- S4: I-0450 `(Install: DHCP)` 10739-10743,10797-10799
- S5: I-0454 `render_initial_env` 11070-11071
Bleibt (retain): –
Abweichungen: I-0210: Schlüsselliste als Literal in setup.sh, nicht aus SOT (Duplikat-Hypothese, [AG-CI-006]/[AG / I-0291: Prüfung nach Mutation außerhalb des Snapshots: migrate_legacy_ca (5549) schreibt ins CA-St / I-0421: Ohne HTTPS-Modus wird IP_HTTPS immer auf leer geschrieben, auch wenn ein Wert vorhanden is / I-0450: Modusliste als Text im Prompt (10723) neben is_valid_dhcp_mode (Duplikat-Verdacht). Kein A / I-0454: Feste Schlüsselliste der Primary-.env neben der .env der Secondary (I-0438 env_text) und d

## EG-171 (U-12) Nachweis E-0098 (meiste Treffer)
Verhalten: nein
Owner: I-0242 · I-0242 `rollback_update_after_env_failure` 4475–4490
Zu ändernde Stellen (5):
- S1: I-0176 `migrate_quickstart_install` 3180-3187
- S2: I-0320 `cmd_restore` 6338-6354
- S3: I-0366 `perform_stack_update_flow` 7913-7920,7926-7934
- S4: I-0419 `apply_env_change_gated` 9317-9322
- S5: I-0424 `cmd_configure_upstream_dns` 9586-9591
Bleibt (retain): I-0242
Abweichungen: I-0176: [ENTKRÄFTET, E-0018: leere SOT-Liste → die in lancache_sot_read 4884, Abbruch bei 3041 vor / I-0320: Entpacken mit tar -xf ohne Prüfung des Dekompressors; archive_compressor command wird nich / I-0366: Mutationen vor Guard, Sicherung und Baseline: Quickstart-Migration (7820), ensure_docker_u / I-0419: Schreiben per set_env_key ohne with_env_lock, das Zurückschreiben in I-0418 dagegen unter  / I-0424: Zwei Rollback-Ebenen nacheinander: Health-Gate in I-0419 und danach eigene Prüfung mit Rol

## EG-175 (U-12) Nachweis E-0101 (meiste Treffer)
Verhalten: nein
Owner: I-0164 · I-0164 `volume_copy_recorded` 2716–2729
Zu ändernde Stellen (3):
- S1: I-0166 `copy_volume_to_dir` 2782
- S2: I-0176 `migrate_quickstart_install` 3069-3070,3076
- S3: I-0178 `rollback_quickstart_migration` 3253,3261
Bleibt (retain): I-0164
Abweichungen: I-0166: mapfile <<< ergibt bei leerem Manifest 1 statt 0 Zeilen (2781; statisch, nur falls path_ma / I-0176: [ENTKRÄFTET, E-0018: leere SOT-Liste → die in lancache_sot_read 4884, Abbruch bei 3041 vor / I-0178: Rückgabe von utc_stamp ungeprüft (3252), leerer stamp ergäbe Dir.rolledback- (statisch, ge

## EG-176 (U-12) Nachweis E-0101 (meiste Treffer)
Verhalten: J-50
Owner: I-0378 · I-0378 `merge_retired_ui_settings` 8212–8288
Zu ändernde Stellen (1):
- S1: I-0211 `adopt_moved_config_prod_keys` 3909–3961
Bleibt (retain): I-0378
Abweichungen: I-0211: Gleicher Schlüssel aus zwei Diensten ohne Ziel (DHCP_NTP_SERVERS: dhcp-proxy, dann dhcp) → / I-0378: Jede seit dem letzten Abgleich geänderte UI-Zeile überschreibt den Wert in der .env, auch

