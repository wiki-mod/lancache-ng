# E-0170, zweite Runde: Überlegung vor der Suche (2026-12-27 17:40 CET)
Suchbereich: nur setup.sh.

Bekannt aus der weiteren Gegensuche, vor dieser Überlegung schon gesehen: 12885 (Hilfe in den Argumenten), awk-Zeilen 1932, 2152, 3061, 6223, 6375, 6415, 6702, 10715.

## R1 "Kommt X in den Argumenten vor?"
Fähigkeit: Wert ist Eintrag einer Liste. Owner: list_has. Mögliche Formen: Schleife mit Vergleich und Merker, "$*" mit Muster.
Achtung: list_has zerlegt ein einzelnes Element in Wörter; bei Argumenten prüfen, ob das etwas ändert.

## R2 "Welcher Wert gehört in Zeilen 'Schlüssel Wert' zu Schlüssel X?"
Fähigkeit: Nachschlagen in Zeilentext. Invariante: erste Zeile, deren Schlüsselspalte genau X ist; Ausgabe des Rests oder einer Spalte; nichts bei keinem Treffer.
Synonyme: lookup, map, resolve, pointer, row, find, select. Native Mittel: awk, read-Schleife mit Vergleich, grep mit Anker und cut, sed -n s/^X //p, join, jq/yq select, assoziatives Array.
Möglicher Owner: eine Funktion rund um die SOT-Zeilen (lancache_sot_list, lancache_release_rows, prod_env_default, sot_*).
Nicht dieselbe Frage: Wert in .env nach Compose-Regeln (env_file_parse), Filter mit vielen Treffern, Umkehrung ohne "erste Zeile".

## Suche und Urteil (nur setup.sh, HEAD 83ea4c73)
R1: 12885 fragt "steht -h oder --help in den Argumenten?" -> list_has. list_has zerlegt nur mehrzeiligen Text, keine Wörter; das Bedenken oben gilt nicht.
R2, dieselbe Frage "Rest der ersten Zeile, die mit Schlüssel und Trenner beginnt", bisher ohne gemeinsamen Owner:
- runtime_default_in (Trenner =), retired_channel_reason, secret_generator_output, prod_state_subdir, lancache_stack_pointer_channel_for, lancache_channel_code_ref, archive_compressor command (Trenner Leerzeichen)
- write_lancache_image_refs (KEY=Wert je Image), os_release_field (danach Anführungszeichen ab), Installationsordner aus README.txt der Sicherung (Trenner ": ")
Neuer Owner: row_value SCHLÜSSEL TRENNER TEXT; rc 1 ohne Treffer.
Getrennt, mit Grund:
- pin_channel_stack 6702: sucht zu einem Wert den Schlüssel, einzige Stelle dieser Art.
- lancache_release_rows, managed_secret_rows: Filter mit vielen Zeilen bzw. nach zwei Spalten.
- apt_candidate 2081: eingerückte Ausgabe eines fremden Programms.
- 4355, 4514, 4532, 4571: Zustandsprotokoll, spätere Zeilen heben frühere auf.
- .env: Compose-Grammatik (env_file_parse).
- dns_names_joined 1091 und 932, 6028, 6274: Bash hängt an ein Ergebnis an, das ohnehin je Eintrag gebildet wird; lines_joined verbindet fertigen Zeilentext.
- 977, 1025: Vergleich nach Adresswert (ip_value_form ist der Owner), je Eintrag umzurechnen; list_has vergleicht Text.
- env_key_or_old_name 3413: vier Betriebsarten teilen sich eine Paarliste und eine Schleife; ein eigener Aufruf bräuchte die Liste doppelt.

## Nachweis
probe4.sh, alt4.txt/neu4.txt: gleich. Erster Versuch wich bei "edge renamed" ab (Schlüssel mit Trennzeichen); row_value vergleicht seitdem den ganzen Schlüsselteil. ShellCheck 0. Gegensuche: nur die oben genannten getrennten Stellen.

## R3 "Wo liegt die Public Suffix List in einem Checkout?" (Überlegung vor der Suche)
Anlass: Nach dem 0.3-Umzug bleibt sie im alten Checkout liegen, weil remove_root_checkout nur versionierte Dateien entfernt.
Synonyme: PSL, public_suffix_list.dat, NGINX_PSL_*, services/ui/nginx. Vermuteter Owner: ensure_public_suffix_list baut den Pfad selbst.
