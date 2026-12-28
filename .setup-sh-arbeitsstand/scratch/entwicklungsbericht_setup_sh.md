# Entwicklungsbericht setup.sh

**Nicht erfüllt.** setup.sh ist von 11.438 auf 14.111 Zeilen gewachsen statt geschrumpft. PR 2044 bleibt Entwurf, keine Funktion ist „really done“.

**Entscheidung vom 28.12.2026:** Der Maintainer akzeptiert keine Regelverstöße. Mindestens 58 von 107 Commits entstanden ohne den Ablauf nach AG-CODE-011; das lässt sich nicht nachholen. Der Zweig kann so nicht übernommen werden.

**Neue Funktionen:** 196 sind dazugekommen, 42 entfallen. Alle neuen sind einmal gelesen und haben einen Vorschlag, belegt ist erst das Lesen der .env: Das kann Docker Compose selbst.

**Zusammenlegungen:** 602 Stellen. 421 gelesen: 173 gelöst, 82 noch doppelt (35 Themen), 145 vorläufig getrennt, 21 außerhalb. 139 rufen die zuständige Funktion laut Skript auf, 39 sind entfallen, 3 sind selbst zuständig.

**Verdachtsnotizen:** Alle 250 vom 05.12.2026 sind am heutigen Code gelesen und haben ein Ergebnis: 128 bestehen, 73 sind behoben, 8 teils, 35 sind kein Mangel, 6 entfallen. Drei Fehler sind an alter und heutiger Fassung erprobt: echte Passwörter gelten als Platzhalter, die CA-Übernahme mischt Zertifikat und fremden Schlüssel, und ohne Antwort der Gegenseite wartet setup.sh ohne Ende. Dass die Notizen drei Wochen ohne Ergebnis lagen, verstieß gegen AG-WF-027 und, weil Meldungen sie verschwiegen, gegen AG-INT-002.

**Umbauplan:** 217 Änderungen stehen als Zeilen in der Tabelle (Herkunft „Änderung“). Geschätzt rund 12.250 Zeilen statt 14.111, ohne die Zusatzpakete rund 11.500. Deutlich kleiner als die alten 11.438 wird die Datei danach nicht.

**Offen im Auftrag:** globale Variablen im Kopf (in PR 2044 fehlen dort 126 von 201 Namen, in der alten Fassung 113 von 144), Ergebnisse zu V001 bis V038, Regelmatrix, Schlussbilanz.

**Als Nächstes:** Entscheidung des Maintainers zum Umbauplan. Vorher ändert sich an setup.sh nichts.

Die eine Tabelle ist matrix.tsv; die Ansicht mit Sortierung und Kanban ist entwicklungsbericht_setup_sh.html. Bericht vom 05.12.2026: archiv/.
