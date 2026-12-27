# Runde 4, jede Gruppe gelesen (2026-12-27 21:19 CET, Stand b29d4c44)

Überlegung vor der gezielten Suche.

## Fähigkeit 1: Einstellungsdatei eines Stacks zum Schreiben
Frage: Welche Datei schreibt ein Befehl? Vertrag: eine einzelne .env.local wird vorher zu .env, dann kommt der Pfad.
Mögliche Formen: rename_lone_env_local gefolgt von runtime_env_file_for_install_dir; require_stack_env_file mit write; mv von .env.local; .env.local -> .env in restore.

## Fähigkeit 2: Hält dieser Host die IP X?
Frage: Steht X in den Adresszeilen des Hosts? Mögliche Formen: cut/awk auf Zeilen von host_ipv4_addresses mit list_has; row_value; ip addr; hostname -I; require_lan_ip.

## Fähigkeit 3: HTTPS-IP nur, wenn es eine gibt
Frage: Welche IPs bindet diese Installation? Mögliche Formen: Array plus HTTPS-Schalter; ${ip:+"$ip"}.
Überlegung: Frage 'Hat dieser Stack Einstellungen?' Vertrag: .env oder eine alleinstehende .env.local zählt; Owner has_settings_file. Andere Formen: -f auf .env, -f ENV_FILE, -e .env, runtime_env_file + -f.

N03 neu beurteilt: Frage „Text mit mehreren Zeilen als eine Zeile mit Trennzeichen für eine Meldung“. Owner lines_joined. Andere Formen: ${x//$'\n'/…}, tr '\n', paste -s, ORS, eigene Schleife mit +=. Die Stelle in require_free_binds war vorher bekannt.

## a721dd63: HTTPS aus (Stand dab118ec, gelesen)
Installation: Zeile 13166 leert IP_HTTPS, nur der Zweig HTTPS_ENABLED=1 (13180) füllt sie; ein Wert aus der Umgebung ist damit weg. update-ip: new_ip_https="" (11763), gefüllt nur bei https_on=1. choose_lan_binds fasst die zweite IP nur an, wenn sie gesetzt ist (1693). „Gesetzt“ und „HTTPS an“ sind also dasselbe. Ist HTTPS an, erzwingt ask_checked eine gültige IP. Kein eigener Lauf mit HTTPS aus an diesem Stand.

## 2f7bf6b9: jede Dateiprüfung auf .env (breitere Gegensuche an dab118ec: Dateiprüfungen auf Namen mit „env“, 30 Zeilen)
Frage: Was geschieht, wenn nur .env.local da ist? Diese Gegensuche kam nach dem Commit. Beim Commit lief nur die engere nach has_settings_file und ENV_FILE, im selben Befehl wie Commit und Push.
- 3215, 3368, 3756, 3780, 3791, 3862, 11001: arbeiten an einer genannten Datei oder an .env.local selbst.
- 3650: stack_settings_dir zählt mit Absicht nur .env (Kommentar dort).
- 3658: der Owner.
- 3717, 3718: ordnen .env und .env.local einer Sicherung, behandeln beide.
- 4319, 4324: alter Quickstart-Ordner; .env.local wird mit Meldung abgelehnt.
- 4327, 4366: new_env kommt aus writable_env_file.
- 5295 shell_or_env_value: Aufrufer geben den Pfad aus runtime_env_file_for_install_dir oder writable_env_file, der bei alleiniger .env.local diese nennt; bei der Secondary siehe 12697.
- 7603, 8238, 8298, 8303, 10643, 10670: Pfad aus runtime_env_file_for_install_dir, also richtig.
- 8081, 8122: laufen nach writable_env_file in cmd_restore, .env ist dann da.
- 10806: Liste enthält .env und .env.local; fehlende wird übersprungen.
- 12697, 12713: Secondary. Als Secondary gilt nur ein Ordner, dessen .env selbst die Rolle oder LISTEN_IP trägt (install_dir_is, „only“). Mit alleiniger .env.local meldet --rotate „No existing secondary“, vor jeder Änderung. v0.4.0 und der Ausgangsstand schrieben bei der Secondary immer .env.
- 13125: prüft beide Dateien. 13601, 13606: nach writable_env_file.
Nicht im Muster, weil der Name kein „env“ enthält, aber ebenfalls gelesen: is_lone_env_local, require_env_file, env_key_statements, stack_bind_rows. Die übrigen Prüfungen auf $1, $2, f und file sind nur aufgelistet, nicht beurteilt.
Kein weiterer Fehler gefunden. Gelesen, nicht einzeln ausgeführt.

## Gruppen, die ähnlich aussehen und getrennt bleiben
- choose_bind_ip und require_free_binds: die eine fragt nach einer anderen IP, die andere endet; gemeinsame Teile sind foreign_binds_into und port_holders_into.
- env_key_statements und rewrite_env_key_locked: lesen Werte; schreiben Zeilen und brauchen deren Lage in der Datei.
- require_clean_repo und require_local_source_fits: verschiedene Bedingungen, beide über git_tracked_changes.
- Wartezeit eines Dienstes und Summe für alle: verschiedene Größen.
- psl_backup und psl_restore_backup: entgegengesetzte Richtung.
- host_unit_exists und stack_stopped_by_hand: ist die Unit da; hat der Betreiber sie gestoppt.
- Optionslesen von backup und create-logs: verschiedene Optionen.
