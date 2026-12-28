# E-0176 Blöcke 2 bis 9: Überlegung vor dem Lesen der übrigen 187 neuen Funktionen

Bekannt sind bisher nur Name, Größe, Fähigkeit und einführender Commit aus matrix.tsv.

**Frage je Funktion, immer in dieser Reihenfolge**
1. Was tut sie in eigenen Worten, aus dem Code?
2. Wo stand dieses Verhalten in der PR-Basis? Als eigene Funktion, eingebettet, gar nicht?
3. Kann das ein natives Mittel (Bash, coreutils, Docker, Compose, systemd, git, flock, ss, ip)?
4. Hätte eine vorhandene Funktion erweitert werden können? Welche?
5. Wer ruft sie auf, und wie oft?

**Mögliche Urteile**
- N nativ: ein vorhandenes Mittel leistet das.
- E erweitern: gehört in die genannte vorhandene Funktion.
- I einbetten: eine Aufrufstelle, keine eigene Frage.
- O Owner: ersetzt mehrere frühere Kopien; die Kopien sind weg. Zu belegen mit den Stellen der Basis.
- V Verhalten: neu dazugekommenes Verhalten; mit Freigabe (U-/C-Nummer oder Fehlerbeleg) oder ohne.

**Blöcke nach Fähigkeit und Synonymen**
- 2 .env schreiben (C009): set, append, rewrite, remove, fill, adopt, snapshot, undo, locked, copy
- 3 Netzwerk (C017): bind, port, listener, holder, loopback, free, conflict, family, cover
- 4 Quellcode und Kanal (C004, C005, C032): source, checkout, ref, commit, channel, move, digest, pin
- 5 Rückweg, Sperre, Abbruch (C024, C029, C030, C034): trap, exit, signal, lock, pause, resume, rollback, cleanup
- 6 Backup, Restore, Migration (C025, C026, C027): unpack, check, aside, adopt, retire, finish
- 7 Dienste und Container (C003, C012, C013, C014, C033): unit, service, settled, stopped, buildx, package
- 8 Rollen (C001, C015, C016, C036): secondary, primary, kit, host free, path
- 9 Eingabe, Ausgabe, kleine Helfer (C007, C018 bis C023, C031, C035): ask, print, list, lines, trim, word
**Verdacht vorab:** mehrere kleine Ja/Nein-Helfer, Paare aus *_into und Leser, und eigene Funktionen für Meldungen.

**Nachtrag, offen vermerkt:** Der Satz „bekannt sind nur Name, Größe, Fähigkeit und Commit“ stimmt nicht. Mindestens sechs Funktionskörper hatte ich vorher schon ausgegeben (E-0174).
