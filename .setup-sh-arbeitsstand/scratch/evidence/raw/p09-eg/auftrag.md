## Warum
Am Ende muss jede Fähigkeit in setup.sh genau einen zuständigen Code haben (Regel [AG-CODE-011]). Der Umbau wurde nach anderen Nummern verfolgt, deshalb weiß niemand je Gruppe, ob sie erledigt ist. Übersehene Doppelungen sind der teuerste Fehler, eine fälschlich als offen gemeldete Stelle der zweitteuerste.

## Eingabe
/opt/lancache_ng/tmp/sc/eg/gruppen-<N>.md (N steht in deinem Auftrag): deine Gruppen (EG-Nummern). Je Gruppe der vorgesehene Owner und die zu ändernden Stellen S1, S2 … Die Zeilennummern und I-Nummern beziehen sich auf baseline.sh.

Weitere Dateien, nur lesen:
- /opt/lancache_ng/tmp/sc/eg/baseline.sh: setup.sh vor dem Umbau
- /opt/lancache_ng/tmp/sc/eg/neu.sh: setup.sh heute. Alle deine Zeilenangaben beziehen sich darauf.
- /opt/lancache_ng/tmp/sc/eg/elemente.tsv: I-Nummer, Art, Zeile von, Zeile bis, Name
- /opt/lancache_ng/scratch/setup.sh/evidence/<Nachweis>.md: die Untersuchung der Gruppe, dort nach der EG-Nummer suchen. E-0114.md §3a und §8 enthalten den Plan, E-0136 bis E-0154 die Umsetzung.
- /opt/lancache_ng/tmp/sc/eg/AGENTS.md: Regelwerk. Zuerst vollständig lesen, einmal, vor allem [AG-CODE-011].

## Aufgabe je Gruppe
1. Den Abschnitt zur Gruppe im Nachweis lesen: Was ist gleichwertig, was soll zusammengelegt werden?
2. Jede Stelle in baseline.sh lesen und ihren heutigen Ort in neu.sh über Funktionsnamen und Verhalten finden. Funktionen können umbenannt, zerlegt oder verschoben sein.
3. Je Stelle ein Urteil:
   - umgesetzt: Die Stelle ruft heute den gemeinsamen Code auf oder enthält die Regel nicht mehr selbst.
   - offen: Die gleiche Regel steht dort noch ein zweites Mal, auch in anderer Form.
   - entfallen: Die Stelle gibt es nicht mehr.
   - getrennt_belegt: Sie bleibt mit Absicht getrennt, und eine E-Datei nennt den Grund. Ohne Fundstelle ist es offen.
   Urteile nach dem Verhalten, nicht nach Namen. Ein bloß gemeinsamer nativer Befehl ist noch keine Doppelung, eine gemeinsame Regel, Liste, Reihenfolge oder ein gemeinsames Format schon.
4. Als neue_doppelungen nennen, was der Umbau selbst an zweiter Umsetzung derselben Fähigkeit eingeführt hat.

## Ergebnis
Je Eingabedatei eine Datei /opt/lancache_ng/tmp/sc/eg/erg-<N>.jsonl. Nach JEDER Gruppe sofort genau eine Zeile gültiges JSON anhängen (nicht sammeln, ein Abbruch darf nichts kosten), am einfachsten mit python3 -I und json.dumps:
{"eg":"EG-019","faehigkeit":"ein Satz","owner_heute":"Funktion in neu.sh","stellen":[{"s":"S1","status":"umgesetzt|offen|entfallen|getrennt_belegt","funktion":"heutige Funktion, bei entfallen leer","zeile":123,"zitat":"genau eine vollständige Zeile aus neu.sh, wörtlich, ohne Einrückung, bei entfallen leer","grund":"bei offen: welcher Code gleichwertig ist, mit Funktion und Zeile beider Stellen; bei getrennt_belegt: E-Datei:Zeile mit Kurzzitat; sonst ein Halbsatz"}],"neue_doppelungen":["…"]}
Gibt es die Datei schon, stehen dort fertige Gruppen eines früheren Laufs: diese überspringen.
Jede Gruppe und jede Stelle deiner Datei muss genau einmal im Ergebnis stehen, mit derselben S-Nummer. Zitate müssen zeichengenau in neu.sh vorkommen, sie werden maschinell geprüft. Kannst du etwas nicht klären, ist es offen, mit „ungeklärt“ im Grund.

## Grenzen
Die Skripte nie ausführen, auch nicht mit bash -n. Kein docker, kein Schreiben außer in deine Ergebnisdateien, kein ändernder git-Befehl, kein Netzwerk, keine eigenen Agents, kein Commit, Push oder PR. /opt/lancache_ng/maincheckout_current_dev_do_NOT_work_here nicht anfassen. Kein rekursives grep über ganz /opt/lancache_ng/scratch, nur die genannten Dateien.

## Sparsam lesen
baseline.sh und neu.sh nie ganz lesen, nur die genannten Bereiche und Treffer von grep -n. Aus den Nachweisen nur die Abschnitte zur Gruppe.
