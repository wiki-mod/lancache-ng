## EG-001 (U-02) Nachweis E-0052
Verhalten: J-01
Owner: I-0120 · I-0120 `env_raw_assignments` 1953–1989
Zu ändernde Stellen (10):
- S1: I-0119 `_compose_parse_env_value` 1925–1952
- S2: I-0121 `env_file_keys` 1990–1997
- S3: I-0122 `get_env_var` 1998–2007
- S4: I-0136 `rewrite_env_key_locked` 2211
- S5: I-0139 `validate_env_assignment` 2248-2252
- S6: I-0159 `stack_compose` 2629-2632
- S7: I-0285 `lancache_image_refs_in_env` 5230–5237
- S8: I-0286 `write_lancache_image_refs` 5253-5261
- S9: I-0390 `logbundle_redact_env_file` 8536
- S10: I-0455 `validate_initial_env` 11169
Bleibt (retain): I-0120
Abweichungen: I-0119: Eigener Nachbau des Compose-.env-Parsers ohne Escape-Behandlung in "…" und ohne ${VAR}-Auf / I-0120: 'KEY = …' oder 'export KEY=…' werden nicht erkannt (statisch) / I-0121: Liest nur $1, nicht $1.local (abweichend von env_raw_assignments) (statisch) / I-0159: Liest .local doppelt (get_env_var ohne only liest .local schon mit; 2630 erneut) – .local- / I-0285: Eigener .env-Leser per Zeilenmuster neben env_raw_assignments (Familie .env-Leser; Duplika / I-0286: Idempotenz hängt am exakten Rohvergleich 'VAR=Soll'; schreibt set_env_key quotiert, wird j / I-0390: Eigenes Zeilenmuster ^NAME= neben env_file_keys (I-0121, awk mit gleichem Muster) und get_ / I-0455: Prüfung über Selbstinspektion des Funktionstexts (declare -f) statt über eine gemeinsame S

## EG-002 (U-02) Nachweis E-0052
Verhalten: nein
Owner: I-0131 · I-0131 `env_value_is_safe` 2133–2143
Zu ändernde Stellen (1):
- S1: I-0129 `ENV_UNSAFE_CHARS_TEXT` 2121–2125
Bleibt (retain): I-0128; I-0130; I-0131
Abweichungen: I-0129: Zweite Quelle der Zeichenmenge aus env_value_is_safe (I-0131) (Duplikat-Hypothese)

## EG-003 (U-02) Nachweis E-0053
Verhalten: J-02
Owner: I-0120 · I-0120 `env_raw_assignments` 1953–1989
Zu ändernde Stellen (2):
- S1: I-0141 `env_key_fill` 2271–2307
- S2: I-0149 `set_optional_env_path_override_if_needed` 2422–2450
Bleibt (retain): I-0120
Abweichungen: I-0120: 'KEY = …' oder 'export KEY=…' werden nicht erkannt (statisch) / I-0141: Pfade 'empty' und Quelle lesen ohne Scope only auch $2.local und schreiben den Wert nach $ / I-0149: Rohwert-Lesen ohne Scope only bezieht .local mit ein (wie I-0141) (statisch)

## EG-005 (U-02) Nachweis E-0054
Verhalten: J-03, J-32
Owner: I-0136 · I-0136 `rewrite_env_key_locked` 2204–2223
Zu ändernde Stellen (9):
- S1: I-0133 `append_env_line` 2174–2180
- S2: I-0134 `append_env_line_locked` 2181–2196
- S3: I-0135 `rewrite_env_key` 2197–2203
- S4: I-0137 `warn_env_key_overridden` 2224–2232
- S5: I-0138 `set_env_key` 2233–2241
- S6: I-0140 `set_env_assignment` 2256–2270
- S7: I-0150 `remove_env_key` 2456
- S8: I-0419 `apply_env_change_gated` 9314
- S9: I-0420 `cmd_reset_sign_in` 9344-9347
Bleibt (retain): I-0132; I-0136
Abweichungen: I-0140: Existenzprüfung (2264) läuft außerhalb des Locks, das Schreiben im eigenen Lock → ein para / I-0150: Existenzprüfung außerhalb des Locks (wie I-0140) (statisch) / I-0419: Schreiben per set_env_key ohne with_env_lock, das Zurückschreiben in I-0418 dagegen unter  / I-0420: '! env_raw_assignments … // die': ein Fehler der Prüfung zählt als 'nicht gesetzt' ([AG-IN

## EG-006 (U-02) Nachweis E-0055
Verhalten: J-34
Owner: I-0454 · I-0454 `render_initial_env` 11025–11158
Zu ändernde Stellen (1):
- S1: I-0438 `cmd_secondary` 10200-10224
Bleibt (retain): I-0454; I-0455
Abweichungen: I-0438: Sehr große Funktion mit Argumentprüfung, Assistent, Neustart im Kanal, Registrierung, .env / I-0454: Feste Schlüsselliste der Primary-.env neben der .env der Secondary (I-0438 env_text) und d / I-0455: Prüfung über Selbstinspektion des Funktionstexts (declare -f) statt über eine gemeinsame S

## EG-008 (U-03) Nachweis E-0056
Verhalten: nein
Owner: I-0268 · I-0268 `lancache_sot_read` 4866–4886
Zu ändernde Stellen (3):
- S1: I-0250 `lancache_release_rows` 4579-4593
- S2: I-0269 `lancache_sot_value` 4887–4893
- S3: I-0270 `lancache_sot_list` 4894–4900
Bleibt (retain): I-0268
Abweichungen: I-0250: Eigener YAML-Ausschnittsparser nach fester Einrückung neben lancache_sot_read/_value/_list / I-0268: Leerer Wert oder leere Liste ist immer Abbruch; optional leere Listen sind nicht darstellb

## EG-028 (U-01) Nachweis E-0062
Verhalten: nein
Owner: I-0019 · I-0019 `list_items_into` 139–147
Zu ändernde Stellen (6):
- S1: I-0042 `is_valid_dhcp_ntp_list` 456
- S2: I-0048 `dns_upstream_server_problem` 573
- S3: I-0060 `host_ipv4_addresses` 815
- S4: I-0073 `compose_profiles_for` 1085-1086
- S5: I-0171 `prod_state_role_sub` 2859
- S6: I-0209 `sot_compose_env` 3876
Bleibt (retain): I-0019
Abweichungen: I-0073: Liste ausgefilterter Profile als Literal (Duplikat-Hypothese gegenüber Compose/SOT); Trim

## EG-029 (U-03) Nachweis E-0062
Verhalten: nein
Owner: I-0167 · I-0167 `prod_state_subdir` 2786–2802
Zu ändernde Stellen (1):
- S1: I-0168 `prod_state_keys` 2803–2813
Bleibt (retain): I-0167
Abweichungen: I-0167: state_dir_keys-Zeilen werden in I-0167 und I-0168 je eigenständig zerlegt (Duplikat-Hypoth

## EG-030 (U-01) Nachweis E-0063
Verhalten: J-45
Owner: I-0010 · I-0010 `print_step` 96–100
Zu ändernde Stellen (11):
- S1: I-0067 `choose_bind_ip` 989-997
- S2: I-0253 `derive_release_archive_image_tag` 4656-4686
- S3: I-0275 `lancache_channel_ref_pass` 4966-4984
- S4: I-0276 `lancache_channel_image_refs` 5020
- S5: I-0306 `backup_compose_volumes` 5989
- S6: I-0329 `_tcp_port_reachable` 6916
- S7: I-0336 `wait_for_stack_health` 7137
- S8: I-0382 `cmd_debug` 8368
- S9: I-0421 `cmd_update_ip` 9408,9442
- S10: I-0424 `cmd_configure_upstream_dns` 9558,9575
- S11: I-0459 `(Install: Health, Upstream-Prüfung, Abschluss)` 11417,11423,11429
Bleibt (retain): I-0010; I-0011; I-0012; I-0013; I-0014
Abweichungen: I-0012: print_warn schreibt auf stdout: in $(...) gefangen landet die Warnung im Rückgabewert (Hyp / I-0253: safe.directory wird aus dem Text der git-Fehlermeldung abgeleitet; bei anderer Locale grei / I-0275: Fehlerklasse über den Text 'not found' (Werkzeug-/Versionsabhängig; statisch). Hilfetext p / I-0276: Eigene Retry-Schleife (Pass 2: weitere Retry-Owner in setup.sh; Duplikat-Hypothese). max/b / I-0306: Gewolltes Überspringen des Cache-Volumes als WARN statt SKIP (Ausgabe-Klasse; vgl. print_s / I-0329: Zeitlimit 5 als Literal neben den SOT-Werten SETUP_HEALTH_* (statisch). Meldung per printf / I-0336: Rückgabe 2 von poll_until (Docker meldet failed) und Zeitablauf werden beide zu 1 (statisc / I-0382: Nicht rein lesend: runtime_env_file_for_install_dir (I-0156) kann .env.local nach .env ver / I-0421: Ohne HTTPS-Modus wird IP_HTTPS immer auf leer geschrieben, auch wenn ein Wert vorhanden is / I-0424: Zwei Rollback-Ebenen nacheinander: Health-Gate in I-0419 und danach eigene Prüfung mit Rol / I-0459: Ungesunde Installation endet mit Status 0 und gelbem Banner ([AG-INT-002], statisch). Bei

## EG-035 (U-03) Nachweis E-0064
Verhalten: J-28
Owner: I-0170 · I-0170 `prod_state_dir_for_key` 2826–2850
Zu ändernde Stellen (3):
- S1: I-0291 `migrate_env_for_update` 5538,5543
- S2: I-0451 `(Install: PTR und NTP)` 10892-10893
- S3: I-0456 `(Install: .env schreiben, Verzeichnisse, Host-Services)` 11209-11210
Bleibt (retain): I-0170
Abweichungen: I-0170: Gesetzter Wert aus .env wird nicht geprüft (absolut?) (statisch) / I-0291: Prüfung nach Mutation außerhalb des Snapshots: migrate_legacy_ca (5549) schreibt ins CA-St / I-0451: NTP_DATA_DIR wird hier aus STATE_SUBDIR_NTP gebaut, CACHE_DIR und KEA_DATA_DIR über prod_s / I-0456: chown nutzt die SOT-gid als uid und gid, die Meldung nennt uid (statisch). chown-Fehler nu

## EG-066 (U-01) Nachweis E-0073
Verhalten: nein
Owner: I-0022 · I-0022 `utc_stamp` 178–186
Zu ändernde Stellen (1):
- S1: I-0408 `print_snapshot_line` 9072
Bleibt (retain): I-0022
Abweichungen: –

## EG-070 (U-03) Nachweis E-0073
Verhalten: nein
Owner: I-0202 · I-0202 `prod_env_default` 3769–3777
Zu ändernde Stellen (8):
- S1: I-0183 `write_lancache_openrc_services` 3338-3341
- S2: I-0184 `write_lancache_systemd_units` 3395-3401
- S3: I-0209 `sot_compose_env` 3863-3875
- S4: I-0226 `host_service_manager` 4216
- S5: I-0372 `cmd_openrc_loop` 8085-8099
- S6: I-0429 `secondary_name_max` 9643–9649
- S7: I-0448 `(Install: Daten, Cache, Auto-Update)` 10666
- S8: I-0457 `(Install: Zusammenfassung, Startfrage)` 11285
Bleibt (retain): I-0202; I-0206; I-0207; I-0208
Abweichungen: I-0183: Befehlsstring '<setup_sh> compose <Stack-Dir>' auch in I-0184 gebaut und in I-0182 zurückg / I-0184: Literale timers.target und multi-user.target lokal, alle anderen Werte aus SOT/Konstanten  / I-0372: Fehler von timespan_seconds in den Zuweisungen 8090/8091/8098/8100 brechen nur über set -e / I-0448: Datenordner wird vor den übrigen Fragen angelegt, obwohl spätere Abschnitte Host-Änderunge / I-0457: Übersicht erscheint erst nach dem Schreiben von .env und Host-Services (statisch). Für dns

## EG-076 (U-01) Nachweis E-0074
Verhalten: nein
Owner: I-0075 · I-0075 `is_yes_no` 1114–1123
Zu ändernde Stellen (1):
- S1: I-0074 `confirm` 1112
Bleibt (retain): I-0075
Abweichungen: I-0074: Default 'y' (klein) zeigt [y/N], liefert aber Ja (statisch)

## EG-077 (U-01) Nachweis E-0074
Verhalten: J-37
Owner: I-0030 · I-0030 `yn_default` 335–347
Zu ändernde Stellen (10):
- S1: I-0057 `prompt_dns_local_reverse_zones` 769
- S2: I-0176 `migrate_quickstart_install` 3053
- S3: I-0291 `migrate_env_for_update` 5397
- S4: I-0373 `lancache_auto_update_should_proceed` 8135
- S5: I-0374 `cmd_auto_update` 8173
- S6: I-0379 `reconcile_auto_update_timer_state` 8301
- S7: I-0421 `cmd_update_ip` 9423
- S8: I-0424 `cmd_configure_upstream_dns` 9562,9570,9579
- S9: I-0448 `(Install: Daten, Cache, Auto-Update)` 10661
- S10: I-0451 `(Install: PTR und NTP)` 10888
Bleibt (retain): I-0030; I-0074@1106
Abweichungen: I-0074: Default 'y' (klein) zeigt [y/N], liefert aber Ja (statisch) / I-0176: [ENTKRÄFTET, E-0018: leere SOT-Liste → die in lancache_sot_read 4884, Abbruch bei 3041 vor / I-0291: Prüfung nach Mutation außerhalb des Snapshots: migrate_legacy_ca (5549) schreibt ins CA-St / I-0374: Zweiter Einstieg in perform_stack_update_flow neben cmd_update I-0367 mit anderen Vorprüfu / I-0421: Ohne HTTPS-Modus wird IP_HTTPS immer auf leer geschrieben, auch wenn ein Wert vorhanden is / I-0424: Zwei Rollback-Ebenen nacheinander: Health-Gate in I-0419 und danach eigene Prüfung mit Rol / I-0448: Datenordner wird vor den übrigen Fragen angelegt, obwohl spätere Abschnitte Host-Änderunge / I-0451: NTP_DATA_DIR wird hier aus STATE_SUBDIR_NTP gebaut, CACHE_DIR und KEA_DATA_DIR über prod_s

## EG-105 (U-01) Nachweis E-0076
Verhalten: nein
Owner: I-0034 · I-0034 `uint_in_range` 374–384
Zu ändernde Stellen (3):
- S1: I-0035 `is_positive_integer` 385–391
- S2: I-0220 `cache_size_gb_from_env` 4117–4127
- S3: I-0396 `list_kea_snapshot_ids` 8834
Bleibt (retain): I-0034
Abweichungen: I-0035: Ein-Argument-Adapter auf uint_in_range; Adapter-Muster mehrfach (vgl. is_lan_domain I-0055 / I-0220: Nur Suffix g; andere Größenangaben (z. B. m, t) ergeben rc 1 und damit den Fallback des Au / I-0396: Reihenfolge per lexikalischem sort; numerisch richtig nur bei gleicher Stellenzahl der IDs

## EG-124 (U-02) Nachweis E-0081 (meiste Treffer)
Verhalten: nein
Owner: I-0442 · I-0442 `load_script_dir_sot` 10329–10340
Zu ändernde Stellen (9):
- S1: I-0132 `with_env_lock` 2162
- S2: I-0176 `migrate_quickstart_install` 3035
- S3: I-0205 `ensure_default_install_dir` 3799–3806
- S4: I-0320 `cmd_restore` 6456
- S5: I-0366 `perform_stack_update_flow` 7821
- S6: I-0437 `own_secondary_dir` 9778
- S7: I-0438 `cmd_secondary` 9984
- S8: I-0443 `(Start: SOT und Install-Dir)` 10341–10346
- S9: I-0446 `(Install: Kanal, bestehende Installation)` 10518
Bleibt (retain): I-0442
Abweichungen: I-0176: [ENTKRÄFTET, E-0018: leere SOT-Liste → die in lancache_sot_read 4884, Abbruch bei 3041 vor / I-0320: Entpacken mit tar -xf ohne Prüfung des Dekompressors; archive_compressor command wird nich / I-0366: Mutationen vor Guard, Sicherung und Baseline: Quickstart-Migration (7820), ensure_docker_u / I-0437: Kandidatenliste wie I-0435 (Duplikat-Verdacht). Treffer aus dem alten Layout werden über e / I-0438: Sehr große Funktion mit Argumentprüfung, Assistent, Neustart im Kanal, Registrierung, .env / I-0442: Beim Neuladen nach SCRIPT_DIR-Wechsel (I-0438 9980) wird nur RUNTIME_DEFAULTS_ROWS zurückg / I-0446: Unit-Besitzer und INSTALL_DIR als Text verglichen, ohne Normalisierung (vgl. I-0356) (stat

## EG-127 (U-03) Nachweis E-0080 (meiste Treffer)
Verhalten: J-41
Owner: I-0152 · I-0152 `install_state_root` 2473–2500
Zu ändernde Stellen (2):
- S1: I-0205 `ensure_default_install_dir` 3805
- S2: I-0448 `(Install: Daten, Cache, Auto-Update)` 10614
Bleibt (retain): I-0152@2486-2488
Abweichungen: I-0152: Wert aus .env wird nicht auf absoluten Pfad geprüft, SOT-Default schon (statisch) / I-0448: Datenordner wird vor den übrigen Fragen angelegt, obwohl spätere Abschnitte Host-Änderunge

## EG-131 (U-02) Nachweis E-0080 (meiste Treffer)
Verhalten: J-05
Owner: I-0149 · I-0149 `set_optional_env_path_override_if_needed` 2422–2450
Zu ändernde Stellen (1):
- S1: I-0454 `render_initial_env` 11063,11099
Bleibt (retain): I-0149
Abweichungen: I-0149: Rohwert-Lesen ohne Scope only bezieht .local mit ein (wie I-0141) (statisch) / I-0454: Feste Schlüsselliste der Primary-.env neben der .env der Secondary (I-0438 env_text) und d

## EG-164 (U-01) Nachweis E-0096 (meiste Treffer)
Verhalten: nein
Owner: I-0026 · I-0026 `ask` 233–260
Zu ändernde Stellen (1):
- S1: I-0024 `wizard_introspect_record_prompt` 224
Bleibt (retain): I-0026
Abweichungen: I-0026: Prompt geht auf stdout, Eingabe kommt von /dev/tty: bei umgeleitetem stdout sieht der Nutz

## EG-165 (U-01) Nachweis E-0096 (meiste Treffer)
Verhalten: nein
Owner: I-0029 · I-0029 `ask_list` 314–334
Zu ändernde Stellen (1):
- S1: I-0028 `_list_answer_ok` 298
Bleibt (retain): I-0029
Abweichungen: I-0028: Anderer Check-Vertrag als ask_checked (Problemtext auf stdout, Exit 0 erwartet); Duplikats

## EG-166 (U-01) Nachweis E-0097 (meiste Treffer)
Verhalten: nein
Owner: I-0016 · I-0016 `rule_line` 106–114
Zu ändernde Stellen (1):
- S1: I-0457 `(Install: Zusammenfassung, Startfrage)` 11243-11245,11304
Bleibt (retain): I-0016
Abweichungen: I-0457: Übersicht erscheint erst nach dem Schreiben von .env und Host-Services (statisch). Für dns

## EG-169 (U-01) Nachweis E-0097 (meiste Treffer)
Verhalten: nein
Owner: I-0026 · I-0026 `ask` 233–260
Zu ändernde Stellen (8):
- S1: I-0056 `prompt_dns_upstream` 741-744,750-753
- S2: I-0057 `prompt_dns_local_reverse_zones` 770-772
- S3: I-0080 `choose_lancache_channel` 1189-1191
- S4: I-0438 `cmd_secondary` 9947,9955,10028-10029
- S5: I-0447 `(Install: Netzwerk)` 10571-10572
- S6: I-0448 `(Install: Daten, Cache, Auto-Update)` 10611-10612,10642-10644,10654-10661
- S7: I-0449 `(Install: LAN-Domain, Upstream-DNS)` 10676-10677,10683-10684
- S8: I-0451 `(Install: PTR und NTP)` 10884-10888
Bleibt (retain): I-0026
Abweichungen: I-0026: Prompt geht auf stdout, Eingabe kommt von /dev/tty: bei umgeleitetem stdout sieht der Nutz / I-0056: dns_names_joined (Namensnormalisierung) auch auf Server-IP-Liste angewandt (Hypothese: fal / I-0080: Zweite Bestätigung im Preset- und im Prompt-Pfad mit unterschiedlicher Bedingung (Preset z / I-0438: Sehr große Funktion mit Argumentprüfung, Assistent, Neustart im Kanal, Registrierung, .env / I-0447: IP-Abfrage, Portprüfung und require_separate_lan_ips stehen getrennt auch in I-0421 und I- / I-0448: Datenordner wird vor den übrigen Fragen angelegt, obwohl spätere Abschnitte Host-Änderunge / I-0449: Kommas-zu-Leerzeichen der Extra-Domains wie in I-0424 9556, neben list_items_into (Duplika / I-0451: NTP_DATA_DIR wird hier aus STATE_SUBDIR_NTP gebaut, CACHE_DIR und KEA_DATA_DIR über prod_s

## EG-187 (U-02) Nachweis E-0110 (meiste Treffer)
Verhalten: nein
Owner: I-0132 · I-0132 `with_env_lock` 2144–2173
Zu ändernde Stellen (5):
- S1: I-0156 `runtime_env_file_for_install_dir` 2555
- S2: I-0290 `migrate_env_restore` 5345
- S3: I-0319 `restore_clear_stale_env_local_if_unarchived` 6295-6296
- S4: I-0320 `cmd_restore` 6414,6426-6429
- S5: I-0453 `(Install: Beginn der Mutationen)` 10988-10990
Bleibt (retain): I-0132
Abweichungen: I-0156: Lesend benannte Auflösefunktion verschiebt Dateien als Nebeneffekt, auch in $(...) (Auftra / I-0319: utc_stamp steht ungeprüft in einer String-Zuweisung (statisch, gering) / I-0320: Entpacken mit tar -xf ohne Prüfung des Dekompressors; archive_compressor command wird nich / I-0453: .env.local wird verschoben, bevor Images, Pins und Plattform geprüft sind; ein späterer Ab

