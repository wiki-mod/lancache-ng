# Entwicklungsbericht setup.sh

**Nicht erfüllt.** setup.sh ist von 11.438 auf 14.111 Zeilen gewachsen statt geschrumpft. PR 2044 bleibt Entwurf, keine Funktion ist „really done“.

**Entscheidung vom 28.12.2026:** Der Maintainer akzeptiert keine Regelverstöße. Mindestens 58 von 107 Commits entstanden ohne den Ablauf nach AG-CODE-011; das lässt sich nicht nachholen. Der Zweig kann so nicht übernommen werden.

**Neue Funktionen:** 196 sind dazugekommen, 42 entfallen. Alle neuen sind einmal gelesen und haben einen Vorschlag, belegt ist erst das Lesen der .env: Das kann Docker Compose selbst.

**Zusammenlegungen, berichtigt:** „213 von 238 nicht gemacht“ war falsch gezählt. Das Urteil der Matrix gilt meist einer Stelle in einer Funktion, nicht der Funktion selbst. Es sind 602 Stellen: 139 rufen den Owner heute auf, 39 sind mit ihrer Funktion entfallen, 3 sind der Owner selbst. 99 haben einen Owner, der entfallen ist oder außerhalb liegt, und 322 rufen ihn nicht unter diesem Namen auf. Diese 421 sind noch zu lesen.

**Verdachtsnotizen:** Alle 250 vom 05.12.2026 sind am heutigen Code gelesen und haben ein Ergebnis. 141 bestehen, 71 sind behoben, 6 teils, 24 sind kein Mangel, 6 entfallen, 2 sind offen. Zwei Fehler sind an der Funktion erprobt: CA-Übernahme und echte Passwörter, die als Platzhalter gelten. Dass die Notizen drei Wochen ohne Ergebnis lagen, verstieß gegen AG-WF-027 und, weil Meldungen sie verschwiegen, gegen AG-INT-002.

**Ersparnis, geschätzt:** rund 490 Zeilen aus den Vorschlägen. Das reicht nicht bis zur alten Größe. Mehr bringen nur weitere Zusammenlegungen oder der Verzicht auf neues Verhalten.

**Offen im Auftrag:** globale Variablen im Kopf (126 von 201 fehlen dort), Ergebnisse zu V001 bis V038, Regelmatrix, Schlussbilanz, Freigaben für elf weitere Dateien.

**Als Nächstes:** die 421 offenen Stellen und die 19 noch zu erprobenden Verdachtspunkte prüfen, dann der Umbauplan zur Freigabe. Vorher ändert sich an setup.sh nichts.

Die eine Tabelle ist matrix.tsv; die Ansicht mit Sortierung und Kanban ist entwicklungsbericht_setup_sh.html. Bericht vom 05.12.2026: archiv/.
