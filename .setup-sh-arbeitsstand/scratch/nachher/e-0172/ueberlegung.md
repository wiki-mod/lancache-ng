# E-0172 Überlegung vor der Suche (Stand dab118ec, nur setup.sh)
Bisher gesucht: vermutete Muster, gleiche Zeilen, gleiche Werkzeugaufrufe. Was das nicht findet: dieselbe Abfolge mit anderen Variablennamen und dieselbe Frage mit anderem Code.
Weg A: Zeilen vereinheitlichen (Variablen, Texte, Zahlen ersetzt), Folgen von drei Zeilen in verschiedenen Funktionen vergleichen.
Weg B: jede Funktion mit ihrer What-Zeile, nach Fähigkeit geordnet; Paare suchen, die dieselbe Frage beantworten.
Weg C, sechs letzte Commits: Einstellungsdatei zum Schreiben; hat der Host eine IP; HTTPS-IP als Argument nur, wenn vorhanden; Standardverzeichnis eines Befehls; hat ein Stack Einstellungen; Zeilen zu einer Zeile.
Doppelung heißt: gleiche Frage, gleicher Vertrag. Beweislast liegt beim Getrenntbleiben.

Weg D (nach dem Lesen von A und B; 8294 und 6524 waren da schon gesehen): Für jede kleine Hilfsfunktion die Frage aufschreiben und Stellen suchen, die sie von Hand beantworten.
Zeilenumbruch im Wert (has_line_break); absoluter Pfad (is_absolute_path); Kleinschreibung (lower_case); ganze Zahl im Bereich (uint_in_range), positive Zahl (is_positive_integer); leerer Wert (is_nonempty_value); http-URL (is_http_url); ja/nein (is_yes, bool_word); wirklicher Pfad (physical_dir); Ordner leer (dir_first_entry); Befehl da (command_available); Docker antwortet (_docker_info_round); Zeit (utc_stamp); Blanks (trim_blanks); Datei atomar schreiben (write_file_atomically); Pfad im Pfad (path_is_inside); Host und Port (host_port); Zusatz „(exit N)“ (output_with_exit); Schlüssel der .env (env_file_keys).

D8, gefunden im echten Lauf an 24d19d47 (Stelle vorher bekannt): Frage „Hat der Admin-Benutzer kein Passwort, obwohl er eins braucht?“ Vertrag: ja / nein / nein, weil der Zugang offen sein soll. Zu suchen: jede Prüfung auf UI_AUTH_USER, UI_AUTH_PASSWORD_HASH, UI_AUTH_PASSWORD, ALLOW_INSECURE_UI.
