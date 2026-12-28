# E-0176 Block 1: .env lesen, Suche und Befund (an ced8291b, nur setup.sh gelesen)

**Basis:** ein Leser aus `env_raw_assignments` (33 Zeilen, awk), `_compose_parse_env_value` (24), `env_file_keys` (4), `get_env_var` (6).
**Heute:** `env_file_parse` (106), `_env_interpolate` (71), `_env_unescape` (26), `env_key_statements` (20), `stack_compose_owns_name` (10), `_env_lookup`, `_env_process_value`, `_env_statement_pick` (je 9), `_env_note_statement` (4), `is_env_name` (3). Zusammen 267 Zeilen in zehn neuen Funktionen. Das bildet die dotenv-Grammatik von Docker Compose in Bash nach.
**Freigabe:** U-02/J-01 vom 2026-12-16 („Ein Leser folgt der Compose-Grammatik“). Die Vorlage nannte weder den Umfang noch das native Mittel.
**Native Fähigkeit:** Der Commit d6691edd verwarf `docker compose config --environment` mit „needs Docker and a project“. Probe (`probe1.sh`, `probe1.txt`, Compose 5.8.1): Mit leerem Projekt über stdin läuft es ohne Docker-Dienst, rund 0,07 s je Aufruf. `export`, Leerzeichen, Kommentar, Anführungszeichen, `${A}`, `${X:-y}`, mehrzeilig, .env.local und Vorrang der Umgebung kommen richtig, eine defekte Datei gibt einen Fehler.
**Urteil:** Eine vorhandene native Fähigkeit wurde nachgebaut. Das verstößt gegen AG-CODE-011.

**Berichtigung (probe2.sh, probe2.txt):** `--environment` fehlt in 2.17.3 und 2.26.1 (Debian 13), ist also kein Weg für alle Systeme. Tragfähig ist `env_file` in einem Dienst eines Projekts über stdin mit `config --format json`: gleiche richtige Werte in 2.17.3, 2.26.1 und 5.8.1, Fehler bei defekter Datei, rund 0,02 s je Aufruf. `$` kommt dort als `$$` zurück.
**Geklärt:** Vor der Docker-Installation wird aus einer .env nur `DNS_REPLICATION_ROLE` gelesen und ob `LISTEN_IP` da ist (`install_dir_is`); beides schreibt setup.sh selbst als KEY=value.

**Noch offen, vor einer Entscheidung zu klären**
3. Rohtext und Zeilenbereich zum Umschreiben (C009) und Schwärzen im Issue-Bundle: Was davon braucht einen eigenen Leser?
4. Lesen „nur Datei“ ohne Umgebung (`env -i`), Zahl der Aufrufe je Befehl.
**Ersparnis, geschätzt:** rund 200 Zeilen.
