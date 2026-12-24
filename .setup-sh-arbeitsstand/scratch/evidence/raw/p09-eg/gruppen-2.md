## EG-019 (U-04) Nachweis E-0061
Verhalten: nein
Owner: I-0088 · I-0088 `install_packages` 1319–1337
Zu ändernde Stellen (7):
- S1: I-0008 `(Docker-Paketnamen)` 62–85
- S2: I-0085 `host_package_manager` 1296
- S3: I-0086 `apt_install` 1307-1309
- S4: I-0089 `apk_install` 1345
- S5: I-0108 `install_docker_rpm` 1700,1704
- S6: I-0109 `install_docker_parts` 1712-1740
- S7: I-0292 `package_name_for_tool` 5743-5761
Bleibt (retain): I-0088
Abweichungen: I-0088: pacman -Syu aktualisiert das ganze System als Nebeneffekt einer Paketinstallation (statisc / I-0109: Zweiter Dispatcher über dieselbe Paketmanager-Menge wie install_packages (I-0088), gleiche / I-0292: Leerer Paketmanager (I-0085 liefert dann leer, Rückgabe 0) fällt auf den Toolnamen zurück;

## EG-020 (U-04) Nachweis E-0061
Verhalten: nein
Owner: I-0094 · I-0094 `apt_buildx_package` 1399–1411
Zu ändernde Stellen (2):
- S1: I-0093 `apt_compose_package` 1381–1398
- S2: I-0292 `package_name_for_tool` 5752-5758
Bleibt (retain): I-0094
Abweichungen: I-0093: Gleiche Schleife 'erstes verfügbares Paket der Liste' wie apt_buildx_package (Duplikat-Hyp / I-0094: Siehe I-0093 (Duplikat-Hypothese) / I-0292: Leerer Paketmanager (I-0085 liefert dann leer, Rückgabe 0) fällt auf den Toolnamen zurück;

## EG-038 (U-04) Nachweis E-0065
Verhalten: J-08
Owner: I-0189 · I-0189 `resolve_setup_bootstrap_ref` 3541–3547
Zu ändernde Stellen (1):
- S1: I-0278 `channel_follows_images` 5072
Bleibt (retain): I-0189
Abweichungen: I-0278: LANCACHE_SETUP_GIT_REF wird hier direkt gelesen, I-0189 ist ein eigener Leser derselben Va

## EG-054 (U-04) Nachweis E-0069
Verhalten: J-35
Owner: I-0444 · I-0444 `(Dispatcher)` 10347–10446
Zu ändernde Stellen (6):
- S1: I-0114 `ensure_stack_requirements_installed` 1848
- S2: I-0420 `cmd_reset_sign_in` 9339
- S3: I-0421 `cmd_update_ip` 9381
- S4: I-0424 `cmd_configure_upstream_dns` 9536
- S5: I-0438 `cmd_secondary` 9867
- S6: I-0445 `(Install: Einleitung und Voraussetzungen)` 10466
Bleibt (retain): I-0444
Abweichungen: I-0114: Werkzeuglisten über mehrere install_missing_tools-Aufrufe verteilt, curl und jq doppelt (1 / I-0420: '! env_raw_assignments … // die': ein Fehler der Prüfung zählt als 'nicht gesetzt' ([AG-IN / I-0421: Ohne HTTPS-Modus wird IP_HTTPS immer auf leer geschrieben, auch wenn ein Wert vorhanden is / I-0424: Zwei Rollback-Ebenen nacheinander: Health-Gate in I-0419 und danach eigene Prüfung mit Rol / I-0438: Sehr große Funktion mit Argumentprüfung, Assistent, Neustart im Kanal, Registrierung, .env / I-0444: Zwei Argumentkonventionen: ein Teil der Befehle erhält nur ${2:-…}, weitere Argumente werd / I-0445: Hinweistexte mit Literalen './setup.sh update/debug/update-ip/--help' (Befehlsform, vgl. I

## EG-058 (U-04) Nachweis E-0070
Verhalten: nein
Owner: I-0198 · I-0198 `ensure_public_suffix_list` 3670–3710
Zu ändernde Stellen (2):
- S1: I-0099 `install_docker_apt_repo` 1497
- S2: I-0426 `lancache_repo_file_text` 9623
Bleibt (retain): I-0198@3684
Abweichungen: I-0099: Paketquelle wird per > nicht atomar geschrieben (statisch) / I-0198: Schreibt in den Checkout; ist die Zieldatei git-getrackt, meldet git_tracked_changes danac / I-0426: Ohne Ref wird HEAD geladen (nicht gepinnt) (statisch). Kein curl-Timeout (statisch). URL-B

## EG-060 (U-04) Nachweis E-0070
Verhalten: nein
Owner: I-0436 · I-0436 `secondary_register_post` 9747–9767
Zu ändernde Stellen (2):
- S1: I-0113 `ensure_docker_userland_proxy` 1824
- S2: I-0404 `kea_dhcp4_command` 8956-8957
Bleibt (retain): I-0436@9757-9758
Abweichungen: I-0113: Ohne Terminal bleibt die Abweichung nur mit Warnung bestehen, Rückgabe 0 → Konvergenz im u / I-0404: JSON per Textverkettung ohne Maskierung von $4 (statisch) / I-0436: Fehlerabbildung von http_post_json (1/2/sonst → die) steht gleich in I-0401 (Duplikat-Verd

## EG-062 (U-04) Nachweis E-0070
Verhalten: nein
Owner: I-0096 · I-0096 `compose_v2_version` 1424–1430
Zu ändernde Stellen (3):
- S1: I-0222 `require_docker_buildx` 4144-4145
- S2: I-0393 `cmd_create_logs_for_issue` 8655-8656
- S3: I-0445 `(Install: Einleitung und Voraussetzungen)` 10484-10494
Bleibt (retain): I-0096
Abweichungen: I-0393: Dritter Owner des Musters Subshell + umask 077 + EXIT-Trap-Cleanup mit Arbeitsverzeichnis, / I-0445: Hinweistexte mit Literalen './setup.sh update/debug/update-ip/--help' (Befehlsform, vgl. I

## EG-069 (U-04) Nachweis E-0073
Verhalten: nein
Owner: I-0399 · I-0399 `json_value` 8867–8875
Zu ändernde Stellen (3):
- S1: I-0113 `ensure_docker_userland_proxy` 1792
- S2: I-0175 `restore_quickstart_mounts` 2960
- S3: I-0281 `channel_stack_commit` 5121
Bleibt (retain): I-0399
Abweichungen: I-0113: Ohne Terminal bleibt die Abweichung nur mit Warnung bestehen, Rückgabe 0 → Konvergenz im u / I-0175: Plan-Einträge mit '/' getrennt, ein Pfad mit '/' würde falsch zerlegt (3014; statisch, ger / I-0281: jq ohne vorherige Installationsprüfung: fehlt jq, scheitert 'jq -e' (127), revs bleibt lee

## EG-082 (U-04) Nachweis E-0074
Verhalten: nein
Owner: I-0107 · I-0107 `docker_rpm_repo_url` 1646–1657
Zu ändernde Stellen (1):
- S1: I-0099 `install_docker_apt_repo` 1497,1503
Bleibt (retain): I-0107
Abweichungen: I-0099: Paketquelle wird per > nicht atomar geschrieben (statisch)

## EG-112 (U-04) Nachweis E-0077 (meiste Treffer)
Verhalten: nein
Owner: I-0095 · I-0095 `verify_docker_installation` 1412–1423
Zu ändernde Stellen (3):
- S1: I-0097 `ensure_apt_docker_client` 1436-1446
- S2: I-0114 `ensure_stack_requirements_installed` 1873-1876,1885-1888
- S3: I-0222 `require_docker_buildx` 4143-4145
Bleibt (retain): I-0095
Abweichungen: I-0114: Werkzeuglisten über mehrere install_missing_tools-Aufrufe verteilt, curl und jq doppelt (1

## EG-115 (U-04) Nachweis E-0094 (meiste Treffer)
Verhalten: J-52
Owner: I-0293 · I-0293 `install_missing_tools` 5764–5785
Zu ändernde Stellen (25):
- S1: I-0052 `dns_upstream_answers` 668
- S2: I-0099 `install_docker_apt_repo` 1491
- S3: I-0108 `install_docker_rpm` 1693,1702
- S4: I-0114 `ensure_stack_requirements_installed` 1857-1871
- S5: I-0115 `install_health_gate_tools` 1891–1897
- S6: I-0116 `install_secret_generator_tools` 1898–1910
- S7: I-0117 `REQUIREMENTS_TEXT` 1911–1916
- S8: I-0132 `with_env_lock` 2161
- S9: I-0175 `restore_quickstart_mounts` 2957
- S10: I-0198 `ensure_public_suffix_list` 3682
- S11: I-0200 `set_ui_password_hash` 3731
- S12: I-0317 `cmd_backup` 6188
- S13: I-0320 `cmd_restore` 6312-6313
- S14: I-0328 `require_functional_check_tool` 6892–6903
- S15: I-0331 `_verify_healthz_endpoint` 6958
- S16: I-0333 `verify_stack_functional_health` 7033
- S17: I-0366 `perform_stack_update_flow` 7818,7828
- S18: I-0367 `cmd_update` 7976
- S19: I-0393 `cmd_create_logs_for_issue` 8611
- S20: I-0406 `reset_kea_to_last_known_good_config` 8989
- S21: I-0414 `reset_stack_to_last_known_good_config` 9129
- S22: I-0415 `reset_dns_to_last_known_good_config` 9175
- S23: I-0419 `apply_env_change_gated` 9307
- S24: I-0438 `cmd_secondary` 9903
- S25: I-0445 `(Install: Einleitung und Voraussetzungen)` 10478
Bleibt (retain): I-0293
Abweichungen: I-0052: Prüfung kann über install_missing_tools eine Paketinstallation (B) auslösen (Pass 2 transi / I-0099: Paketquelle wird per > nicht atomar geschrieben (statisch) / I-0114: Werkzeuglisten über mehrere install_missing_tools-Aufrufe verteilt, curl und jq doppelt (1 / I-0116: Leere Generatorliste → mapfile liefert ein leeres Element an install_missing_tools (statis / I-0117: Zweite, handgepflegte Quelle der Werkzeugmenge aus I-0114 (Duplikat-Hypothese) / I-0175: Plan-Einträge mit '/' getrennt, ein Pfad mit '/' würde falsch zerlegt (3014; statisch, ger / I-0198: Schreibt in den Checkout; ist die Zieldatei git-getrackt, meldet git_tracked_changes danac / I-0200: ${#password} zählt Zeichen, die Grenze des Tools gilt in Bytes; Mehrbyte-UTF-8 kann sie üb / I-0293: Doppelte Paketnamen (z. B. ss und ip → iproute2) werden nicht zusammengefasst (statisch, g / I-0317: realpath (6183), utc_stamp (6192) und archive_compressor best (6197) stehen in Zuweisungen / I-0320: Entpacken mit tar -xf ohne Prüfung des Dekompressors; archive_compressor command wird nich / I-0328: Eigene Werkzeugprüfung neben install_missing_tools (I-0293) und tool_usable (I-0294) (Dupl / I-0331: Prüft curl auf dem Host, ausgeführt wird curl aber im Proxy-Container (statisch). Port aus / I-0333: Die DNS-Probe akzeptiert jede nicht leere Antwort und prüft nicht, ob sie auf den Proxy ze / I-0366: Mutationen vor Guard, Sicherung und Baseline: Quickstart-Migration (7820), ensure_docker_u / I-0367: resolve_stack_dir statt resolve_stack_dir_checked (wie I-0320; I-0366 prüft später). Befeh / I-0393: Dritter Owner des Musters Subshell + umask 077 + EXIT-Trap-Cleanup mit Arbeitsverzeichnis, / I-0406: Eine übergebene Snapshot-ID wird nicht wie in list_kea_snapshot_ids auf Ziffern geprüft un / I-0414: Auswahl-Ablauf (Liste umgekehrt ausgeben, ohne ID den ersten nehmen, ID in Liste suchen, R / I-0415: Auswahl-Ablauf wie I-0414 (Duplikat-Verdacht). canonical_dns_zone (9195) und ui_container_ / I-0419: Schreiben per set_env_key ohne with_env_lock, das Zurückschreiben in I-0418 dagegen unter  / I-0438: Sehr große Funktion mit Argumentprüfung, Assistent, Neustart im Kanal, Registrierung, .env / I-0445: Hinweistexte mit Literalen './setup.sh update/debug/update-ip/--help' (Befehlsform, vgl. I

## EG-116 (U-04) Nachweis E-0077 (meiste Treffer)
Verhalten: nein
Owner: I-0088 · I-0088 `install_packages` 1319–1337
Zu ändernde Stellen (3):
- S1: I-0089 `apk_install` 1344
- S2: I-0099 `install_docker_apt_repo` 1490,1505
- S3: I-0101 `install_docker_apt` 1532
Bleibt (retain): I-0088@1331
Abweichungen: I-0088: pacman -Syu aktualisiert das ganze System als Nebeneffekt einer Paketinstallation (statisc / I-0099: Paketquelle wird per > nicht atomar geschrieben (statisch) / I-0101: apt-get update an mehreren Stellen (I-0088, I-0099, I-0101) (Duplikat-Hypothese)

## EG-117 (U-04) Nachweis E-0085 (meiste Treffer)
Verhalten: nein
Owner: I-0096 · I-0096 `compose_v2_version` 1424–1430
Zu ändernde Stellen (1):
- S1: I-0092 `apt_docker_compose_is_v2` 1370–1380
Bleibt (retain): I-0096
Abweichungen: I-0092: '2:' trifft auch eine Epoch 2 mit Version 1.x (statisch)

## EG-118 (U-04) Nachweis E-0077 (meiste Treffer)
Verhalten: nein
Owner: I-0105 · I-0105 `rpm_conflicting_docker_packages_for` 1606–1627
Zu ändernde Stellen (3):
- S1: I-0104 `rpm_conflicting_docker_packages` 1603
- S2: I-0107 `docker_rpm_repo_url` 1646–1657
- S3: I-0108 `install_docker_rpm` 1687
Bleibt (retain): I-0105
Abweichungen: I-0105: Paketnamen-Literale außerhalb I-0008 (Owner-Bruch-Hypothese)

## EG-181 (U-04) Nachweis E-0107
Verhalten: J-09
Owner: SOT:platform_arch · –
Zu ändernde Stellen (2):
- S1: I-0223 `host_arch_and_platform` 4147–4156
- S2: I-0224 `host_image_platform` 4157–4171
Bleibt (retain): –
Abweichungen: I-0224: Plattform-Zuordnung als Literal-Tabelle; Abgleich mit einem kanonischen Plattform-Inventar

