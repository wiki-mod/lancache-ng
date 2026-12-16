# Maintainer-Bericht 2026-12-04 (im Chat übergeben, wörtlich)

Begleittext des Maintainers: "es gibt hier noch 2 probleme die ggf auf seiten der setup.sh geändert werden muss"

---

1 · Secondary antwortet kurz mit Fehler, wenn eine Domain entfernt wird
Schwere: niedrig
Bereich: Secondary-DNS
Folgeauftrag: Monolith-Management (Secondary DNS, Router, interne Kommunikation)
Was passiert
Entfernt man auf dem Primary eine LAN-Domain, sollen die Clients für deren Namen sofort „gibt es nicht“ (NXDOMAIN) bekommen. Der Primary selbst macht das richtig. Der Secondary antwortet aber für eine kurze Zeit mit „Serverfehler“ (SERVFAIL), erst danach mit NXDOMAIN. Beide DNS-Adressen des Secondary sind betroffen, mit und ohne DNSSEC-Prüfung gleich.

So tritt es auf
Primary und Secondary laufen, der Secondary hält alle Zonen des Primary.
Auf der DNS-Seite des Primary eine LAN-Domain entfernen, zum Beispiel sek7.lan mit dem Eintrag host7.
Am Secondary laufend host7.sek7.lan abfragen.
Gemessener Ablauf
Messung im Secondary, Abfrage etwa alle 0,4 Sekunden, Zeiten in Berliner Zeit:

Cache
SERVFAIL
NXDOMAIN
12:12:11,9
Zone gelöscht14,9
erster Fehler17,5
Weiterleitung weg19,6
richtig
Diesmal etwa 4,7 Sekunden Fehler. Davor beantwortet der Cache die Frage noch knapp 3 Sekunden mit der alten Antwort.
Ein zweiter Lauf ergab etwa 3 Sekunden Fehler auf beiden Adressen.
Je nachdem, wo im 10-Sekunden-Takt des Secondary das Löschen fällt, sind bis etwa 12 Sekunden möglich.
Ursache
Zwei Programme teilen sich die Arbeit und sprechen sich nicht ab:

Der Primary löscht die Zone sofort im PowerDNS des Secondary. Das macht peer::match_zones (lancache-ng.rs:10627, Löschen in Zeile 10662) über peer_follows (8235).
Die Weiterleitung im Recursor des Secondary schreibt nur der dns-Dienst des Secondary selbst, in seiner Runde: follow (7091) wartet DNS_FOLLOW_SECONDS (10 Sekunden, build-manifest.yml:1381), dann round (6596) mit write_for (6513) und reload (6535).
Dazwischen leitet der Recursor die Frage noch an das eigene PowerDNS weiter, das die Zone nicht mehr hat. PowerDNS antwortet mit dem Zonenkopf der Oberzone lan, die außerhalb der Weiterleitung liegt. Der Recursor macht daraus SERVFAIL.
Beim Primary stimmt die Reihenfolge, weil dort ein Programm beides tut: erst Weiterleitung neu schreiben und Recursor neu laden (apply_all), dann erst alte Zonen löschen (delete_old_zones, 7266). Andere Stellen, die Zonen beim Secondary löschen oder seine Weiterleitungen schreiben, gibt es nicht.

Folgen
Clients, die den Secondary fragen, sehen für einige Sekunden einen Serverfehler statt „gibt es nicht“. Manche Clients probieren dann den nächsten DNS-Server, manche zeigen einen Fehler.
Kein Datenverlust, keine falsche Antwort, nichts bleibt hängen: nach der nächsten Runde ist alles richtig.
Lösungsrichtung
Die Reihenfolge des Primary muss auch beim Secondary gelten: erst Weiterleitung weg, dann Zone löschen. Dafür braucht der Primary einen Weg, den Secondary vor dem Löschen zu benachrichtigen: eine Route am Secondary, die die Zone aus seiner Weiterleitung nimmt, den Recursor neu lädt und erst dann antwortet. Danach löscht der Primary die Zone.

Diese Route gehört in den neuen Management-Kanal des Monolith-Auftrags, nicht als schnelle neue HTTP-Route jetzt. Ein alter Secondary (0.4.0) kennt die Route nicht und braucht dort weiter den heutigen Weg.

Verworfen, weil sie das Fenster nur verkleinern: kürzerer Takt, „Runde sofort“ nach dem Löschen, Neustart des dns-Containers.

Nicht geprüft
Dass der Recursor die SERVFAIL-Antwort genau wegen des fremden Zonenkopfs gibt, ist aus dem Muster geschlossen, nicht einzeln nachgewiesen.
Entfernen einer Rückwärtszone wurde nicht gesondert gemessen; nach dem Code gilt dasselbe.

2 · setup.sh secondary ohne Terminal prüft die Adressen nicht
Schwere: mittel
Bereich: Einrichten eines Secondary
Folgeauftrag: setup.sh-Entwicklung (setup.sh ist dafür eingefroren)
Was passiert
Wer einen Secondary per Skript einrichtet, also ohne Terminal, und dabei eine DNS-Adresse angibt, die der Rechner noch nicht hat, bekommt keine Warnung vorab. setup.sh meldet den Secondary beim Primary an, schreibt seine Einstellungen, lädt die Images und bricht erst beim Containerstart ab:

failed to bind host port <zweite Adresse>:53/tcp: cannot assign requested address
Das widerspricht der Regel für den Secondary: erst prüfen, dann ändern.

Fragen beantwortet
Adressen per Option, kein Terminal
Adressprüfung übersprungen
läuft nur mit Terminal
Beim Primary angemeldet
Secondary steht dort in der Liste
Einstellungen und Images
.env geschrieben, Images geladen
Start scheitert
Adresse gehört nicht zum Rechner
So tritt es auf
Auf einem Rechner, dem die gewünschte zweite DNS-Adresse noch fehlt, setup.sh secondary mit --listen-ip und --listen-ip-https starten, ohne Terminal (zum Beispiel per Skript oder ssh ohne -t).
setup.sh läuft durch bis zum Start und bricht dort ab.
Gesehen am 04.12.2026 auf dem Testrechner beim ersten Livetest der Release-Prüfung.

Ursache
Die Adressprüfung hat einen Owner, ensure_host_ipv4 (setup.sh:848). Sie hat drei Lücken:

Lücke	Stelle	Wirkung
Der Secondary ruft die Prüfung nur mit Terminal auf (if [[ "$tty" = 1 ]]). Der Primary ruft sie immer auf.	setup.sh:10042
Primary: 10971	Ohne Terminal wird gar nicht geprüft. Das ist der beobachtete Fall.
Findet setup.sh keine LAN-Adresse des Rechners, wird die Prüfung auch mit Terminal übersprungen, nur mit Warnung.	setup.sh:10043 bis 10045	Gleiche Folge: Abbruch erst beim Start.
In der Prüfung selbst: Ist die Adresse nicht da und findet setup.sh keine passende Netzwerkkarte, gibt es nur eine Warnung, dann geht es weiter. Dasselbe, wenn man „Jetzt hinzufügen?“ mit Nein beantwortet.	setup.sh:863 bis 880	Betrifft auch den Primary (zweite Adresse für HTTPS).
Wird dagegen eine passende Karte gefunden und gibt es kein Terminal, bricht die Rückfrage sauber mit „needs a terminal“ ab, vor jeder Änderung. Diesen Weg erreicht der Secondary ohne Terminal heute nur nie.

Folgen
Der Secondary ist beim Primary angemeldet, läuft aber nicht. Laut Code wird die Anmeldung beim Abbruch nicht zurückgenommen. Admin-Oberfläche und Watchdog des Primary melden ihn deshalb als nicht erreichbar, bis er läuft oder entfernt wird.
Auf dem Rechner bleiben Einstellungsdatei und geladene Images liegen. Ein zweiter Lauf, nachdem die Adresse ergänzt wurde, sollte das aufräumen; geprüft ist das nicht.
Die Fehlermeldung nennt nicht die Ursache „Adresse fehlt auf diesem Rechner“, sondern nur einen Docker-Fehler.
Lösungsrichtung
Die Prüfung ohne Terminal: fehlt die Adresse, mit klarer Meldung abbrechen und nichts ändern, etwa „Adresse X gehört noch nicht zu diesem Rechner, kein Terminal zum Nachfragen. Nichts geändert.“ Das gilt dann für Primary und Secondary gleich.
Der Secondary ruft die Prüfung immer auf, mit und ohne Terminal und auch ohne erkannte LAN-Adresse.
Offen für den Auftrag: ob ein Nein auf „Jetzt hinzufügen?“ weiterlaufen darf oder abbrechen soll.
Ein Textentwurf für 1 und 2 liegt bereit (nicht angewendet, Repository-Prüfung damit sauber). Er gehört in den setup.sh-Auftrag, Abschnitt 10.3.
