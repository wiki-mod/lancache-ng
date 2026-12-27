# E-0170 Überlegung vor der vollständigen Suche (2026-12-27 17:05 CET)

Fähigkeit: "Ist X ein Eintrag der Liste L?" Owner: list_has (Array, Wörter, ein mehrzeiliger Text).
Kommalisten macht list_items_into zum Array, danach gilt derselbe Owner.
Invariante: ganzer Eintrag gleich X; leere Einträge zählen nicht; keine Teilübereinstimmung.
Mögliche Formen eines Nachbaus: Text mit Trennzeichen umrahmt und *trenner X trenner* (==, =, !=, case),
grep -x/-w, awk '$0 == x', Schleife mit Vergleich und Merker, assoziatives Array als Menge, =~ mit (^|,)X(,|$).
Andere Fragen: Eintrag beginnt/endet mit X (Schlüssel oder Spalte einer Zeile), Teiltext in einer Fehlermeldung.
Gefunden beim Lesen (A02), noch nicht bewertet: 1565, 1596, 1790, 5645, 6636, 7236, 7238.
Suche nur in setup.sh (Vorgabe des Maintainers).

## Suche (nur setup.sh, HEAD e9e49325) und Bewertung

Auf list_has zusammenlegen (gleiche Frage, gleicher Vertrag):
- foreign_binds_into 1565, free_bind_ip_into 1596, compose_profiles_for 1790
- assert_prebuilt_image_platform_supported 5645, lancache_channel_image_refs 6636
- migrate_env_for_update 7236 und 7238 (COMPOSE_PROFILES)
- restore_move_unarchived_files_aside 8052 (grep -qxF auf das Manifest)
Bewusste Änderung: "a, dhcp-kea" mit Leerzeichen zählt in 7236/7238 jetzt als Eintrag. compose_profiles_for liest dieselbe Liste schon so.

Getrennt, mit Grund:
- 6394, 6869, 12661, 10719, 1934, 2154, 6374, 6413, 6700, 10710, 5834, 11335: Suche nach einer Spalte oder einem Schlüssel einer Zeile, nicht nach dem ganzen Eintrag; Ergebnis ist teils der Rest der Zeile.
- 5730: Plattform oder etwas darunter (linux/arm64/v8), also ein Pfadvergleich.
- 1291: Anfang eines Gerätenamens.
- runs 1474, listed 2993, drop 3214/10847: Indexmengen in Bash (assoziatives Array), keine eigene Suchschleife.

Weitere Fähigkeiten aus demselben Lesen:
- Zeilen zu einer Zeile verbinden: Owner lines_joined; Nachbau in 5734 (tr und sed).
- Ist ein Schlüssel geheim: Owner env_key_is_secret; logbundle_collect_secret_values 10774 fragt vorher key_set, das dieselben verwalteten Schlüssel enthält.
- 5074 (IFS=,): Marker dürfen Leerzeichen enthalten, list_items_into würde sie zerlegen; bleibt getrennt.

## Berichtigung nach der Gegensuche
Die erste Bewertung war zu eng: 6394, 6869, 5834, 11335 und 12661 fragen "steht X in einer Spalte?". Andere Stellen schneiden dafür die Spalte aus und rufen list_has. Diese fünf sind deshalb mit umgestellt (376c3adf).
Getrennt bleiben nur Nachschlagen eines Werts (1934, 2154, 5332, 6374, 6413, 6700, 10710), Pfadvergleich (5730), Namensanfang (1291), Prüfung der Zeilenform (10719) und Indexmengen.

## Nachweis
probe.sh, probe2.sh, probe3.sh mit alt*.txt/neu*.txt: gleich bis auf Listen mit anderem Abstand um die Kommas (gewollt).
ShellCheck 0, ci_vor_push ohne Befund (action-node-versions gestoppt wie immer).
