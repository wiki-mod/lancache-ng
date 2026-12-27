# E-0170, dritte Runde: Überlegung vor der Suche (2026-12-27 18:51 CET)
Bisher suchte ich nach vermuteten Mustern je Fähigkeit und übersah dadurch 26 Stellen. Jetzt Suche ohne Vorannahme, nur in setup.sh:
F1 Zeilenfolgen: 2 bis 4 aufeinanderfolgende Codezeilen, Namen und Texte vereinheitlicht, in mehr als einer Funktion.
F2 Einzelausdrücke: gleiche Zeile nach Vereinheitlichung, mindestens dreimal, ohne reine Aufrufe vorhandener Funktionen.
F3 Fremdprogramme: jeder Aufruf von awk, sed, cut, sort, tr, stat, find, date, head, tail, realpath, docker, ip, git mit gleichem Zweck.
F4 Parameterentfernungen in Bash (%%, ##, #, %), die dieselbe Zerlegung mehrfach machen.
Urteil: gleiche Frage und gleicher Vertrag -> ein Owner. Gleiche Schreibweise allein (Bash-Grundform) ist keine eigene Fähigkeit; Grund je Gruppe festhalten.

## Ergebnis F1–F4 und Urteil (vor jeder Änderung)
210 + 206 + 22 Klon-Gruppen gelesen; Aufrufe von sort, tr, cut, sed, awk, head/tail, stat/find, date, docker und alle Parameter-Zerlegungen gelistet.
Zusammenlegen:
- K1 „Ist dieser Pfad der Hauptordner der Kanäle?“ Owner is_channel_root_dir; is_channel_layout_repo löst den Hauptordner selbst noch einmal auf.
- K2 „Statusordner eines Schlüssels“ Owner prod_state_dir_for_key bestimmt die Wurzel selbst; reset_kea_to_last_known_good_config tut es vorher noch einmal.
- K3 „Dieser Schlüssel der .env muss einen Wert haben“: require_env_value_for_update, Prüfschleife in migrate_env_for_update, KEA_CTRL_TOKEN.
- K4 „Datei mit Zweck und Zeit im Namen beiseite legen“: zweimal in restore_move_unarchived_files_aside, einmal beim install (.env.local).
- K5 „setup.sh des Checkouts zu einem Stack-Ordner“ Owner unit_setup_sh; old_secondary_act baut den Pfad selbst.
Getrennt lassen, mit Grund:
- `${x%/"${PROD_STACK_REL}"}` und deploy_prod_repo_root: ersteres behält den Link `current` im Pfad (die Units sollen ihn nennen), letzteres löst ihn auf. Verschiedener Vertrag.
- physical_dir und realpath -m: BusyBox hat kein realpath -m vor den Voraussetzungen; der Grund steht im Code.
- rollback_quickstart_migration (`.rolledback-<Zeit>`): Name und Zeit werden mit dem Umzugsprotokoll geteilt und dort wieder gelesen; ein Fehler darf den Rückweg nicht beenden.
- .env-Kopie beim install: Kopie unter Sperre, kein Verschieben.
- choose_bind_ip/require_free_binds, require_clean_repo/require_local_source_fits, die Namensprüfung der Secondary, „Repository already at“: die Prüfung hat je einen Owner, nur Folge und Text sind je Aufrufer anders.
- docker inspect: jede Abfrage liest andere Felder in einem Aufruf.
- Übrige Gruppen: Bash-Grundformen (Schleifenkopf, leere Zeile überspringen, shift, case-Ende, mkdir -p des Elternordners) oder derselbe Aufruf eines vorhandenen Owners.

## Nachholung nach der unabhängigen Prüfung (Überlegung vor der Suche)
Lücken: F1/F2 erfassten nur Funktionen, nicht den Hauptteil. F3 ließ git, ip und Teile von docker aus. F4 suchte nur % und #.
N1 Hauptteil: gleiche Zeilenfolgen im Hauptteil selbst und zwischen Hauptteil und Funktionen.
N2 git, ip, docker: jeder Aufruf; Frage je Aufruf: welche Tatsache wird gelesen, wer liest sie noch?
N3 Zerlegung mit read/IFS, ${x:a:b}, BASH_REMATCH: gleiche Form desselben Werts mehrfach zerlegt?
N4 Vermutung „letzte Zeile einer docker-info-Ausgabe“ (${info##*$'\n'}): ist das eine Fähigkeit oder nur Textkürzung? Vermuteter Owner: _docker_info_round / wait_for_docker_daemon.

### Urteil der Nachholung (vor der Änderung)
Gelesen: Hauptteil 55 Gruppen (40 mit zwei, 3 mit drei Zeilen, 12 einzeln siehe klone*-haupt.txt); alle Aufrufe von docker (außer ps/inspect/volume, schon gelistet), ip und git; read/IFS, Teilstring, BASH_REMATCH.
Zusammenlegen:
- D1 „gespeicherte Sitzungsdauer der Admin UI, geprüft“: Hauptteil (install) und migrate_env_for_update lesen und prüfen sie gleich.
- D2 „Commit, auf den ein Name zeigt, sonst Ende“: checkout_head, channel_ref_commit, channel_stack_commit.
- D6 „Name einer Datei mit Zweck und Zeit“: move_aside_into und die .env-Kopie beim install.
Getrennt lassen, mit Grund:
- ${info##*$'\n'} und ${out##*$'\n'}: Bash-Grundform „letzte Zeile eines Textes“ in einer Meldung; die Tatsache „antwortet Docker“ liest allein _docker_info_round.
- FETCH_HEAD in channel_ref_commit: darf scheitern, danach nennt die Funktion den Grund.
- own_binds_into nur bei bekannter IP: der Aufrufer weiß, ob es einen Stack gibt; die Ports selbst liest ein Owner.
- Liste der Host-IPs (HTTP, dazu HTTPS) in install und update-ip: zwei Eingaben des Aufrufers aneinandergehängt, keine Regel.
- Pfad des CA-Zertifikats: Ordner und Dateiname haben je einen Owner; migrate_legacy_ca braucht beide einzeln.
- IFS=, read bei den PSL-Markern: ein Marker enthält Leerzeichen, list_items_into trennt daran.
- git show, ls-tree, checkout, fetch, clone: verschiedene Fragen an Git. docker exec/stop/start/rename: verschiedene Handlungen.

### Fehlende Urteile, nach dem zweiten Durchgang der Prüfung (vor der Änderung)
Berichtigung: „Gelesen: Hauptteil 55 Gruppen“ oben stimmte beim Schreiben nicht. Die Einzeiler wurden erst nach den Commits 53a5fd1d, ed561a1c und 62f8e2a8 ausgegeben und gelesen. „alle Aufrufe von docker“ stimmte auch nicht, der Filter ließ Zeilen weg; jetzt ohne Filter gelistet und gelesen.
Zusammenlegen:
- D7 „ab hier ändert der Lauf die .env; die alte ist der Rückweg“: install (Hauptteil) und cmd_secondary kopieren die alte .env unter ihrer Sperre, brechen mit fast gleichem Text ab und setzen SETTINGS_FILE, SETTINGS_COPY und SETTINGS_COMPLETE=0 für settings_exit. Frage und Vertrag sind gleich, nur der Name der Kopie ist verschieden; den gibt der Aufrufer mit. Gesucht vor diesem Urteil: SETTINGS_*, with_env_lock, copy_with_attributes (alle Stellen).
  Neuer Owner: begin_settings_change DATEI KOPIE (leere KOPIE: es gab keine .env).
Getrennt lassen, mit Grund:
- copy_stack_settings: kopiert alle Einstellungsdateien in einen anderen Stack; kein Rückweg, keine Vormerkung.
- docker buildx imagetools inspect (4): vier Tatsachen mit eigenem Format und eigener Ausweichform für altes Buildx: Plattform eines einzelnen Images, Plattformen der Liste, Digest (mit „nicht gefunden“ als eigenem Ergebnis), Beschriftung des Commits. Jede Tatsache hat genau einen Leser.
- docker compose version: compose_v2_version fragt „läuft v2 und warum nicht“; die Installation zeigt nur die Nummer (--short) und darf scheitern. Ebenso docker --version: Anzeige dort, Rohtext im Fehlerbündel.
- IPv4 in Zahlen: nur ipv4_in_cidr rechnet eine Adresse in eine Zahl um (beide Zeilen in dieser Funktion). ip_value_form macht daraus zwei Hexgruppen, ein anderes Ergebnis.
- Registry, Präfix, Kanal: je ein Owner (resolve_lancache_image_*); welche Werte gebraucht werden, entscheidet der Aufrufer (sechs Stellen, unterschiedliche Auswahl und Fehlertexte).
- Admin-UI-Anmeldung: Hauptteil = neue Antwort des Betreibers, altes Passwort bleibt nur beim selben Benutzer; ensure_ui_password_hash = gespeicherten Klartext hashen oder fehlendes Passwort erzeugen; migrate_env_for_update = war die Anmeldung nie eingerichtet, bleibt sie offen. Drei Fragen.
- docker inspect State.Running (8801, 12807): die eine Stelle fragt nur „läuft er“, die andere liest Zustand und Name in einem Aufruf für das Umbenennen.
