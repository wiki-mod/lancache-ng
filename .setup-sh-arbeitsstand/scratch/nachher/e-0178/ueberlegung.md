# E-0178 Überlegung vor der Prüfung der Zusammenlegungen

**Berichtigung:** „213 von 238 nicht zusammengelegt“ war falsch gezählt. Das Urteil consolidate gilt meist einer Stelle in einer Funktion (EG-…@Zeile), nicht der Funktion.
**Frage je Stelle:** Nutzt der heutige Code an dieser Stelle den Owner der Gruppe oder dessen Nachfolger, oder steht die Logik noch einmal da?
**Vorsortierung per Skript, kein Urteil:** Ruft die Funktion heute den Owner auf (Name oder umbenannter Nachfolger)? Ein Aufruf beweist nicht, dass genau diese Stelle ihn nutzt; ein fehlender Aufruf beweist nicht die Doppelung.
**Danach lesen:** alle Stellen ohne Aufruf des Owners, gruppenweise, gegen den heutigen Code.
**Nachfolger:** umbenannte Owner aus nachher/urteile.tsv und E-0156 §2.
