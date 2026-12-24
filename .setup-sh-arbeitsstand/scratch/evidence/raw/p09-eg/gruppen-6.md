## EG-007 (U-09) Nachweis E-0055
Verhalten: nein
Owner: SOT:schema · –
Zu ändernde Stellen (5):
- S1: I-0056 `prompt_dns_upstream` 731
- S2: I-0424 `cmd_configure_upstream_dns` 9568-9583
- S3: I-0438 `cmd_secondary` 10166
- S4: I-0454 `render_initial_env` 11122-11124
- S5: I-0459 `(Install: Health, Upstream-Prüfung, Abschluss)` 11384
Bleibt (retain): –
Abweichungen: I-0056: dns_names_joined (Namensnormalisierung) auch auf Server-IP-Liste angewandt (Hypothese: fal / I-0424: Zwei Rollback-Ebenen nacheinander: Health-Gate in I-0419 und danach eigene Prüfung mit Rol / I-0438: Sehr große Funktion mit Argumentprüfung, Assistent, Neustart im Kanal, Registrierung, .env / I-0454: Feste Schlüsselliste der Primary-.env neben der .env der Secondary (I-0438 env_text) und d / I-0459: Ungesunde Installation endet mit Status 0 und gelbem Banner ([AG-INT-002], statisch). Bei

## EG-010 (U-09) Nachweis E-0057
Verhalten: nein
Owner: SOT:DHCP_MODES · –
Zu ändernde Stellen (4):
- S1: I-0069 `is_valid_dhcp_mode` 1021–1030
- S2: I-0144 `migrate_dhcp_mode_for_update` 2360
- S3: I-0291 `migrate_env_for_update` 5585
- S4: I-0450 `(Install: DHCP)` 10723
Bleibt (retain): –
Abweichungen: I-0069: DHCP-Modusliste als Literal (Duplikat-Hypothese gegenüber SOT/Compose/Rust) / I-0291: Prüfung nach Mutation außerhalb des Snapshots: migrate_legacy_ca (5549) schreibt ins CA-St / I-0450: Modusliste als Text im Prompt (10723) neben is_valid_dhcp_mode (Duplikat-Verdacht). Kein A

## EG-017 (U-13) Nachweis E-0060
Verhalten: nein
Owner: I-0444 · I-0444 `(Dispatcher)` 10347–10446
Zu ändernde Stellen (2):
- S1: I-0322 `print_usage` 6479–6547
- S2: I-0323 `print_command_help` 6548–6812
Bleibt (retain): I-0444
Abweichungen: I-0322: Befehlsliste als Text neben dem Dispatcher (10444 ff.) und neben den case-Zweigen von I-03 / I-0323: Ausdruck für die Endungsliste '$(lines_joined ' ' "$(archive_compressor exts)")' auch in I / I-0444: Zwei Argumentkonventionen: ein Teil der Befehle erhält nur ${2:-…}, weitere Argumente werd

## EG-023 (U-09) Nachweis E-0061
Verhalten: J-20
Owner: I-0027 · I-0027 `ask_checked` 261–289
Zu ändernde Stellen (5):
- S1: I-0028 `_list_answer_ok` 302
- S2: I-0048 `dns_upstream_server_problem` 563–598
- S3: I-0049 `dns_upstream_zone_problem` 599–628
- S4: I-0054 `lan_domain_problem` 689–708
- S5: I-0055 `is_lan_domain` 709–717
Bleibt (retain): I-0027
Abweichungen: I-0027: Temp-Datei bleibt bei exit in Normalize/Check/ask liegen (kein trap im Element); Check läu / I-0028: Anderer Check-Vertrag als ask_checked (Problemtext auf stdout, Exit 0 erwartet); Duplikats / I-0049: Normalisierte zone wird mit nicht normalisierten Listen verglichen ($3 nicht klein, $2/$3  / I-0054: $2 wird ohne Normalisierung verglichen (statisch); Namensprüfung mit Meldung 'is no valid  / I-0055: Adapter Problemtext → Exit-Status; Adapter-Muster mehrfach (vgl. I-0035)

## EG-024 (U-09) Nachweis E-0062
Verhalten: nein
Owner: I-0049 · I-0049 `dns_upstream_zone_problem` 599–628
Zu ändernde Stellen (1):
- S1: I-0049 `dns_upstream_zone_problem` 609,616
Bleibt (retain): –
Abweichungen: I-0049: Normalisierte zone wird mit nicht normalisierten Listen verglichen ($3 nicht klein, $2/$3

## EG-031 (U-13) Nachweis E-0063
Verhalten: nein
Owner: I-0015 · I-0015 `die` 105–105
Zu ändernde Stellen (3):
- S1: I-0066 `free_bind_ip_suggestion` 958-959
- S2: I-0245 `die_with_recovery_help` 4509–4517
- S3: I-0247 `is_release_tag` 4539-4540
Bleibt (retain): I-0015
Abweichungen: I-0245: Zweiter Abbruchpfad neben die (Duplikat-Hypothese; Pass 2)

## EG-036 (U-13) Nachweis E-0064
Verhalten: nein
Owner: I-0405 · I-0405 `kea_snapshot_host_dir` 8960–8976
Zu ändernde Stellen (1):
- S1: I-0393 `cmd_create_logs_for_issue` 8730-8732
Bleibt (retain): I-0405
Abweichungen: I-0393: Dritter Owner des Musters Subshell + umask 077 + EXIT-Trap-Cleanup mit Arbeitsverzeichnis, / I-0405: I-0393 nimmt für dieselbe Kea-Snapshot-Ablage fest '$kea_dir/config-snapshots', dieses Ele

## EG-050 (U-09) Nachweis E-0067
Verhalten: J-46
Owner: I-0414 · I-0414 `reset_stack_to_last_known_good_config` 9119–9162
Zu ändernde Stellen (2):
- S1: I-0406 `reset_kea_to_last_known_good_config` 9024-9040
- S2: I-0415 `reset_dns_to_last_known_good_config` 9204-9228
Bleibt (retain): I-0409; I-0414@9137-9153
Abweichungen: I-0406: Eine übergebene Snapshot-ID wird nicht wie in list_kea_snapshot_ids auf Ziffern geprüft un / I-0414: Auswahl-Ablauf (Liste umgekehrt ausgeben, ohne ID den ersten nehmen, ID in Liste suchen, R / I-0415: Auswahl-Ablauf wie I-0414 (Duplikat-Verdacht). canonical_dns_zone (9195) und ui_container_

## EG-052 (U-09) Nachweis E-0068
Verhalten: nein
Owner: I-0413 · I-0413 `ui_container_exec` 9107–9118
Zu ändernde Stellen (2):
- S1: I-0083 `run_kea_dhcp_activation_preflight` 1255
- S2: I-0423 `_dns_upstream_conf_round` 9516,9523
Bleibt (retain): I-0413
Abweichungen: I-0083: Preflight startet und stoppt einen Container (P) als Teil einer Prüfung (Auftrag §10.2 'ke / I-0413: Bei Erfolg wird alles außer der letzten Zeile verworfen, auch Warnungen auf stderr ([AG-IN / I-0423: Prüfung per Textsuche in der ganzen Datei: dass die Server unter forward_zones_recurse ste

## EG-057 (U-13) Nachweis E-0070
Verhalten: nein
Owner: I-0110 · I-0110 `poll_until` 1743–1763
Zu ändernde Stellen (1):
- S1: I-0276 `lancache_channel_image_refs` 5036-5056
Bleibt (retain): I-0110
Abweichungen: I-0276: Eigene Retry-Schleife (Pass 2: weitere Retry-Owner in setup.sh; Duplikat-Hypothese). max/b

## EG-059 (U-13) Nachweis E-0070
Verhalten: nein
Owner: I-0397 · I-0397 `http_post_json` 8841–8858
Zu ändernde Stellen (2):
- S1: I-0401 `kea_ctrl_send` 8918-8923
- S2: I-0436 `secondary_register_post` 9761-9765
Bleibt (retain): I-0397; I-0398
Abweichungen: I-0397: Kein Timeout gesetzt (statisch). Fehler von curl_user_config in der Prozesssubstitution wi / I-0436: Fehlerabbildung von http_post_json (1/2/sonst → die) steht gleich in I-0401 (Duplikat-Verd

## EG-064 (U-09) Nachweis E-0070
Verhalten: J-21
Owner: I-0406 · I-0406 `reset_kea_to_last_known_good_config` 8977–9058
Zu ändernde Stellen (1):
- S1: I-0459 `(Install: Health, Upstream-Prüfung, Abschluss)` 11400
Bleibt (retain): I-0406@9008
Abweichungen: I-0406: Eine übergebene Snapshot-ID wird nicht wie in list_kea_snapshot_ids auf Ziffern geprüft un / I-0459: Ungesunde Installation endet mit Status 0 und gelbem Banner ([AG-INT-002], statisch). Bei

## EG-073 (U-09) Nachweis E-0074
Verhalten: J-47
Owner: I-0059 · I-0059 `pxe_boot_pointer_answers_are_complete` 789–797
Zu ändernde Stellen (1):
- S1: I-0291 `migrate_env_for_update` 5656-5658
Bleibt (retain): I-0059
Abweichungen: I-0291: Prüfung nach Mutation außerhalb des Snapshots: migrate_legacy_ca (5549) schreibt ins CA-St

## EG-078 (U-09) Nachweis E-0074
Verhalten: nein
Owner: I-0077 · I-0077 `confirm_flag` 1131–1138
Zu ändernde Stellen (5):
- S1: I-0057 `prompt_dns_local_reverse_zones` 773
- S2: I-0438 `cmd_secondary` 10217
- S3: I-0447 `(Install: Netzwerk)` 10574
- S4: I-0448 `(Install: Daten, Cache, Auto-Update)` 10663
- S5: I-0451 `(Install: PTR und NTP)` 10890
Bleibt (retain): I-0077
Abweichungen: I-0438: Sehr große Funktion mit Argumentprüfung, Assistent, Neustart im Kanal, Registrierung, .env / I-0447: IP-Abfrage, Portprüfung und require_separate_lan_ips stehen getrennt auch in I-0421 und I- / I-0448: Datenordner wird vor den übrigen Fragen angelegt, obwohl spätere Abschnitte Host-Änderunge / I-0451: NTP_DATA_DIR wird hier aus STATE_SUBDIR_NTP gebaut, CACHE_DIR und KEA_DATA_DIR über prod_s

## EG-080 (U-09) Nachweis E-0074
Verhalten: nein
Owner: I-0053 · I-0053 `is_dns_forward_scope` 682–688
Zu ändernde Stellen (1):
- S1: I-0056 `prompt_dns_upstream` 746
Bleibt (retain): I-0053
Abweichungen: I-0056: dns_names_joined (Namensnormalisierung) auch auf Server-IP-Liste angewandt (Hypothese: fal

## EG-099 (U-09) Nachweis E-0076
Verhalten: J-21, J-22
Owner: RS:dhcp::kea-rollback · –
Zu ändernde Stellen (5):
- S1: I-0401 `kea_ctrl_send` 8911–8925
- S2: I-0402 `kea_ctrl_post` 8926–8935
- S3: I-0403 `kea_reply_check` 8936–8950
- S4: I-0404 `kea_dhcp4_command` 8951–8959
- S5: I-0406 `reset_kea_to_last_known_good_config` 8977–9058
Bleibt (retain): I-0396; I-0405
Abweichungen: I-0396: Reihenfolge per lexikalischem sort; numerisch richtig nur bei gleicher Stellenzahl der IDs / I-0402: 'exit $?' in einer Funktion beendet den aufrufenden Prozess bzw. die Subshell statt zurück / I-0403: Bei Array-Antworten wird nur das erste Element geprüft (statisch) / I-0404: JSON per Textverkettung ohne Maskierung von $4 (statisch) / I-0405: I-0393 nimmt für dieselbe Kea-Snapshot-Ablage fest '$kea_dir/config-snapshots', dieses Ele / I-0406: Eine übergebene Snapshot-ID wird nicht wie in list_kea_snapshot_ids auf Ziffern geprüft un

## EG-111 (U-09) Nachweis E-0076
Verhalten: J-18
Owner: SOT:schema · –
Zu ändernde Stellen (18):
- S1: I-0037 `is_dnsmasq_subnet_start` 399–407
- S2: I-0038 `is_valid_dhcp_proxy_interface` 408–414
- S3: I-0041 `is_valid_dhcp_ntp_server` 437–446
- S4: I-0042 `is_valid_dhcp_ntp_list` 447–459
- S5: I-0071 `validate_ui_session_ttl_seconds` 1040–1049
- S6: I-0143 `migrate_proxy_security_mode_for_update` 2336–2351
- S7: I-0151 `drop_non_positive_env_key` 2462–2472
- S8: I-0216 `require_env_value_for_update` 4072–4081
- S9: I-0220 `cache_size_gb_from_env` 4125
- S10: I-0291 `migrate_env_for_update` 5392,5400,5490,5566,5620-5621,5632-5633,5636-5637,5664-5667,5670,5673
- S11: I-0406 `reset_kea_to_last_known_good_config` 9000
- S12: I-0421 `cmd_update_ip` 9415,9426,9438
- S13: I-0438 `cmd_secondary` 10147
- S14: I-0447 `(Install: Netzwerk)` 10568,10582,10599
- S15: I-0448 `(Install: Daten, Cache, Auto-Update)` 10630,10635
- S16: I-0449 `(Install: LAN-Domain, Upstream-DNS)` 10678
- S17: I-0450 `(Install: DHCP)` 10768-10776,10795,10808,10812,10862-10864
- S18: I-0453 `(Install: Beginn der Mutationen)` 11023
Bleibt (retain): –
Abweichungen: I-0038: Grenze 64 weicht von Linux IFNAMSIZ (15 Zeichen) ab (statisch) / I-0220: Nur Suffix g; andere Größenangaben (z. B. m, t) ergeben rc 1 und damit den Fallback des Au / I-0291: Prüfung nach Mutation außerhalb des Snapshots: migrate_legacy_ca (5549) schreibt ins CA-St / I-0406: Eine übergebene Snapshot-ID wird nicht wie in list_kea_snapshot_ids auf Ziffern geprüft un / I-0421: Ohne HTTPS-Modus wird IP_HTTPS immer auf leer geschrieben, auch wenn ein Wert vorhanden is / I-0438: Sehr große Funktion mit Argumentprüfung, Assistent, Neustart im Kanal, Registrierung, .env / I-0447: IP-Abfrage, Portprüfung und require_separate_lan_ips stehen getrennt auch in I-0421 und I- / I-0448: Datenordner wird vor den übrigen Fragen angelegt, obwohl spätere Abschnitte Host-Änderunge / I-0449: Kommas-zu-Leerzeichen der Extra-Domains wie in I-0424 9556, neben list_items_into (Duplika / I-0450: Modusliste als Text im Prompt (10723) neben is_valid_dhcp_mode (Duplikat-Verdacht). Kein A / I-0453: .env.local wird verschoben, bevor Images, Pins und Plattform geprüft sind; ein späterer Ab

## EG-136 (U-09) Nachweis E-0086 (meiste Treffer)
Verhalten: nein
Owner: I-0325 · I-0325 `service_container_id` 6823–6833
Zu ändernde Stellen (2):
- S1: I-0083 `run_kea_dhcp_activation_preflight` 1249-1250
- S2: I-0422 `dns_upstream_is_live` 9496-9497
Bleibt (retain): I-0325
Abweichungen: I-0083: Preflight startet und stoppt einen Container (P) als Teil einer Prüfung (Auftrag §10.2 'ke / I-0325: Liefert bei mehreren Containern eines Service mehrere IDs; die Leser behandeln die Ausgabe

## EG-163 (U-09) Nachweis E-0096 (meiste Treffer)
Verhalten: nein
Owner: I-0410 · I-0410 `confirm_snapshot_rollback` 9083–9092
Zu ändernde Stellen (7):
- S1: I-0083 `run_kea_dhcp_activation_preflight` 1263-1264,1275-1276
- S2: I-0395 `cmd_reset_to_last_known_good_config` 8772
- S3: I-0420 `cmd_reset_sign_in` 9333,9351-9353
- S4: I-0421 `cmd_update_ip` 9447
- S5: I-0424 `cmd_configure_upstream_dns` 9581
- S6: I-0446 `(Install: Kanal, bestehende Installation)` 10528,10537-10538
- S7: I-0450 `(Install: DHCP)` 10789-10790
Bleibt (retain): I-0410
Abweichungen: I-0083: Preflight startet und stoppt einen Container (P) als Teil einer Prüfung (Auftrag §10.2 'ke / I-0395: Install-Dir-Erkennung per Heuristik: ein Zonen- oder ID-Wort, das relativ zum Arbeitsverze / I-0420: '! env_raw_assignments … // die': ein Fehler der Prüfung zählt als 'nicht gesetzt' ([AG-IN / I-0421: Ohne HTTPS-Modus wird IP_HTTPS immer auf leer geschrieben, auch wenn ein Wert vorhanden is / I-0424: Zwei Rollback-Ebenen nacheinander: Health-Gate in I-0419 und danach eigene Prüfung mit Rol / I-0446: Unit-Besitzer und INSTALL_DIR als Text verglichen, ohne Normalisierung (vgl. I-0356) (stat / I-0450: Modusliste als Text im Prompt (10723) neben is_valid_dhcp_mode (Duplikat-Verdacht). Kein A

## EG-168 (U-13) Nachweis E-0097 (meiste Treffer)
Verhalten: nein
Owner: I-0382 · I-0382 `cmd_debug` 8341–8403
Zu ändernde Stellen (2):
- S1: I-0336 `wait_for_stack_health` 7129-7139
- S2: I-0393 `cmd_create_logs_for_issue` 8694-8699
Bleibt (retain): I-0382@8358-8371
Abweichungen: I-0336: Rückgabe 2 von poll_until (Docker meldet failed) und Zeitablauf werden beide zu 1 (statisc / I-0382: Nicht rein lesend: runtime_env_file_for_install_dir (I-0156) kann .env.local nach .env ver / I-0393: Dritter Owner des Musters Subshell + umask 077 + EXIT-Trap-Cleanup mit Arbeitsverzeichnis,

## EG-170 (U-13) Nachweis E-0097 (meiste Treffer)
Verhalten: nein
Owner: I-0457 · I-0457 `(Install: Zusammenfassung, Startfrage)` 11238–11315
Zu ändernde Stellen (5):
- S1: I-0393 `cmd_create_logs_for_issue` 8761
- S2: I-0421 `cmd_update_ip` 9409-9410,9443-9444
- S3: I-0424 `cmd_configure_upstream_dns` 9559-9562,9576-9579
- S4: I-0452 `(Install: Admin-UI-Zugang)` 10950-10951
- S5: I-0459 `(Install: Health, Upstream-Prüfung, Abschluss)` 11411,11413,11424,11426,11436
Bleibt (retain): I-0457@11246-11303
Abweichungen: I-0393: Dritter Owner des Musters Subshell + umask 077 + EXIT-Trap-Cleanup mit Arbeitsverzeichnis, / I-0421: Ohne HTTPS-Modus wird IP_HTTPS immer auf leer geschrieben, auch wenn ein Wert vorhanden is / I-0424: Zwei Rollback-Ebenen nacheinander: Health-Gate in I-0419 und danach eigene Prüfung mit Rol / I-0452: Nur die zweite IP wird per ensure_host_ipv4 angeboten, die HTTP-IP nicht; I-0421 bietet be / I-0457: Übersicht erscheint erst nach dem Schreiben von .env und Host-Services (statisch). Für dns / I-0459: Ungesunde Installation endet mit Status 0 und gelbem Banner ([AG-INT-002], statisch). Bei

## EG-174 (U-13) Nachweis E-0100 (meiste Treffer)
Verhalten: nein
Owner: I-0243 · I-0243 `die_convergence_kept_paused` 4491–4499
Zu ändernde Stellen (1):
- S1: I-0320 `cmd_restore` 6352
Bleibt (retain): I-0243
Abweichungen: I-0243: Hält die Pause nicht selbst fest: Ist noch der Trap aus I-0236 aktiv und COMPLETED nicht 1 / I-0320: Entpacken mit tar -xf ohne Prüfung des Dekompressors; archive_compressor command wird nich

## EG-180 (U-13) Nachweis E-0106
Verhalten: nein
Owner: I-0389 · I-0389 `logbundle_capture` 8513–8524
Zu ändernde Stellen (3):
- S1: I-0067 `choose_bind_ip` 994,997
- S2: I-0392 `logbundle_host_path_listing` 8591
- S3: I-0393 `cmd_create_logs_for_issue` 8655-8657,8661,8665,8667,8669
Bleibt (retain): I-0389
Abweichungen: I-0389: Schreibt per '>' statt über write_file_atomically (vgl. I-0313) (statisch) / I-0392: ls-Fehler wird als Text angehängt, Rückgabe dann 0 ([AG-INT-002], statisch). Schreiben per / I-0393: Dritter Owner des Musters Subshell + umask 077 + EXIT-Trap-Cleanup mit Arbeitsverzeichnis,

