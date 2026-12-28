# Umbauplan P07 für setup.sh

Stand 28.12.2026, zur Freigabe nach P08. Die einzelnen Änderungen mit allen Feldern aus §13.2 stehen als Zeilen in der einen Tabelle (matrix.tsv, Herkunft „Änderung“). Bis zur Freigabe ändert sich an setup.sh nichts.

**Grundlage.** 196 neue Funktionen und 250 Verdachtsnotizen gelesen, 421 Stellen zu Zusammenlegungen gelesen, weitere 139 nur per Skript zugeordnet. 121 Teile außerhalb von Funktionen sind nicht einzeln beurteilt. Gelesen wurde die Fassung von PR 2044; für die alte Fassung sind die Ergebnisse umgerechnet und werden vor jeder Änderung dort neu belegt.

**Weg, Vorschlag.** Neuer Zweig von current_dev, setup.sh mit 11.438 Zeilen. Je Änderung: überlegen, in setup.sh suchen, entscheiden, ändern, erneut suchen, belegen, jeder Schritt vorher committet. Der Code aus PR 2044 wird nicht pauschal verworfen, sondern je Stelle mit der alten Fassung verglichen: nötig oder nicht, besser oder schlechter. Übernommen wird nur, was diese Prüfung besteht. Das braucht später einen neuen PR mit eigenem ACK.

**K1, ShellCheck.** 5.830 Befunde, davon 4.603 fehlende Klammern (0 Zeilen). Rund 1.200 hängen an set -e: ShellCheck meldet jede Funktion in einer Bedingung, weil set -e dort nicht wirkt. Vorschlag wie bisher: set -e entfällt, jeder Schritt behandelt seinen Fehler selbst. Kosten nicht getrennt gemessen; Zeilen mit „|| exit $?“ stiegen in PR 2044 von 493 auf 973, meist ohne eigene Zeile.

**K2, Zusammenlegen.** 163 Änderungen. 35 Themen sind auch in PR 2044 noch offen. Geschätzt aus den alten Zeilen: rund 265 Zeilen weniger, die offenen Themen allein rund 480 weniger. Die größten: der Installationsablauf steht zweimal (Primary und Secondary), die IP-Abfrage dreimal.

**K3, Fehler.** 28 Fehler der alten Fassung, die Kunden treffen, geschätzt rund 350 Zeilen. Drei davon sind neu gefunden und erprobt.

**K4, globale Variablen.** In der alten Fassung stehen 113 von 144 Namen nicht im Kopf. Vorschlag: Der Installationsablauf wird eine Funktion mit eigenen Variablen, der Rest wandert in den Kopf.

**V1, .env lesen.** Compose liest selbst (erprobt mit 2.17.3, 2.26.1, 5.8.1). Obergrenze 60 Zeilen statt 373.
**V2, Sperre und Rückweg.** Ohne: Zwei Läufe stören sich, ein abgebrochenes Update bleibt halb stehen. Obergrenze 350.
**V3, Ports und IPs vorab prüfen.** Ohne: Ein belegter Port fällt erst beim Start auf, wenn schon geändert ist. Obergrenze 120.
**V4, lokale Quelle und Kanal.** Ohne: Ein eigener Checkout wird aus dem Netz ersetzt, Code und Images können auseinanderlaufen. Folgt aus F-014. Obergrenze 120.
**V5, Werte prüfen wie die Dienste.** Ohne: setup.sh nimmt Werte an, die der Dienst später ablehnt. Obergrenze 80.
V1 bis V5 sind seit 16.12. freigegeben (U-Liste, C-1, A-1, A-3, J-35), damals ohne Angabe der Kosten.

**Erwartete Größe.** Kern K1 bis K4 geschätzt etwa so groß wie heute in current_dev, rund 11.500 Zeilen. V1 bis V5 höchstens 730 dazu, zusammen also rund 12.250 statt 14.111. Das sind Schätzungen und Obergrenzen, keine Messwerte. Deutlich kleiner als vorher wird die Datei damit nicht; der erste große Hebel wäre der doppelte Installationsablauf, seine Ersparnis zeigt sich erst beim Umbau. Kommentare machen in der alten Fassung 2.834 Zeilen aus, AG-CODE-012 verlangt ihre Form.

**Eigene Grenze.** Wird eine Obergrenze überschritten, halte ich an und lege es vor. Eine neue Funktion entsteht nur, wenn belegt ist, dass keine vorhandene erweitert werden kann. 145 Stellen gelten vorläufig als „getrennt mit Grund“; der Beleg folgt in der jeweiligen Änderung.

**Andere Dateien.** Nur eine Änderung ist für Kunden nötig: Auf Debian 13 startete der Stack in einer echten VM nicht, weil der Kernel zwei einzelne Mounts unter /proc/1/net ablehnt (0 von 40 Versuchen, der ganze Ordner 40 von 40). Betroffen sind docker-compose.yml und build-manifest.yml, dazu entfällt in ci.sh die Umgehung, die den Fehler dort verdeckt. Preis: Beide Container sehen auch Sockets, ARP und Routen des Rechners.

**Prüfung.** ShellCheck, Repo-Prüfungen, vorhandene Proben alt gegen neu, Primary und Secondary per curl | bash in Containern, am Ende V001 bis V038 einzeln. Rückweg: ein Commit je Änderung.
