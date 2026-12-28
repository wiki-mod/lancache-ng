# E-0175 Überlegung vor der Suche: eine Tabelle im Entwicklungsbericht

**Fähigkeit:** je Funktion zeigen, was sie tut, ob es sie braucht, was wo wie geprüft ist und mit welchem Beleg.
**Andere Namen:** Inventar, Matrix, Lesenachweis, Fähigkeitenliste, Verlustfreiheit, Kanban, Status.
**Mögliche Owner:** inventory.tsv (26 Spalten, alter Stand), nachher/inventory-nachher.tsv, nachher/lesenachweis.tsv, nachher/faehigkeiten.tsv, raw/p12/inventar-neu.tsv, raw/p12/verlustfreiheit.tsv, Entwicklungsbericht.
**Absicht:** keinen neuen Bestand aufbauen. Das vorhandene Inventar aktualisieren und die übrigen Listen darin aufgehen lassen. Danach gilt nur noch die eine Tabelle im Bericht.
**Zu klären durch die Suche:** Welche Spalten gibt es wo, welcher Stand, was widerspricht sich? Welche Beschreibungen gelten noch, weil der Funktionskörper gleich ist? Wie ist der Bericht gebaut, trägt er rund 600 Zeilen mit Sortierung? Größengrenze des Artefakts.
**Regeln für den Status:** Er folgt aus Belegen. Ein früheres „gelesen“ gilt nur, wenn der Körper seither gleich ist. Für neue Funktionen steht die Frage „warum nicht vorhandene erweitert?“ zuerst auf offen, auch wenn Commit-Texte etwas anderes behaupten.
