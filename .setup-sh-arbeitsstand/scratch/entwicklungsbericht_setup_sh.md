# Entwicklungsbericht setup.sh

**Nicht erfüllt.** setup.sh ist von 11.438 auf 14.111 Zeilen gewachsen statt geschrumpft. PR 2044 bleibt Entwurf, keine Funktion ist „really done“.

**Entscheidung vom 28.12.2026:** Der Maintainer akzeptiert keine Regelverstöße. Mindestens 58 von 107 Commits entstanden ohne den Ablauf nach AG-CODE-011; das lässt sich nicht nachholen. Der Zweig kann so nicht übernommen werden.

**Neue Funktionen:** 196 sind dazugekommen, 42 entfallen. Alle neuen sind einmal gelesen und haben einen Vorschlag, belegt ist erst das Lesen der .env: Das kann Docker Compose selbst.

**Alte Matrix:** 238 Funktionen trugen „zusammenlegen“. 213 davon gibt es noch.

**Verdachtsnotizen:** 250 stehen seit dem 05.12.2026 in der alten Matrix, bei 249 ist kein Ergebnis eingetragen. Sie nur aufzuschreiben verstößt gegen AG-WF-027. Dass Meldungen wie „keine Dublette bekannt“ sie verschwiegen, verstößt gegen AG-INT-002.

**Ersparnis, geschätzt:** rund 490 Zeilen aus den Vorschlägen. Das reicht nicht bis zur alten Größe. Mehr bringen nur die 213 offenen Zusammenlegungen oder der Verzicht auf neues Verhalten.

**Offen im Auftrag:** globale Variablen im Kopf (126 von 201 fehlen dort), Ergebnisse zu V001 bis V038, Regelmatrix, Schlussbilanz, Freigaben für elf weitere Dateien.

**Als Nächstes:** die 250 Verdachtsnotizen und die 213 Zusammenlegungen am heutigen Code prüfen, dann der Umbauplan zur Freigabe. Vorher ändert sich an setup.sh nichts.

Die eine Tabelle ist matrix.tsv; die Ansicht mit Sortierung und Kanban ist entwicklungsbericht_setup_sh.html. Bericht vom 05.12.2026: archiv/.
