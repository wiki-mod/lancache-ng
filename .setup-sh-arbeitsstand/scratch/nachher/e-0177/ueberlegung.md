# E-0177 Überlegung vor der Prüfung der 250 Verdachtsnotizen

**Frage je Notiz:** Besteht der beschriebene Zustand im heutigen Code (ced8291b) noch? Eine Notiz kann mehrere Punkte haben; jeder bekommt ein eigenes Urteil.
**Ergebnisse, nur diese**
- `entfallen`: Code gibt es nicht mehr, und die Stelle, die ihn ersetzt, hat den Punkt nicht.
- `behoben <Commit>`: heutige Stelle gelesen, Punkt nicht mehr da.
- `besteht: Doppelung mit <Funktion>`: geht in den Umbauplan.
- `besteht: Fehler`: nur mit Erreichbarkeit und Wirkung; sonst
- `besteht: Verdacht`: Auslöser im Container noch zu erproben.
- `kein Mangel, weil …`: mit Codestelle.
**Nicht zulässig:** Schluss aus dem Kommentar, aus dem Commit-Text oder daraus, dass der Körper sich geändert hat.
**Synonyme für die Suche je Punkt:** die in der Notiz genannten Funktionen, ihre heutigen Namen (Spalte Herkunft/Eingeführt mit), gleiche Literale, gleiche Befehle.
**Reihenfolge:** Fehlerverdacht vor Doppelung, weil ein Fehler Kunden trifft.
