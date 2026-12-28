# E-0176 Block 1: .env lesen, Suche und Befund (an ced8291b, nur setup.sh gelesen)

**Basis:** ein Leser aus `env_raw_assignments` (33 Zeilen, awk), `_compose_parse_env_value` (24), `env_file_keys` (4), `get_env_var` (6).
**Heute:** `env_file_parse` (106), `_env_interpolate` (71), `_env_unescape` (26), `env_key_statements` (20), `stack_compose_owns_name` (10), `_env_lookup`, `_env_process_value`, `_env_statement_pick` (je 9), `_env_note_statement` (4), `is_env_name` (3). Zusammen 267 Zeilen in zehn neuen Funktionen. Das bildet die dotenv-Grammatik von Docker Compose in Bash nach.
**Freigabe:** U-02/J-01 vom 2026-12-16 („Ein Leser folgt der Compose-Grammatik“). Die Vorlage nannte weder den Umfang noch das native Mittel.
**Native Fähigkeit:** Der Commit d6691edd verwarf `docker compose config --environment` mit „needs Docker and a project“. Probe (`probe1.sh`, `probe1.txt`, Compose 5.8.1): Mit leerem Projekt über stdin läuft es ohne Docker-Dienst, rund 0,07 s je Aufruf. `export`, Leerzeichen, Kommentar, Anführungszeichen, `${A}`, `${X:-y}`, mehrzeilig, .env.local und Vorrang der Umgebung kommen richtig, eine defekte Datei gibt einen Fehler.
**Urteil:** Eine vorhandene native Fähigkeit wurde nachgebaut. Das verstößt gegen AG-CODE-011.

**Noch offen, vor einer Entscheidung zu klären**
1. Älteste Compose-Version, die setup.sh auf Debian 12, Fedora und Alpine antrifft: Kennt sie `--environment`?
2. Welche Leser laufen, bevor Compose installiert ist (z. B. `assert_primary_host_free`)?
3. Rohtext und Zeilenbereich zum Umschreiben (C009) und Schwärzen im Issue-Bundle: Was davon braucht einen eigenen Leser?
4. Lesen „nur Datei“ ohne Umgebung (`env -i`), Zahl der Aufrufe je Befehl.
**Ersparnis, geschätzt:** rund 200 Zeilen.
