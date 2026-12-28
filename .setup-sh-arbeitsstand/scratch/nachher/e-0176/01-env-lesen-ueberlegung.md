# E-0176 Block 1: .env lesen (C008), Überlegung vor der Suche

**Fähigkeit:** einen Wert aus einer .env holen, so wie Compose ihn sieht, dazu: gibt es den Schlüssel, ist er leer, welcher Rohtext steht da.
**Verhalten, das bleiben muss:** letzte Zuweisung gewinnt, .env.local vor .env, Prozessumgebung zuerst, Anführungszeichen, `export`, Kommentare, Ersetzung `${X:-y}`, Fehler statt stiller Leere, keine Geheimnisse in Meldungen.
**Andere Namen und Formen:** parse, unquote, unescape, interpolate, raw, assignment, statement, value, exists, has, nonempty, default, or_old, snapshot, only; Rückgabe über globale Arrays (_ENV_P_, _ENV_S_), awk/sed auf .env.
**Native Mittel:** `docker compose config` und `config --environment` lösen .env selbst auf. Zu klären: ab welchem Zeitpunkt ist Compose in setup.sh da, und welche Leser laufen vorher?
**Möglicher Owner:** ein einziger Leser; alle anderen Fragen (vorhanden, leer, roh, Vorgabe) als Argument dieses Lesers statt als eigene Funktion.
**Frage je neuer Funktion:** Was tat dafür die PR-Basis, warum reichte das nicht, und was fiele weg, wenn man die alte erweitert?
**Beurteilungsmaß:** Verhalten, das nur deshalb dazukam, ist mit Beispiel zu nennen: Welcher Kunde merkt den Unterschied?
