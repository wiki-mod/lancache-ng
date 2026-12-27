# Nachgeholte Überlegung zu den späteren Commits (2026-12-27 21:27 CET, Stand a721dd63)

Weisung: Code bleibt, Überlegung, Suche und Gegensuche werden nachgeholt, nur in setup.sh. Das heilt nicht die Reihenfolge von damals.
Dieser Teil ist vor der Suche geschrieben.

| Nr. | Commit | Owner | Frage und Vertrag | mögliche andere Formen |
| --- | --- | --- | --- | --- |
| N01 | 41bcba8c | hold_operation_lock | auf die Sperre des anderen Laufs warten | flock -w, sleep mit try_operation_lock, while ! |
| N02 | 376c3adf, d7e7c432 | list_has | ist X ein Eintrag der Liste | grep -x, grep -qxF, " $x ", case *..., Schleife mit = und Merker, awk == |
| N03 | b55c1bcb | lines_joined | Zeilen zu einer Zeile verbinden | paste -s, tr \\n, sed :a;N, ${x//$'\\n'/, }, IFS=, und [*] |
| N04 | 83ea4c73 | env_key_is_secret | ist Schlüssel X geheim | managed_secret_env_keys, Muster PASSWORD/SECRET/TOKEN |
| N05 | d191e281 | run_rollback | Rückweg läuft, der Ausgang weiß es | rollback_is_over, keep_convergence_paused, direkter Aufruf rollback_* |
| N06 | b8a2b06b | docker_volume_exists | gibt es das Volume | docker volume inspect, docker volume ls |
| N07 | 5296f5ec | row_value | Rest der Zeile mit Schlüssel X | awk '$1 ==', sed -n s/^X, grep ^X, read-Schleife, ${line#X} |
| N08 | 2db737b6 | psl_repo_path | Pfad der PSL im Checkout | NGINX_PSL_FILE, NGINX_PSL_REPO_DIR, public_suffix_list |
| N09 | 4097c9fc | prod_state_dir_for_key | Datenverzeichnis eines Schlüssels | install_state_root und Anhängen des Unterordners, prod_state_subdir |
| N10 | 4cb7caf3 | is_channel_root_dir | ist dir die Wurzel der Kanäle | Vergleich mit DEFAULT_INSTALL_DIR, -ef |
| N11 | 461a58e7 | require_env_value | Schlüssel braucht einen Wert, sonst Ende | get_env_var und [[ -n ]] die |
| N12 | a89a8925, 3523a887 | move_aside_into | Datei unter neuem Namen beiseite legen | mv nach .pre-, .bak, .old, .rolledback |
| N13 | 0d6a9211 | unit_setup_sh | setup.sh zu einem Stackverzeichnis | %/${PROD_STACK_REL}, deploy_prod_repo_root und /setup.sh |
| N14 | 53a5fd1d | stored_ui_session_ttl | gespeicherte Sitzungsdauer lesen und prüfen | UI_SESSION_TTL |
| N15 | ed561a1c | commit_of_ref | Commit zu einem Git-Namen | rev-parse, rev-list -1, log -1 --format=%H |
| N16 | 62f8e2a8 | kept_copy_name | Name einer aufgehobenen Kopie | utc_stamp, .pre- |
| N17 | 4faa80db | begin_settings_change | Kopie anlegen und Rückweg merken | SETTINGS_FILE=, SETTINGS_COPY= |
| – | b29d4c44 | – | nur ein Kommentar gekürzt | – |
| N18 | eb91584e | writable_env_file | Einstellungsdatei zum Schreiben | in ueberlegung-4.md, Suche vor der Änderung |
| N19 | 2f34eabb | row_value | hält der Host IP X | wie N18 |
| N20 | a721dd63 | ensure_host_ipv4 | IPs, die der Stack bindet | wie N18 |

## Suche (Stand a721dd63) und Urteil, alle Treffer gelesen
Das erste Muster für N02 war zu weit (fast jede Zeile); gelesen wurde die engere zweite Suche in vier Teilen (grep, Muster, Schleifen mit Merker, awk).

- N01: eine Warteschleife (Zeile 738). `flock -w` in with_env_lock ist eine andere Sperre mit fester Wartezeit. Ein Owner.
- N02: übrige `grep -q` suchen Text in Dateien, `=~` prüfen Formen. Kein zweiter Listentest.
- N03: **zwei weitere Funde.** Das erste Urteil („kein eigener Verbinder“) war falsch: require_free_binds verband Zeilen selbst, secret_generator_output entfernte Zeilenumbrüche selbst. Beides ist lines_joined; behoben in dab118ec (probe12.txt, probe13.txt, 13 Fälle gleich). `[*]` verbindet Arrays, keine Zeilen.
- N04: generate_secret_value fragt „ist der Name angemeldet?“; env_key_is_secret schließt auch Namensmuster ein. Getrennt, weil ein nicht angemeldeter Name dort das Ende sein muss.
- N05: jeder Rückweg läuft über run_rollback. Quickstart: rollback_quickstart_migration nur als Argument.
- N06: docker_volume_exists allein; `inspect` in volume_dir liest den Pfad.
- N07: awk 6728 sucht zum Wert den Schlüssel, 10759 und 6249 liefern mehrere Zeilen, 4366 bis 4582 lesen ein Zustandsprotokoll. Kein zweiter Weg zu „Rest der ersten Zeile mit Schlüssel“.
- N08: psl_backup nutzt nur den Dateinamen für die Sicherung, nicht den Pfad im Checkout.
- N09: 7188 und 7489 brauchen den Unterordner selbst. Ein Owner für das Verzeichnis.
- N10: secondary_settings_dir vergleicht auch die Wurzel in einer ausgepackten Sicherung (endet auf den Pfad); assert_secondary_host_free läuft vor den Anforderungen und nutzt -ef, weil BusyBox kein realpath -m hat. Getrennt mit Grund. **Neuer Fund:** Standardverzeichnis doppelt in Auswahl und Befehl, behoben in 97bb2d41.
- N11: übrige „is missing“ meinen Dateien oder Pakete; migrate_quickstart_install prüft zwei Schlüssel auf einmal mit eigenem Weg.
- N12: 4586 (.rolledback) wird aus dem Protokoll wieder gelesen und darf den Rückweg nicht beenden; .bak ist eine Kopie unter festem Namen. Getrennt mit Grund.
- N13: übrige Stellen kennen das Verzeichnis des Checkouts schon.
- N14: ein Leser.
- N15: 5010 FETCH_HEAD kein Ende; rev-list und log beantworten andere Fragen; git_ref_exists liefert ja oder nein.
- N16: ein Name; backup und Logpaket nutzen die Zeit für andere Namen.
- N17: 12866 merkt nur „unfertig“ für den Rückweg nach einem gescheiterten Start, ohne neue Kopie.

Folge: Für jede Fähigkeit dieser Commits stehen Überlegung, Suche und Urteil jetzt da. Die Reihenfolge von damals bleibt falsch und steht so im PR.
