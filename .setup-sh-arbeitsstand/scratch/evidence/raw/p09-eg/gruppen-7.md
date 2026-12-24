## EG-016 (U-11) Nachweis E-0059
Verhalten: nein
Owner: I-0244 · I-0244 `print_recovery_help` 4500–4508
Zu ändernde Stellen (24):
- S1: I-0001 `(Kopf, Bash-Guard)` 12
- S2: I-0031 `require_root` 353
- S3: I-0118 `cmd_install_requirements` 1923
- S4: I-0179 `write_lancache_host_services` 3289
- S5: I-0275 `lancache_channel_ref_pass` 4964,4975,4976,4979
- S6: I-0297 `die_no_stack_found` 5853
- S7: I-0300 `compose_stack_start` 5892
- S8: I-0317 `cmd_backup` 6215,6277
- S9: I-0320 `cmd_restore` 6307,6333,6342
- S10: I-0322 `print_usage` 6488,6496,6505,6541,6544
- S11: I-0323 `print_command_help` 6558,6576,6584,6594,6597,6614,6628,6635,6641,6654,6658,6661,6666,6675,6681,6690,6707,6741,6751,6772,6773
- S12: I-0339 `started_stack_health_gate` 7209
- S13: I-0340 `rollback_stack_update` 7308
- S14: I-0359 `update_code_plan` 7682
- S15: I-0395 `cmd_reset_to_last_known_good_config` 8817,8820
- S16: I-0415 `reset_dns_to_last_known_good_config` 9192
- S17: I-0438 `cmd_secondary` 9880,9966,10078
- S18: I-0444 `(Dispatcher)` 10445
- S19: I-0445 `(Install: Einleitung und Voraussetzungen)` 10454,10455
- S20: I-0448 `(Install: Daten, Cache, Auto-Update)` 10660,10668
- S21: I-0454 `render_initial_env` 11109,11114,11115
- S22: I-0457 `(Install: Zusammenfassung, Startfrage)` 11287,11315
- S23: I-0458 `(Install: Pull und Start)` 11364
- S24: I-0459 `(Install: Health, Upstream-Prüfung, Abschluss)` 11388,11389,11430,11431
Bleibt (retain): I-0244
Abweichungen: I-0179: Rückgabe von host_service_manager ungeprüft (3281; statisch) / I-0275: Fehlerklasse über den Text 'not found' (Werkzeug-/Versionsabhängig; statisch). Hilfetext p / I-0297: Befehlsform './setup.sh' als Literal; I-0300 nennt '$SCRIPT_DIR/setup.sh' (zwei Formen für / I-0300: Befehlsstring 'setup.sh compose <dir>' an einer weiteren Stelle (vgl. I-0182, I-0183, I-01 / I-0317: realpath (6183), utc_stamp (6192) und archive_compressor best (6197) stehen in Zuweisungen / I-0320: Entpacken mit tar -xf ohne Prüfung des Dekompressors; archive_compressor command wird nich / I-0322: Befehlsliste als Text neben dem Dispatcher (10444 ff.) und neben den case-Zweigen von I-03 / I-0323: Ausdruck für die Endungsliste '$(lines_joined ' ' "$(archive_compressor exts)")' auch in I / I-0339: Befehlsform 'setup.sh debug' ohne Install-Dir, I-0318 und I-0321 nennen ihn (Ausgabe-Owner / I-0340: Nimmt die dem Namen nach neueste config-Sicherung in BACKUP_ROOT, nicht die in diesem Lauf / I-0359: Die Planfunktion hat über pin_channel_stack (I-0280, export LANCACHE_CHANNEL_PINS) einen S / I-0395: Install-Dir-Erkennung per Heuristik: ein Zonen- oder ID-Wort, das relativ zum Arbeitsverze / I-0415: Auswahl-Ablauf wie I-0414 (Duplikat-Verdacht). canonical_dns_zone (9195) und ui_container_ / I-0438: Sehr große Funktion mit Argumentprüfung, Assistent, Neustart im Kanal, Registrierung, .env / I-0444: Zwei Argumentkonventionen: ein Teil der Befehle erhält nur ${2:-…}, weitere Argumente werd / I-0445: Hinweistexte mit Literalen './setup.sh update/debug/update-ip/--help' (Befehlsform, vgl. I / I-0448: Datenordner wird vor den übrigen Fragen angelegt, obwohl spätere Abschnitte Host-Änderunge / I-0454: Feste Schlüsselliste der Primary-.env neben der .env der Secondary (I-0438 env_text) und d / I-0457: Übersicht erscheint erst nach dem Schreiben von .env und Host-Services (statisch). Für dns / I-0458: Scheitert der Pull, ist die .env ohne Passwort-Hash geschrieben und das angezeigte generie / I-0459: Ungesunde Installation endet mit Status 0 und gelbem Banner ([AG-INT-002], statisch). Bei

## EG-044 (U-11) Nachweis E-0067
Verhalten: nein
Owner: I-0317 · I-0317 `cmd_backup` 6166–6283
Zu ändernde Stellen (1):
- S1: I-0340 `rollback_stack_update` 7225
Bleibt (retain): I-0317@6198
Abweichungen: I-0317: realpath (6183), utc_stamp (6192) und archive_compressor best (6197) stehen in Zuweisungen / I-0340: Nimmt die dem Namen nach neueste config-Sicherung in BACKUP_ROOT, nicht die in diesem Lauf

## EG-045 (U-11) Nachweis E-0067
Verhalten: nein
Owner: I-0323 · I-0323 `print_command_help` 6548–6812
Zu ändernde Stellen (1):
- S1: I-0320 `cmd_restore` 6307
Bleibt (retain): I-0323@6751
Abweichungen: I-0320: Entpacken mit tar -xf ohne Prüfung des Dekompressors; archive_compressor command wird nich / I-0323: Ausdruck für die Endungsliste '$(lines_joined ' ' "$(archive_compressor exts)")' auch in I

## EG-046 (U-11) Nachweis E-0067
Verhalten: nein
Owner: I-0317 · I-0317 `cmd_backup` 6166–6283
Zu ändernde Stellen (1):
- S1: I-0320 `cmd_restore` 6370-6371
Bleibt (retain): I-0317@6269-6278
Abweichungen: I-0317: realpath (6183), utc_stamp (6192) und archive_compressor best (6197) stehen in Zuweisungen / I-0320: Entpacken mit tar -xf ohne Prüfung des Dekompressors; archive_compressor command wird nich

## EG-047 (U-11) Nachweis E-0067
Verhalten: nein
Owner: I-0317 · I-0317 `cmd_backup` 6166–6283
Zu ändernde Stellen (1):
- S1: I-0323 `print_command_help` 6743-6746
Bleibt (retain): I-0317@6274-6276
Abweichungen: I-0317: realpath (6183), utc_stamp (6192) und archive_compressor best (6197) stehen in Zuweisungen / I-0323: Ausdruck für die Endungsliste '$(lines_joined ' ' "$(archive_compressor exts)")' auch in I

## EG-048 (U-11) Nachweis E-0067
Verhalten: J-26
Owner: I-0354 · I-0354 `set_active_channel_dir` 7499–7507
Zu ändernde Stellen (1):
- S1: I-0340 `rollback_stack_update` 7251
Bleibt (retain): I-0354
Abweichungen: I-0340: Nimmt die dem Namen nach neueste config-Sicherung in BACKUP_ROOT, nicht die in diesem Lauf / I-0354: Derselbe ln -sfn steht in I-0340 (7251) noch einmal ausprogrammiert, dort mit Rückgabe 1 s

## EG-056 (U-11) Nachweis E-0069
Verhalten: J-35
Owner: I-0367 · I-0367 `cmd_update` 7952–7981
Zu ändernde Stellen (5):
- S1: I-0374 `cmd_auto_update` 8159
- S2: I-0395 `cmd_reset_to_last_known_good_config` 8788
- S3: I-0420 `cmd_reset_sign_in` 9338
- S4: I-0421 `cmd_update_ip` 9382
- S5: I-0424 `cmd_configure_upstream_dns` 9537
Bleibt (retain): I-0367@7958-7963
Abweichungen: I-0367: resolve_stack_dir statt resolve_stack_dir_checked (wie I-0320; I-0366 prüft später). Befeh / I-0374: Zweiter Einstieg in perform_stack_update_flow neben cmd_update I-0367 mit anderen Vorprüfu / I-0395: Install-Dir-Erkennung per Heuristik: ein Zonen- oder ID-Wort, das relativ zum Arbeitsverze / I-0420: '! env_raw_assignments … // die': ein Fehler der Prüfung zählt als 'nicht gesetzt' ([AG-IN / I-0421: Ohne HTTPS-Modus wird IP_HTTPS immer auf leer geschrieben, auch wenn ein Wert vorhanden is / I-0424: Zwei Rollback-Ebenen nacheinander: Health-Gate in I-0419 und danach eigene Prüfung mit Rol

## EG-063 (U-11) Nachweis E-0070
Verhalten: nein
Owner: I-0395 · I-0395 `cmd_reset_to_last_known_good_config` 8763–8823
Zu ändernde Stellen (1):
- S1: I-0395 `cmd_reset_to_last_known_good_config` 8794-8820
Bleibt (retain): –
Abweichungen: I-0395: Install-Dir-Erkennung per Heuristik: ein Zonen- oder ID-Wort, das relativ zum Arbeitsverze

## EG-065 (U-11) Nachweis E-0070
Verhalten: nein
Owner: I-0366 · I-0366 `perform_stack_update_flow` 7805–7951
Zu ändernde Stellen (5):
- S1: I-0176 `migrate_quickstart_install` 3174
- S2: I-0334 `capture_stack_health_baseline` 7050-7051
- S3: I-0338 `wait_for_whole_stack` 7188-7189
- S4: I-0364 `stack_container_drift` 7778,7786
- S5: I-0382 `cmd_debug` 8397
Bleibt (retain): I-0324; I-0366@7831-7832
Abweichungen: I-0176: [ENTKRÄFTET, E-0018: leere SOT-Liste → die in lancache_sot_read 4884, Abbruch bei 3041 vor / I-0324: Zustand des Update-Ablaufs über Globale statt Parameter, gelesen und geschrieben an rund 4 / I-0334: Ein Service, der beim Erfassen gerade im Health-Zustand starting ist oder dessen docker in / I-0364: Fehler werden zu Begründungen bei Rückgabe 0; ein Fehler gilt damit als 'Update nötig' und / I-0366: Mutationen vor Guard, Sicherung und Baseline: Quickstart-Migration (7820), ensure_docker_u / I-0382: Nicht rein lesend: runtime_env_file_for_install_dir (I-0156) kann .env.local nach .env ver

## EG-095 (U-11) Nachweis E-0076
Verhalten: nein
Owner: I-0361 · I-0361 `export_update_resume_state` 7718–7728
Zu ändernde Stellen (2):
- S1: I-0358 `switch_channel_dir_and_resume` 7648
- S2: I-0363 `update_resume_handoff` 7744–7763
Bleibt (retain): I-0361
Abweichungen: I-0358: Kopiert mit cp -p, neben copy_with_attributes I-0305 und write_file_atomically (dritter Ko / I-0363: Übergabe per export (I-0361 7725-7727) wird im fortgesetzten Prozess vor jedem Funktionsau

## EG-172 (U-11) Nachweis E-0099 (meiste Treffer)
Verhalten: nein
Owner: I-0315 · I-0315 `write_compressed_tar` 6143–6156
Zu ändernde Stellen (2):
- S1: I-0317 `cmd_backup` 6197,6279-6280
- S2: I-0393 `cmd_create_logs_for_issue` 8754,8756-8757
Bleibt (retain): I-0315
Abweichungen: I-0317: realpath (6183), utc_stamp (6192) und archive_compressor best (6197) stehen in Zuweisungen / I-0393: Dritter Owner des Musters Subshell + umask 077 + EXIT-Trap-Cleanup mit Arbeitsverzeichnis,

## EG-173 (U-11) Nachweis E-0099 (meiste Treffer)
Verhalten: nein
Owner: I-0316 · I-0316 `_tar_through` 6157–6165
Zu ändernde Stellen (1):
- S1: I-0306 `backup_compose_volumes` 5994
Bleibt (retain): I-0316
Abweichungen: I-0306: Gewolltes Überspringen des Cache-Volumes als WARN statt SKIP (Ausgabe-Klasse; vgl. print_s

## EG-191 (U-11) Nachweis E-0111 (meiste Treffer)
Verhalten: J-25
Owner: I-0307 · I-0307 `restore_compose_volumes` 5998–6031
Zu ändernde Stellen (1):
- S1: I-0320 `cmd_restore` 6360
Bleibt (retain): I-0307@6028
Abweichungen: I-0307: Volume-Namen kommen aus den Archivnamen der Sicherung, nicht aus dem Compose-Projekt; ein  / I-0320: Entpacken mit tar -xf ohne Prüfung des Dekompressors; archive_compressor command wird nich

