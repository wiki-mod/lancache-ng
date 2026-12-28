# E-0174 Überlegung vor der Suche: Zuwachs von setup.sh zurücknehmen

Festgehalten vor dem Lesen der neuen Funktionen. Bekannt sind nur die Zahlen aus E-0173.

**Frage je neuer Funktion:** Welche Anforderung trägt sie, und hatte die Basis (65a77979) dafür schon einen Weg?
**Invarianten:** Befehle, Ausgaben, Exitcodes, Dateien, Rückwege, Sperre und curl|bash bleiben. Behobene Fehler kommen nicht zurück.

**Was wegfallen darf, ohne Entscheidung des Maintainers**
1. Funktion mit einer einzigen Aufrufstelle, die keine eigene Frage beantwortet: in den Aufrufer.
2. Funktion, deren Aufgabe ein vorhandener Owner, Bash oder ein ohnehin benötigtes Werkzeug schon erfüllt.
3. Zweig, der nie erreicht wird, und Prüfung, deren Ergebnis der Aufrufer schon hat.
4. Mehrere Zeilen, die eine Schleife oder Tabelle gleich ausdrückt, sofern lesbar (Auftrag §7.4).

**Was nicht zählt:** Zeilen zusammenziehen, Kommentare streichen, die AG-CODE-012 verlangt, Fehlerprüfungen entfernen.
**Was dem Maintainer vorzulegen ist:** Wegfall einer Schutzfunktion oder eines sichtbaren Verhaltens.

**Synonyme und Formen für die Suche:** gleiche Frage unter anderem Namen, Hülle um einen Aufruf, Paar aus Setzen und Lesen einer globalen Variable, *_locked/*_into, Rückgabe über globale Variable, Trap und Aufräumen, Zustand merken und zurückstellen.
**Mögliche Owner:** die vorhandenen Funktionen von setup.sh. Suche und Änderung nur in setup.sh (Weisung 2026-12-27).
**Gegensuche:** nach jeder Änderung dieselben Formen, gelesen vor dem Commit.
