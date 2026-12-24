## EG-009 (U-10) Nachweis E-0056
Verhalten: nein
Owner: I-0384 · I-0384 `managed_secret_rows` 8417–8425
Zu ändernde Stellen (3):
- S1: I-0126 `generate_secret_value` 2063-2065
- S2: I-0383 `managed_secret_env_keys` 8404–8416
- S3: I-0386 `env_key_is_secret` 8437–8450
Bleibt (retain): I-0384
Abweichungen: I-0126: managed=$(managed_secret_env_keys) ohne '// exit $?' (sonst überall üblich); in Kontexten  / I-0383: Zweiter awk-Leser derselben SOT-Zeilen neben I-0384 (Feldpositionen an zwei Stellen) (Dupl / I-0386: Namensmuster als Literale; ein Secret-Schlüssel, der in keiner SOT-Zeile steht und keinem

## EG-026 (U-08) Nachweis E-0062
Verhalten: nein
Owner: I-0433 · I-0433 `is_secondary_name` 9673–9681
Zu ändernde Stellen (2):
- S1: I-0430 `secondary_name_rule` 9650–9658
- S2: I-0438 `cmd_secondary` 9878
Bleibt (retain): I-0433
Abweichungen: I-0430: Regeltext ist eine zweite Darstellung der Prüfung in I-0433/I-0039 (Text und Regex getrenn / I-0433: 'exit $?' in einer Prädikatfunktion beendet bei SOT-Fehler den Prozess bzw. die Subshell s / I-0438: Sehr große Funktion mit Argumentprüfung, Assistent, Neustart im Kanal, Registrierung, .env

## EG-053 (U-08) Nachweis E-0068
Verhalten: nein
Owner: I-0447 · I-0447 `(Install: Netzwerk)` 10541–10602
Zu ändernde Stellen (4):
- S1: I-0218 `secondary_https_bind` 4092–4104
- S2: I-0421 `cmd_update_ip` 9415-9453
- S3: I-0438 `cmd_secondary` 9952-10046
- S4: I-0452 `(Install: Admin-UI-Zugang)` 10971
Bleibt (retain): I-0447@10551-10599
Abweichungen: I-0421: Ohne HTTPS-Modus wird IP_HTTPS immer auf leer geschrieben, auch wenn ein Wert vorhanden is / I-0438: Sehr große Funktion mit Argumentprüfung, Assistent, Neustart im Kanal, Registrierung, .env / I-0447: IP-Abfrage, Portprüfung und require_separate_lan_ips stehen getrennt auch in I-0421 und I- / I-0452: Nur die zweite IP wird per ensure_host_ipv4 angeboten, die HTTP-IP nicht; I-0421 bietet be

## EG-055 (U-08) Nachweis E-0069
Verhalten: nein
Owner: I-0456 · I-0456 `(Install: .env schreiben, Verzeichnisse, Host-Services)` 11180–11237
Zu ändernde Stellen (1):
- S1: I-0438 `cmd_secondary` 9898,9948,9978,10098-10261
Bleibt (retain): I-0445@10471; I-0446@10506,10512; I-0453@11004-11009; I-0456@11185-11230; I-0458@11325-11367; I-0459@11372
Abweichungen: I-0438: Sehr große Funktion mit Argumentprüfung, Assistent, Neustart im Kanal, Registrierung, .env / I-0445: Hinweistexte mit Literalen './setup.sh update/debug/update-ip/--help' (Befehlsform, vgl. I / I-0446: Unit-Besitzer und INSTALL_DIR als Text verglichen, ohne Normalisierung (vgl. I-0356) (stat / I-0453: .env.local wird verschoben, bevor Images, Pins und Plattform geprüft sind; ein späterer Ab / I-0456: chown nutzt die SOT-gid als uid und gid, die Meldung nennt uid (statisch). chown-Fehler nu / I-0458: Scheitert der Pull, ist die .env ohne Passwort-Hash geschrieben und das angezeigte generie / I-0459: Ungesunde Installation endet mit Status 0 und gelbem Banner ([AG-INT-002], statisch). Bei

## EG-079 (U-08) Nachweis E-0074
Verhalten: nein
Owner: I-0062 · I-0062 `next_ipv4` 837–843
Zu ändernde Stellen (1):
- S1: I-0066 `free_bind_ip_suggestion` 961
Bleibt (retain): I-0062
Abweichungen: I-0062: Kein Überlauf- oder Gültigkeitscheck: x.y.z.255 → x.y.z.256 (statisch)

## EG-085 (U-08) Nachweis E-0074
Verhalten: nein
Owner: I-0066 · I-0066 `free_bind_ip_suggestion` 936–970
Zu ändernde Stellen (1):
- S1: I-0066 `free_bind_ip_suggestion` 945-952,959-967
Bleibt (retain): –
Abweichungen: –

## EG-096 (U-08) Nachweis E-0076
Verhalten: nein
Owner: I-0045 · I-0045 `ip_value_form` 479–528
Zu ändernde Stellen (2):
- S1: I-0033 `is_valid_ipv4` 365–373
- S2: I-0043 `is_valid_ipv6` 460–467
Bleibt (retain): I-0045
Abweichungen: –

## EG-097 (U-10) Nachweis E-0076
Verhalten: J-51
Owner: RS:ui::env_hash · –
Zu ändernde Stellen (1):
- S1: I-0200 `set_ui_password_hash` 3731-3737
Bleibt (retain): I-0199; I-0378@8260-8263
Abweichungen: I-0199: Fehler von base64 in der Pipeline nur mit pipefail sichtbar (statisch, [AG-VAL-030]) / I-0200: ${#password} zählt Zeichen, die Grenze des Tools gilt in Bytes; Mehrbyte-UTF-8 kann sie üb / I-0378: Jede seit dem letzten Abgleich geänderte UI-Zeile überschreibt den Wert in der .env, auch

## EG-104 (U-08) Nachweis E-0076
Verhalten: nein
Owner: I-0044 · I-0044 `ipv4_cidr_split` 468–478
Zu ändernde Stellen (1):
- S1: I-0068 `is_valid_cidr` 1013–1020
Bleibt (retain): I-0044
Abweichungen: –

## EG-110 (U-10) Nachweis E-0076
Verhalten: J-24
Owner: I-0127 · I-0127 `get_or_generate_secret` 2088–2100
Zu ändernde Stellen (2):
- S1: I-0124 `env_key_has_usable_secret` 2030–2038
- S2: I-0219 `ensure_secret_env_key` 4105–4116
Bleibt (retain): I-0127
Abweichungen: –

## EG-146 (U-10) Nachweis E-0089 (meiste Treffer)
Verhalten: nein
Owner: I-0201 · I-0201 `ensure_ui_password_hash` 3740–3768
Zu ändernde Stellen (4):
- S1: I-0291 `migrate_env_for_update` 5708-5719
- S2: I-0420 `cmd_reset_sign_in` 9362-9363
- S3: I-0452 `(Install: Admin-UI-Zugang)` 10926-10959
- S4: I-0458 `(Install: Pull und Start)` 11331-11333
Bleibt (retain): I-0201
Abweichungen: I-0201: Klartext-Passwort geht auf stdout; in nicht interaktiven Läufen (Timer/auto-update über I- / I-0291: Prüfung nach Mutation außerhalb des Snapshots: migrate_legacy_ca (5549) schreibt ins CA-St / I-0420: '! env_raw_assignments … // die': ein Fehler der Prüfung zählt als 'nicht gesetzt' ([AG-IN / I-0452: Nur die zweite IP wird per ensure_host_ipv4 angeboten, die HTTP-IP nicht; I-0421 bietet be / I-0458: Scheitert der Pull, ist die .env ohne Passwort-Hash geschrieben und das angezeigte generie

## EG-147 (U-08) Nachweis E-0089 (meiste Treffer)
Verhalten: nein
Owner: I-0456 · I-0456 `(Install: .env schreiben, Verzeichnisse, Host-Services)` 11180–11237
Zu ändernde Stellen (1):
- S1: I-0448 `(Install: Daten, Cache, Auto-Update)` 10619-10621
Bleibt (retain): I-0456@11192-11220
Abweichungen: I-0448: Datenordner wird vor den übrigen Fragen angelegt, obwohl spätere Abschnitte Host-Änderunge / I-0456: chown nutzt die SOT-gid als uid und gid, die Meldung nennt uid (statisch). chown-Fehler nu

## EG-151 (U-08) Nachweis E-0094 (meiste Treffer)
Verhalten: nein
Owner: I-0063 · I-0063 `ensure_host_ipv4` 844–885
Zu ändernde Stellen (2):
- S1: K-002 `setup.sh secondary ohne Terminal prüft Bind-Adressen nicht` –
- S2: I-0438 `cmd_secondary` 10152-10153
Bleibt (retain): I-0063@853-854
Abweichungen: I-0063: K-002: fehlende Adresse, 'Nein', fehlender Link und Fehler von ip addr add enden alle mit  / I-0438: Sehr große Funktion mit Argumentprüfung, Assistent, Neustart im Kanal, Registrierung, .env / K-002: Laufzeitfolgen (Registrierung ohne Rollback, Abbruch erst bei Containerstart) nur laut Ber

## EG-152 (U-08) Nachweis E-0091 (meiste Treffer)
Verhalten: J-36
Owner: I-0065 · I-0065 `port_holders` 915–935
Zu ändernde Stellen (1):
- S1: I-0330 `_proxy_container_publishes_port` 6929
Bleibt (retain): I-0065@928-930
Abweichungen: I-0065: IPv6-Wildcard [::] und Adressen mit %iface-Zusatz (z. B. 127.0.0.53%lo) werden nicht als T / I-0330: Eine IPv6-Adresse in $2 wird ohne Klammern verglichen; docker port gibt IPv6-Bindungen in

## EG-153 (U-08) Nachweis E-0091 (meiste Treffer)
Verhalten: J-36
Owner: I-0065 · I-0065 `port_holders` 915–935
Zu ändernde Stellen (1):
- S1: I-0067 `choose_bind_ip` 993-998
Bleibt (retain): I-0065@922-934
Abweichungen: I-0065: IPv6-Wildcard [::] und Adressen mit %iface-Zusatz (z. B. 127.0.0.53%lo) werden nicht als T

## EG-157 (U-08) Nachweis E-0094 (meiste Treffer)
Verhalten: nein
Owner: I-0196 · I-0196 `psl_backup` 3627–3651
Zu ändernde Stellen (2):
- S1: I-0195 `psl_backup_list` 3620-3622
- S2: I-0197 `psl_restore_backup` 3662
Bleibt (retain): I-0196@3638-3640
Abweichungen: I-0195: ls-Ausgabe als Dateiliste (Namen mit Zeilenumbruch; statisch, gering) / I-0196: keep nicht als Zahl geprüft; ein nicht numerischer Wert wird in [[ -le ]] arithmetisch aus

## EG-158 (U-08) Nachweis E-0094 (meiste Treffer)
Verhalten: J-15
Owner: NATIVE:compose-interpolation · –
Zu ändernde Stellen (1):
- S1: I-0438 `cmd_secondary` 9922-9923,10190-10195
Bleibt (retain): –
Abweichungen: I-0438: Sehr große Funktion mit Argumentprüfung, Assistent, Neustart im Kanal, Registrierung, .env

## EG-167 (U-08) Nachweis E-0097 (meiste Treffer)
Verhalten: nein
Owner: I-0424 · I-0424 `cmd_configure_upstream_dns` 9527–9592
Zu ändernde Stellen (2):
- S1: I-0421 `cmd_update_ip` 9409-9410,9443-9444
- S2: I-0457 `(Install: Zusammenfassung, Startfrage)` 11288-11294
Bleibt (retain): I-0424@9559-9562,9576-9579
Abweichungen: I-0421: Ohne HTTPS-Modus wird IP_HTTPS immer auf leer geschrieben, auch wenn ein Wert vorhanden is / I-0424: Zwei Rollback-Ebenen nacheinander: Health-Gate in I-0419 und danach eigene Prüfung mit Rol / I-0457: Übersicht erscheint erst nach dem Schreiben von .env und Host-Services (statisch). Für dns

## EG-193 (U-08) Nachweis E-0111 (meiste Treffer)
Verhalten: J-16
Owner: I-0217 · I-0217 `require_separate_lan_ips` 4082–4091
Zu ändernde Stellen (5):
- S1: I-0218 `secondary_https_bind` 4102
- S2: I-0291 `migrate_env_for_update` 5400
- S3: I-0421 `cmd_update_ip` 9425-9426,9438
- S4: I-0438 `cmd_secondary` 9956,9989-9990,10017-10018,10030
- S5: I-0447 `(Install: Netzwerk)` 10581-10582,10599
Bleibt (retain): I-0217
Abweichungen: I-0291: Prüfung nach Mutation außerhalb des Snapshots: migrate_legacy_ca (5549) schreibt ins CA-St / I-0421: Ohne HTTPS-Modus wird IP_HTTPS immer auf leer geschrieben, auch wenn ein Wert vorhanden is / I-0438: Sehr große Funktion mit Argumentprüfung, Assistent, Neustart im Kanal, Registrierung, .env / I-0447: IP-Abfrage, Portprüfung und require_separate_lan_ips stehen getrennt auch in I-0421 und I-

