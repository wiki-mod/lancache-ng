# E-0172 Urteile (Stand dab118ec, Suche nur in setup.sh, Zeilennummern dab118ec)
Die Fundstellen waren nach dem Lesen von Weg A bis D bekannt. Für die Änderungen gilt: erst Suche, dann Urteil, dann Überlegung zum Owner.

## Funde
| Nr. | Frage | Stellen | Owner |
|---|---|---|---|
| D1 | Ist der Pfad absolut; sonst: welcher Pfad unter dem alten Ordner? | 3916, 4391, 4404, 6524 | is_absolute_path, neu path_from_dir |
| D2 | Ist es eine ganze Zahl (über null)? | 695, 5649 | uint_in_range, is_positive_integer |
| D3 | Enthält der Text einen Zeilenumbruch? | 8294 (nur LF) | has_line_break (LF und CR) |
| D4 | Wirklicher Pfad eines Ordners | 12345 | physical_dir |
| D5 | Neues Admin-Passwort einmal zeigen | 5267, 13554 | neu print_new_ui_password |
| D6 | Fehler melden, während Convergence angehalten bleibt | 6003, 6045, 6072, 6097, 6143, 7954 | keep_convergence_paused |
| D7 | Gibt es eine HTTPS-IP, die der Host braucht? | 11814, 12577, 13577 | ensure_host_ipv4 |
| D8 | Fehlt dem Admin-Benutzer ein Passwort-Hash? (echter Lauf) | 5261, 10036 | neu ui_password_missing |
| D9 | Rolle und Name des Stacks im aktuellen Ordner (echter Lauf) | 12344 | voller Pfad an install_dir_is |
| D10 | Ausgabe eines Befehls samt Exitcode | 11377 | output_with_exit |
| D11 | Adresse und Port als Text | 8834, 8869 | host_port |

## Getrennt, mit Grund
- 3588: verlangt zusätzlich „ohne Leerzeichen“, anderer Vertrag als is_absolute_path.
- 11228: Snapshot-Nummern haben 19 Ziffern; uint_in_range nimmt höchstens 18.
- 335, 6310, 10771, 10952: „mehr als eine Zeile?“, nicht „Umbruch im Wert“.
- 8311: vergleicht aufgezeichnete Pfade als Text; path_is_inside löst Links auf, die auf dem neuen Host anders liegen.
- 4210, 8316, 10745: „echt darunter“, der Ordner selbst zählt nicht. 5750: Plattformnamen, keine Pfade.
- 12127: Ordner gibt es noch nicht; physical_dir braucht einen vorhandenen, realpath fehlt BusyBox dort.
- 9854 / 9912: vor dem Plan / nach dem Umzug; prepare_code_move liest den Zweig neu, er kann dazwischen gewandert sein.
- 4121 / 12352: gespeicherter Name / Argument --name, anderer Fehlertext; der Regeltext hat einen Owner.
- 4398, 5506, 12702: gleiche Schleife, andere Frage (nachprüfen / Vorlage abziehen / fehlende Zeilen übernehmen).
- 4684 / 10599: Ordner der Unit / von Hand gestoppt. host_unit_active trennt „inactive“ nicht von „failed“ und „activating“.
- 5116 / 5141: gleiche Liste (psl_backup_list), aufräumen / wiederherstellen.
- 7565 / 10221: warnt und nennt den Startbefehl / meldet dem Rückweg einen Fehler.
- 8863, 9166, 11838: gleiche Zeilenform, andere Frage. 11711 / 11874, 12684 / 13689: Ausgabeform, Werte haben je einen Owner.
- 9523 / 9573: Wahl durch Variable / Code im lokalen Ordner; gemeinsamer Teil ist is_channel_branch.
- 632 / 657, 1132, 1211ff, 2721, 2812, 4612, 5317, 6315, 7820, 8047, 8833, 10665, 11436: Sprachform oder Aufruf desselben Owners.
- is_yes, is_yes_no, yn_default, flag_yn, yn_word, bool_word, sot_flag, env_flag: bauen aufeinander auf, je eine Frage.
- is_experimental_channel (install_channel der SOT) / lancache_other_channels (release der SOT): zwei SOT-Schlüssel.
- die_if_any_empty, require_value, require_env_value: Namensliste / Option / Schlüssel einer .env.
- Weg C: Schreibpfad, Host-IP, Standardordner, Einstellungen, Zeilen verbinden: je ein Owner, keine weitere Handfassung. HTTPS-IP: siehe D7.
- 2860: kürzt nur links, trim_blanks beide Seiten. 11350: erlaubt negative Zahlen, uint_in_range nicht.
- `${x,,}` neben lower_case: Sprachform; lower_case gibt es nur als Funktionsname für ask_checked.
- die_convergence_kept_paused / die_with_recovery_help: Die Fehlerzeile trägt den Hinweis zur Pause, den nur keep_convergence_paused kennt; die Hilfe danach hat einen Owner (print_recovery_help).
- 5250 (alten Klartext hashen), 7398 (gab es je eine Anmeldung), 13559 (altes Passwort behalten): andere Fragen als ui_password_missing.
- 12250: sucht mit „.“ einen alten Ordner mit eigener Compose-Datei und eigenen Einstellungen.

## Gegensuche zu a5691b3a, 601faa12, ced8291b, nachgeholt an ced8291b
Die drei Nachrichten beschreiben die Suche nach der Änderung breiter, als sie war. In voller Breite nachgeholt und gelesen:
- Benutzer, Hash, Klartext, beide Texte: keine weitere Stelle fragt, ob der Hash fehlt. 13573 bis 13583 übernimmt alte Werte, 11724 bis 11737 schaltet die Anmeldung ab.
- Exitcode im Text: außer output_with_exit nur eigene Fehlermeldungen. 1142 nennt ihn nur bei leerer Antwort.
- Adresse, Doppelpunkt, Wert: außer host_port nur Meldungstexte (1575, 8987; in der Nachricht vergessen), Eigentümer, case-Schlüssel, Bild- und Anmeldename.
