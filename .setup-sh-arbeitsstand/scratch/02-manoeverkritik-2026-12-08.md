<!-- Wortgetreue Ablage der Manöverkritik des Maintainers (übermittelt 2026-12-08 13:22 CET, erneut 15:00 CET; beide Fassungen zeichengleich). Nicht verändern. -->

# Manöverkritik und verbindliche Klarstellungen zum Entwicklungsbericht setup.sh

Mir ist bei der vollständigen Untersuchung deines Entwicklungsberichts eine Reihe fachlicher, methodischer und dokumentarischer Auffälligkeiten aufgefallen.

Ich möchte diese ausdrücklich als Manöverkritik verstanden wissen. Es geht nicht darum, deine bisherige Arbeit grundsätzlich infrage zu stellen oder bereits abgeschlossene, belastbare Untersuchungen erneut durchführen zu lassen.

Allerdings bestehen erhebliche Abweichungen zwischen dem ursprünglichen Entwicklungsauftrag, der tatsächlichen Arbeitspriorisierung, dem dokumentierten Untersuchungsstand und der von mir erwarteten Anwendung von AG-CODE-011.

Diese Abweichungen möchte ich nachfolgend konkret benennen und verbindlich klarstellen.

## 1. Grundsätzliches Verständnis und vollständige Anwendung von AG-CODE-011

Ich habe den Eindruck, dass AG-CODE-011 weiterhin zu eng ausgelegt und insbesondere nicht in seiner vollständigen vorgeschriebenen Reihenfolge angewendet wird.

AG-CODE-011 ist keine gewöhnliche Empfehlung zur Vermeidung identischer Codeblöcke.

Die Regel beschreibt einen verbindlichen Entwicklungsprozess, der bereits vor jeder Repositoryänderung beginnt.

Insbesondere gelten folgende Abschnitte aus dem unveränderten Regelwortlaut:

> Before any repository content is changed for any reason, the intended change MUST first be reasoned about to identify the affected capability, behavior, ownership, synonyms, alternative representations, and applicable native capabilities that MUST be considered. This reasoning MUST be completed before the search begins; a search without verifiable evidence of the preceding reasoning MUST NOT satisfy this rule. The complete repository and all applicable native capabilities MUST then be searched for same, related, or equivalent behavior, covering everything identified in the preceding reasoning. Repository modification MUST NOT begin before this search is complete.

Hieraus ergibt sich bereits eine verbindliche Reihenfolge.

Zunächst ist eigenständiges fachliches Reasoning erforderlich. Erst aus diesem Reasoning darf sich ergeben, wonach überhaupt gesucht werden muss.

Eine Suche, die lediglich aus bereits bekannten Funktionsnamen, vorhandenen Inventargruppen oder mechanisch ermittelten Ähnlichkeiten besteht, erfüllt diese Voraussetzung nicht automatisch.

Weiter heißt es:

> An existing capability qualifies as canonical owner when it provides, partially provides, governs, or overlaps the required behavior and is not proven independent under this rule. A qualifying capability MUST be reused or extended as the canonical owner; if several existing capabilities qualify, they MUST be treated as duplicates and MUST be consolidated into exactly one canonical owner. A new owner MUST NOT be created unless recorded evidence proves that no existing capability qualifies as canonical owner under this rule. Equivalent logic MUST NOT be reimplemented under another name, location, representation, or abstraction.

Und weiterhin:

> Size, age, legacy status, task scope, urgency, or reason for the change MUST NOT create an exemption. Implementations MUST share one canonical owner whenever any change to one, for any reason, would require a corresponding change in another to keep both correct. Behavior MUST NOT remain separate unless recorded evidence proves this independence; unproven independence MUST be treated as duplication.

Vereinfacht ausgedrückt erwarte ich deshalb folgenden Denk- und Arbeitsprozess:

1. Denken.
2. Suchen.
3. Erneut denken und die tatsächlichen Suchergebnisse fachlich bewerten.
4. Erst anschließend reagieren beziehungsweise die zulässige Änderung ableiten.
5. Nach der Änderung erneut suchen und die Einhaltung nachweisen.

Diese vereinfachte Darstellung ersetzt ausdrücklich nicht den vollständigen Regelwortlaut.

### 1.1 Reasoning vor der Suche

Vor Beginn einer Suche musst du verstanden haben, welche fachliche Fähigkeit tatsächlich untersucht wird.

Dazu gehören insbesondere:

- Die betroffene fachliche Fähigkeit.
- Das tatsächliche Verhalten.
- Die beabsichtigte Verantwortung.
- Die vorhandenen Zustände und Zustandsübergänge.
- Mögliche alternative Bezeichnungen.
- Fachliche Synonyme.
- Unterschiedliche Darstellungsformen.
- Alternative technische Implementierungen.
- Mögliche native Fähigkeiten.
- Andere Komponenten, welche dieselbe Verantwortung bereits besitzen könnten.
- Teilfähigkeiten, die innerhalb größerer Funktionen verborgen sein können.
- Mögliche Änderungskopplungen.
- Mögliche Überschneidungen zwischen Lesen, Schreiben, Validieren, Auflösen und Interpretieren.

Die Suche darf nicht ausschließlich auf dem beruhen, was dir während des ersten Lesens bereits aufgefallen ist.

Wenn du ausschließlich nach bereits bekannten Namen suchst, besteht die Gefahr, dass du nur diejenigen Implementierungen findest, deren Existenz du ohnehin bereits kennst.

Genau das soll AG-CODE-011 verhindern.

### 1.2 Suche vor jeder Implementierung

Die Suche ist keine nachträgliche Verifikation einer bereits entwickelten Lösung.

Sie ist eine zwingende Voraussetzung dafür, überhaupt eine Implementierungsentscheidung treffen zu dürfen.

Es ist insbesondere nicht zulässig:

- Zunächst eine neue Funktion zu entwerfen und anschließend nach ähnlichen Funktionen zu suchen.
- Zunächst einen neuen Hilfsmechanismus anzulegen und anschließend dessen Notwendigkeit zu begründen.
- Eine neue Abstraktion zu entwickeln, bevor vorhandene Owner vollständig untersucht wurden.
- Eine vorhandene Implementierung unter einem anderen Namen nachzubauen.
- Eine bereits bestehende native Fähigkeit erneut in Bash zu implementieren, ohne ihre Eignung untersucht zu haben.
- Eine vorhandene Funktion lediglich deshalb nicht zu verwenden, weil ihre Erweiterung aufwendiger erscheint als eine Neuentwicklung.
- Eine neue Wrapper-Funktion anzulegen, deren eigenständige Verantwortung nicht nachgewiesen wurde.

Die Suche nach einem vorhandenen Owner muss stattfinden, bevor neuer Code angelegt oder bestehender Code entsprechend verändert wird.

### 1.3 Bewertung nach der Suche

Ein Suchergebnis ist noch keine fachliche Entscheidung.

Nach der Suche musst du erneut eigenständig über die Ergebnisse nachdenken.

Du musst beurteilen:

- Welche Implementierungen tatsächlich dieselbe Fähigkeit besitzen.
- Welche Implementierungen diese Fähigkeit teilweise besitzen.
- Welche Implementierungen dieselbe fachliche Verantwortung kontrollieren.
- Welche Implementierungen voneinander abhängig sind.
- Welche Implementierungen dieselben Regeln unterschiedlich darstellen.
- Welche Implementierungen dieselben Zustände verwalten.
- Welche Implementierungen bei einer fachlichen Änderung gemeinsam angepasst werden müssten.
- Welche Implementierungen nachweislich unabhängig sind.
- Welcher bestehende Owner für die Konsolidierung geeignet ist.

Das Ergebnis dieser Bewertung bestimmt den weiteren Lösungsweg.

Nicht deine ursprüngliche Implementierungsidee, nicht der Name einer Funktion und nicht eine zuvor gebildete Inventargruppe bestimmen den Owner.

### 1.4 Umkehr der Beweislast

AG-CODE-011 verlangt ausdrücklich nicht, dass zunächst die vollständige Identität zweier Implementierungen nachgewiesen werden muss, bevor diese als Duplikate behandelt werden.

Bereits teilweise vorhandene, überlappende oder gemeinsam kontrollierte Funktionalität ist relevant.

Nicht nachgewiesene Unabhängigkeit ist als Duplikation zu behandeln.

Daraus folgt:

- Unterschiedliche Funktionsnamen beweisen keine Unabhängigkeit.
- Unterschiedliche Parameter beweisen keine Unabhängigkeit.
- Unterschiedliche Rückgabewerte beweisen keine Unabhängigkeit.
- Unterschiedliche Aufrufer beweisen keine Unabhängigkeit.
- Unterschiedliche Rollen beweisen keine Unabhängigkeit.
- Unterschiedliche Abstraktionsebenen beweisen keine Unabhängigkeit.
- Unterschiedliche Programmiersprachen beweisen keine Unabhängigkeit.
- Unterschiedliche Dateigrenzen beweisen keine Unabhängigkeit.
- Unterschiedliche Implementierungsformen beweisen keine Unabhängigkeit.
- Unterschiedliche historische Entstehungsgründe beweisen keine Unabhängigkeit.

Die Tatsache, dass eine Funktion bereits existiert, rechtfertigt ebenfalls nicht automatisch ihren Fortbestand.

Ich erwarte nicht, dass du das Fortbestehen vorhandener Implementierungen als Normalzustand annimmst und anschließend nach Gründen für deren Konsolidierung suchst.

Ich erwarte, dass du bei verwandten und überlappenden Fähigkeiten das getrennte Bestehen anhand belastbarer fachlicher Erkenntnisse rechtfertigst.

Wo dieser Nachweis fehlt, ist die Duplikation entsprechend der Regel zu behandeln.

## 2. Konkretes Beispiel: Konfigurationsverwaltung innerhalb der setup.sh

Bei der Untersuchung deines Entwicklungsberichts ist mir insbesondere die Anzahl der Funktionen zur Verarbeitung der Umgebungskonfiguration aufgefallen.

| Funktion | Dokumentierte Verantwortung |
|---|---|
| `env_raw_assignments` | Konfiguration lesen |
| `env_file_keys` | Konfigurationsschlüssel lesen |
| `get_env_var` | Konfigurationswerte lesen |
| `_compose_parse_env_value` | Konfigurationswerte interpretieren |
| `rewrite_env_key_locked` | Konfigurationssyntax erkennen und Zuweisungen ersetzen |
| `validate_env_assignment` | Gültigkeit von Konfigurationszuweisungen bestimmen |
| `set_env_assignment` | Konfigurationszuweisungen schreiben |
| `set_env_key` | Konfigurationswerte validieren und schreiben |
| `append_env_line_locked` | Konfigurationszuweisungen ergänzen |
| `env_key_fill` | Konfigurationswerte lesen, ergänzen und migrieren |
| `warn_env_key_overridden` | Konfigurationsüberschreibungen erkennen |

Auf fachlicher Ebene sehe ich hier zunächst zwei wesentliche Grundfähigkeiten:

1. ENV lesen.
2. ENV schreiben.

Die übrigen beschriebenen Tätigkeiten sind zunächst auf ihre Zugehörigkeit zu diesen beiden Fähigkeiten zu untersuchen.

Die Interpretation eines Konfigurationswertes, das Auflisten von Schlüsseln, die Existenzprüfung eines Schlüssels, die Ermittlung des letzten Wertes, die Behandlung leerer Werte und die Auflösung von Overrides sind beispielsweise unterschiedliche Anforderungen an das Lesen beziehungsweise Interpretieren einer Konfiguration.

Sie sind nicht allein deshalb eigenständige fachliche Fähigkeiten, weil hierfür unterschiedliche Funktionen existieren.

Entsprechendes gilt für das Ergänzen, Ersetzen, Entfernen, Validieren und gesperrte Schreiben von Konfigurationswerten.

### 2.1 Mehrfach implementierte Konfigurationssyntax

Die Quellcodegegenprüfung der Baseline zeigt unter anderem:

- `env_raw_assignments` interpretiert die Konfigurationsdatei mittels eines eigenen `awk`-Ausdrucks.
- `env_file_keys` verwendet einen weiteren, eigenständigen `awk`-Ausdruck.
- `rewrite_env_key_locked` erkennt Zuweisungen ebenfalls mittels eigener `awk`-Logik.
- `validate_env_assignment` definiert erneut, welche Zeichen einen gültigen Schlüssel bilden.
- `_compose_parse_env_value` implementiert zusätzliche Regeln zur Interpretation der Werte.

Diese Implementierungen müssen im Zusammenhang untersucht werden.

Die fachliche Definition eines gültigen ENV-Schlüssels darf nicht unabhängig mehrfach gepflegt werden.

Die fachliche Definition einer Konfigurationszuweisung darf nicht unabhängig mehrfach gepflegt werden.

Die fachliche Definition der Konfigurationssyntax darf nicht unabhängig mehrfach gepflegt werden.

Die Interpretation der Konfigurationsprioritäten darf nicht unabhängig mehrfach gepflegt werden.

Wenn sich eine dieser Regeln ändert und anschließend mehrere Funktionen angepasst werden müssen, um weiterhin korrekt zu arbeiten, liegt eine Änderungskopplung im Sinne von AG-CODE-011 vor.

### 2.2 Delegation ist nicht automatisch ein Unabhängigkeitsnachweis

Bei `get_env_var` besteht bereits eine Delegation an `env_raw_assignments` und `_compose_parse_env_value`.

Das ist zunächst eine beobachtbare Implementierungsstruktur.

Es beantwortet jedoch nicht die Frage, weshalb `get_env_var` als zusätzliche Funktion benötigt wird.

Gleiches gilt für `set_env_key`, `set_env_assignment`, die Append- und Rewrite-Wrapper sowie weitere Adapter.

Eine delegierende Funktion ist nicht automatisch redundante Logik. Ihre Existenz ist aber auch nicht automatisch fachlich gerechtfertigt.

Ich erwarte deshalb, dass du nicht nur die mehrfach implementierte Logik untersuchst, sondern ebenfalls prüfst, ob die Anzahl der vorhandenen Schnittstellen und Abstraktionsebenen tatsächlich notwendig ist.

Eine Funktion darf nicht allein deshalb erhalten bleiben, weil sie eine andere Funktion aufruft.

Eine Funktion darf nicht allein deshalb erhalten bleiben, weil viele Aufrufer existieren.

Eine Funktion darf nicht allein deshalb erhalten bleiben, weil ihre Entfernung mehrere Aufruferänderungen erfordern würde.

### 2.3 Erwartete Untersuchung

Ich möchte konkret nachvollziehen können:

- Weshalb diese Funktionen überhaupt getrennt existieren.
- Welche Verantwortung jede Funktion tatsächlich besitzt.
- Welche Funktionen dieselbe Grundfähigkeit bereitstellen.
- Welche Teiloperationen bereits mehrfach implementiert sind.
- Welche Regeln mehrfach dargestellt werden.
- Welche bestehenden Funktionen als kanonische Owner infrage kommen.
- Welche Funktionen lediglich zusätzliche Aufrufebenen darstellen.
- Welche Funktionen vollständig entfallen könnten.
- Welche Funktionen aufgrund nachgewiesener eigenständiger Verantwortung erhalten bleiben müssen.
- Welche Funktionalität durch vorhandene native Fähigkeiten bereits bereitgestellt wird.
- Welche Implementierungen im übrigen Repository dieselbe Verantwortung besitzen.
- Welche Unterschiede zwischen den Implementierungen tatsächlich fachlich erforderlich sind.
- Welche Unterschiede lediglich historisch entstandene Abweichungen darstellen.

Dabei ist insbesondere die bereits vorhandene Compose-Funktionalität zu untersuchen.

Ich erwarte einen Vergleich mit den tatsächlich vorhandenen nativen Fähigkeiten, nicht die bloße Behauptung, dass ein eigener Parser erforderlich sei.

Ebenso sind vorhandene Rust-Implementierungen und andere Konfigurationszugriffe des Repositorys einzubeziehen.

### 2.4 Keine Vorfestlegung der Zielimplementierung

Meine Betrachtung von ENV lesen und ENV schreiben ist ausdrücklich eine fachliche Ausgangsfrage.

Ich gebe damit weder zwei neue Funktionen frei noch lege ich fest, dass die gesamte Konfigurationsverwaltung zwingend aus genau zwei Bash-Funktionen bestehen muss.

Das würde der vorgeschriebenen Owner-Suche vorgreifen.

Ich erwarte vielmehr, dass du nachvollziehbar ermittelst, weshalb für diese beiden grundlegenden Tätigkeiten gegenwärtig eine derart umfangreiche Funktionslandschaft existiert und welche Bestandteile tatsächlich notwendig sind.

Der Maßstab ist nicht, wie viele vorhandene Funktionen sich weiterhin rechtfertigen lassen.

Der Maßstab ist, wie wenige tatsächlich erforderliche Implementierungen unter vollständigem Erhalt der notwendigen Funktionalität ausreichen.

## 3. Die 38 Verdachtsgruppen und 35 Capabilities dürfen keine Untersuchungsgrenze werden

In deinem Entwicklungsbericht dokumentierst du 38 Verdachtsgruppen, die aus den 250 Verdachtsnotizen der Erstinventur gebildet wurden.

Zusätzlich verwendest du die vorläufige Capability-Matrix C001 bis C035.

Ich möchte ausdrücklich verhindern, dass du dich im weiteren Entwicklungsverlauf ausschließlich auf diese bereits identifizierten Gruppen konzentrierst.

Die 38 Verdachtsgruppen sind keine abschließende Liste aller Duplikationen.

Die 250 Verdachtsnotizen sind keine abschließende Liste aller Produktmängel.

Die 35 Capabilities sind keine abschließende Definition sämtlicher fachlicher Fähigkeiten der setup.sh.

Diese Informationen entstanden aus einer Erstuntersuchung. Sie stellen eine Arbeitsgrundlage dar, aber keine Begrenzung des Untersuchungsgegenstands.

### 3.1 Gefahr einer selbstbestätigenden Untersuchung

Wenn du die weitere Untersuchung ausschließlich anhand der bestehenden Verdachtsgruppen durchführst, entsteht folgende methodische Gefahr:

1. Du identifizierst beim ersten Lesen einige mögliche Überschneidungen.
2. Du ordnest diese Überschneidungen bestehenden Gruppen zu.
3. Du untersuchst anschließend ausschließlich die gebildeten Gruppen.
4. Du bestätigst beziehungsweise widerlegst die ursprünglich erkannten Auffälligkeiten.
5. Du erklärst die Untersuchung für vollständig, weil alle zuvor selbst gebildeten Gruppen bearbeitet wurden.

Damit würdest du lediglich die Vollständigkeit der Bearbeitung deiner eigenen Vorauswahl nachweisen.

Du würdest nicht die Vollständigkeit der Untersuchung nach AG-CODE-011 nachweisen.

Eine bereits bestehende Klassifikation kann nicht gleichzeitig die alleinige Grundlage dafür sein, ihre eigene Vollständigkeit festzustellen.

### 3.2 Gruppenübergreifende Überschneidungen

Es ist insbesondere zu berücksichtigen, dass die vorhandenen Gruppen selbst miteinander überlappen können.

Beispiele aus deinem Bericht:

| Gruppen | Mögliche gemeinsame Untersuchung |
|---|---|
| D-01 und D-04 | Interpretation derselben Konfigurationssyntax beim Lesen und Schreiben |
| D-01 und D-02 | Konfigurationswerte und Override-Auflösung |
| D-02 und D-05 | Override-Behandlung bei der Konfigurationserzeugung |
| D-05 und D-06 | Konfigurationsschlüssel und SOT |
| D-07 und D-08 | DHCP-Modi und Serviceaktivierung |
| D-09 und D-11 | Stack-Erkennung und Pfadauflösung |
| D-13 und D-16 | Servicebefehle und Host-Service-Manager |
| D-14 und D-15 | Befehlsformen, Hilfe und Dispatcher |
| D-17 und D-20 | Paketinstallation und Werkzeugverfügbarkeit |
| D-21 bis D-25 | Eingabeprüfung, Normalisierung und fachliche Validierungsregeln |
| D-26 bis D-28 | Meldungen, Fehlerbehandlung und Abbruchpfade |
| D-28 und D-34 | Cleanup und Wiederherstellung |
| D-30 und D-32 | Zustandsverzeichnisse und Pfadidentität |
| D-31 und D-33 | Releasekanäle und Repositoryzustand |
| D-34 und D-35 | Ressourcenidentität, Wiederherstellung und Containerzustand |
| D-36 und D-37 | Netzwerkkonfiguration und gemeinsamer Rollen-Lifecycle |

Diese Übersicht ist ebenfalls nicht vollständig. Sie dient ausschließlich dazu, die Problematik zu verdeutlichen.

Du darfst Gruppen nicht unabhängig bearbeiten, wenn dadurch gemeinsame Fähigkeiten weiterhin getrennt betrachtet werden.

### 3.3 Fähigkeiten ohne bisherige Auffälligkeit

Eine Funktion, für die während Pass 1 keine Verdachtsnotiz angelegt wurde, ist nicht automatisch frei von Duplikationen.

Ein Inventareintrag ohne Verdacht ist kein Nachweis seiner fachlichen Unabhängigkeit.

Ebenso ist eine Capability ohne bisher zugeordnete Verdachtsgruppe nicht automatisch unproblematisch.

In Abschnitt 8.10 nennst du selbst C002 und C028 als Fähigkeiten ohne bisherigen Verdachtsfall.

Gerade diese Fähigkeiten müssen vollständig untersucht werden.

Das gilt ebenso für sämtliche übrigen Funktionen, Variablen, Konstanten, Top-Level-Bereiche, generierten Implementierungen und fachlichen Zustände.

### 3.4 Verbindliche Konsequenz

Die weitere Untersuchung hat sich an der tatsächlichen Produktfunktionalität zu orientieren.

Nicht an der Vollständigkeit einer bestehenden Verdachtsliste.

Nicht an der Anzahl vorhandener Gruppen.

Nicht an der Anzahl bereits definierter Capabilities.

Nicht an der Anzahl ausgefüllter Inventarspalten.

Die bestehende Klassifikation ist zu erweitern, zusammenzuführen, aufzuteilen oder zu verwerfen, wenn die fachliche Untersuchung dies erfordert.

Eine zusätzliche oder veränderte Klassifikation benötigt keinen eigenständigen Entwicklungsauftrag und keine Maintainer-Entscheidung, sofern dadurch keine Produktentscheidung getroffen oder Freigabegrenze überschritten wird.

## 4. Manöverkritik zur bislang nicht durchgeführten AG-CODE-011-Untersuchung

Dieser Punkt betrifft den Kern des Entwicklungsauftrags.

Wir haben bereits ausführlich darüber gesprochen, dass ein unverhältnismäßig großer Teil deiner bisherigen Tätigkeit auf die Entwicklung, Korrektur und Validierung deiner eigenen Arbeitsmittel entfallen ist.

Du hast diese Fehlpriorisierung inzwischen selbst bestätigt.

Dein Entwicklungsbericht dokumentiert jedoch zusätzlich, welche konkreten fachlichen Untersuchungen dadurch nicht durchgeführt wurden.

| Verpflichtender Untersuchungsgegenstand | Dokumentierter Stand |
|---|---|
| Fachliche Fähigkeiten identifizieren | Vorläufige Matrix vorhanden |
| Tatsächliches Verhalten vollständig verstehen | Erstinventur vorhanden |
| Synonyme identifizieren | Nicht systematisch durchgeführt |
| Alternative Darstellungsformen untersuchen | Teilweise Verdachtsnotizen |
| Alternative Implementierungsformen untersuchen | Teilweise Verdachtsnotizen |
| Native Fähigkeiten untersuchen | Nicht durchgeführt |
| Repositoryweite Suche nach gleichartigem Verhalten | Nicht durchgeführt |
| Teilweise überlappende Implementierungen vollständig ermitteln | Erste Gruppen vorhanden |
| Änderungskopplung untersuchen | Nicht durchgeführt |
| Unabhängigkeit nachweisen | Nicht durchgeführt |
| Kanonische Owner bestimmen | Nicht durchgeführt |
| Konsolidierungsplan ableiten | Nicht durchgeführt |
| Transitive Seiteneffekte untersuchen | Nicht abgeschlossen |
| Variablenownership vollständig untersuchen | Nicht abgeschlossen |
| Historischen Schreibstil untersuchen | Nicht begonnen |

Ich möchte ausdrücklich hervorheben, dass genau diese Tätigkeiten Gegenstand des ursprünglichen Entwicklungsauftrags sind.

Es handelt sich nicht um nachträglich hinzugekommene Anforderungen.

Es handelt sich nicht um eine Erweiterung des Auftrags.

Es handelt sich nicht um eine neue Entwicklungsrichtung.

Diese Untersuchungen waren von Beginn an erforderlich.

### 4.1 Erstinventarisierung ist keine vollständige fachliche Untersuchung

Du hast 11.438 Quellcodezeilen erfasst und 426 Funktionen inventarisiert.

Du hast 461 Inventareinträge angelegt und 3.102 Aufrufreferenzen dokumentiert.

Du hast zahlreiche Variablen, direkte Seiteneffekte und mögliche Probleme erfasst.

Diese Tätigkeiten besitzen einen nachvollziehbaren Nutzen.

Sie beantworten jedoch nicht automatisch die entscheidende Frage:

Welche fachlichen Fähigkeiten werden innerhalb der setup.sh bereitgestellt, welche davon existieren mehrfach und welcher vorhandene Owner muss diese Fähigkeiten zukünftig kanonisch besitzen?

Die Erfassung eines Funktionsnamens ist kein Verständnisbeleg.

Die Erfassung einer Aufrufstelle ist kein Ownership-Nachweis.

Die Erfassung eines Variablennamens ist kein Datenflussnachweis.

Die Erfassung eines direkten Seiteneffekts ist kein Nachweis sämtlicher Auswirkungen.

Die vollständige Zuordnung physischer Quellcodezeilen ist kein Nachweis vollständigen fachlichen Verständnisses.

Die Übereinstimmung zweier mechanischer Zählverfahren ist kein Nachweis fachlicher Unabhängigkeit.

### 4.2 Fehlende Untersuchung fachlicher Synonyme

Dein Bericht enthält zahlreiche Funktionsnamen und mögliche Gruppierungen.

Es fehlt jedoch eine systematische Untersuchung der fachlichen Synonyme.

Beispielsweise kann dieselbe fachliche Fähigkeit unter Bezeichnungen wie folgenden auftreten:

- Read.
- Get.
- Load.
- Resolve.
- Lookup.
- Find.
- Detect.
- Parse.
- Extract.
- List.
- Inspect.
- Discover.
- Determine.
- Validate.
- Check.
- Verify.
- Assert.
- Ensure.
- Normalize.
- Canonicalize.
- Apply.
- Set.
- Write.
- Rewrite.
- Update.
- Restore.
- Migrate.
- Adopt.
- Reconcile.

Diese Begriffe sind weder automatisch gleichbedeutend noch automatisch unabhängig.

Sie verdeutlichen vielmehr, weshalb eine Suche nach Funktionsnamen allein nicht genügt.

Eine Funktion namens `resolve` kann denselben fachlichen Zustand ermitteln wie eine Funktion namens `get`.

Eine Funktion namens `ensure` kann eine Prüfung und Mutation gleichzeitig durchführen.

Eine Funktion namens `debug` kann indirekt eine Konfigurationsmigration auslösen.

Eine Funktion namens `restore` kann dieselbe Schreiboperation verwenden wie eine Funktion namens `update`.

Genau diese Zusammenhänge müssen aus dem tatsächlichen Verhalten heraus untersucht werden.

### 4.3 Fehlende Untersuchung alternativer Darstellungsformen

AG-CODE-011 berücksichtigt ausdrücklich alternative Darstellungsformen.

Eine fachliche Regel kann gleichzeitig existieren als:

- Bash-Bedingung.
- Regulärer Ausdruck.
- `case`-Verzweigung.
- `awk`-Ausdruck.
- `sed`-Ausdruck.
- `jq`-Filter.
- Rust-Funktion.
- Rust-Konstante.
- YAML-Wert.
- Compose-Profil.
- JSON-Datenstruktur.
- ENV-Schlüssel.
- Statischer Hilfetext.
- Generierte Servicekonfiguration.
- Liste unterstützter Werte.
- Konfigurationsvorlage.
- Fehlertext.
- Recovery-Anweisung.

Dass dieselbe fachliche Regel in unterschiedlichen technischen Darstellungsformen existiert, bedeutet nicht, dass sie unabhängig ist.

Wenn die Änderung einer zulässigen Wertemenge gleichzeitig eine Anpassung der Validierung, der SOT, des Assistenten und des Hilfetexts erfordert, besteht eine fachliche Änderungskopplung.

Die Untersuchung muss daher über die reine Suche nach ähnlichem Programmcode hinausgehen.

### 4.4 Fehlende Untersuchung nativer Fähigkeiten

Die Prüfung nativer Fähigkeiten ist eine eigenständige Pflicht nach AG-CODE-011.

Ich erwarte diese Prüfung nicht erst, nachdem bereits eine neue Implementierung geplant wurde.

Es ist zunächst zu untersuchen, was die vorhandenen und ohnehin benötigten Komponenten tatsächlich leisten können.

Dazu gehören insbesondere:

- Bash und dessen vorhandene Sprachmittel.
- Git und dessen vorhandene Repositoryoperationen.
- Docker und dessen Objektverwaltung.
- Docker Compose und dessen Konfigurationsauflösung.
- Vorhandene JSON-Verarbeitung.
- Bereits vorhandene YAML-Verarbeitung.
- Vorhandene Dateisystemwerkzeuge.
- Vorhandene Locking-Mechanismen.
- Vorhandene Archivierungsmechanismen.
- Vorhandene Netzwerkwerkzeuge.
- Bereits eingesetzte Systemdienstverwaltung.
- Bereits vorhandene Rust-Funktionalität.
- Bereits vorhandene REST- und CLI-Schnittstellen.

Die bloße Möglichkeit, eine neue Bash-Funktion zu schreiben, begründet keine Notwendigkeit für diese Funktion.

Ebenso ist die bloße Existenz eines nativen Werkzeugs noch kein Nachweis seiner Eignung.

Zu untersuchen sind die tatsächlichen Verträge, die unterstützten Varianten, die Verfügbarkeit während der jeweiligen Bootstrap- und Laufzeitphase sowie das vorhandene Fehlerverhalten.

Ich möchte nicht erleben, dass zunächst ein eigener Parser, Resolver oder Zustandsmechanismus entwickelt wird und erst anschließend festgestellt wird, dass die Funktionalität bereits nativ vorhanden war.

### 4.5 Fehlende repositoryweite Untersuchung

Die Liste von 22 Repositorydateien mit einem Bezug zur setup.sh ist kein Ersatz für die vorgeschriebene repositoryweite Suche nach fachlich gleichen, verwandten oder überlappenden Fähigkeiten.

Eine Implementierung muss den Namen `setup.sh` nicht enthalten, um dieselbe Fähigkeit bereitzustellen.

Eine Rust-Funktion zur Verarbeitung von ENV-Werten kann dieselbe fachliche Verantwortung besitzen, ohne die setup.sh zu erwähnen.

Eine SOT-Definition kann dieselbe fachliche Regel kontrollieren, ohne auf die Funktion zu verweisen, welche diese Regel in Bash implementiert.

Eine CI-Implementierung kann dieselbe Konfigurationsstruktur unabhängig interpretieren.

Eine Compose-Konfiguration kann dieselbe Ressourcenidentität definieren, die in Bash erneut abgeleitet wird.

Die Suche muss deshalb anhand der zuvor ermittelten fachlichen Fähigkeit erfolgen.

Nicht ausschließlich anhand der Dateinamen oder bekannten Funktionsnamen.

### 4.6 Fehlende Untersuchung der Änderungskopplung

Die Untersuchung der Änderungskopplung ist einer der wichtigsten Bestandteile von AG-CODE-011.

Du musst für verwandte Implementierungen insbesondere hinterfragen:

Wenn sich die zugrunde liegende fachliche Anforderung ändert, welche weiteren Implementierungen müssten ebenfalls geändert werden, damit das gesamte Produkt weiterhin korrekt funktioniert?

Beispiele:

- Eine neue unterstützte ENV-Syntax.
- Eine veränderte Regel für gültige Schlüssel.
- Ein zusätzlicher DHCP-Modus.
- Eine neue Definition eines unterstützten Releasekanals.
- Ein veränderter Stack-Pfad.
- Eine neue Definition der Installationsidentität.
- Eine veränderte Liste benötigter Werkzeuge.
- Eine veränderte Backup-Namenskonvention.
- Ein neuer Containerzustand.
- Ein zusätzlicher Fehlerzustand.
- Ein veränderter Recovery-Vertrag.
- Eine geänderte CLI-Argumentstruktur.
- Eine zusätzliche Konfigurationsquelle.

Wenn mehrere Implementierungen angepasst werden müssen, um dieselbe fachliche Regel weiterhin korrekt abzubilden, ist die Änderungskopplung zu berücksichtigen.

Es genügt nicht, dass die Funktionen gegenwärtig unterschiedliche Aufgabenbezeichnungen tragen.

### 4.7 Fehlende Untersuchung transitiver Seiteneffekte

Dein weiterer Arbeitsplan sieht die vollständige Untersuchung transitiver Seiteneffekte teilweise erst nach der Bearbeitung der Owner- und Duplikatgruppen vor.

Das halte ich fachlich für problematisch.

Die indirekten Auswirkungen einer Funktion können Bestandteil ihrer tatsächlichen Verantwortung sein.

Eine Funktion, die scheinbar nur einen Pfad auflöst, kann eine Datei verschieben.

Eine Funktion, die scheinbar nur DNS-Antworten prüft, kann über weitere Aufrufe Pakete installieren.

Eine Funktion, die scheinbar nur den Zustand eines Stacks ermittelt, kann über einen Resolver Konfigurationsdateien verändern.

Eine Funktion, die scheinbar nur eine Konfigurationsänderung vornimmt, kann Services anhalten, Container neu erstellen und Rollbacks auslösen.

Ohne diese Zusammenhänge vollständig zu verstehen, kann nicht zuverlässig entschieden werden, ob zwei Implementierungen unabhängig sind.

Die transitiven Seiteneffekte sind deshalb spätestens innerhalb der jeweiligen fachlichen Owner-Untersuchung zu berücksichtigen.

Ich verlange hierfür keine zusätzliche Phase.

Ich verlange auch keine neue Prüfsoftware.

Ich erwarte, dass du diese Zusammenhänge im Zuge der tatsächlichen Untersuchung verstehst und in die Ownership-Entscheidung einbeziehst.

### 4.8 Fehlende Untersuchung der Variablenownership

Dein Bericht nennt:

- 160 unterschiedliche gelesene globale Variablennamen.
- 233 unterschiedliche geschriebene globale Variablennamen.
- 719 unterschiedliche lokale Variablennamen.
- 167 Zuweisungen am Zeilenanfang.
- Drei readonly- beziehungsweise declare-r-Deklarationen.

Diese Zählungen beantworten nicht, welche Variablen tatsächlich eigenständige fachliche Zustände darstellen.

Insbesondere bleibt offen:

- Wer besitzt den jeweiligen Zustand?
- Wer initialisiert ihn?
- Wer darf ihn verändern?
- Wer liest ihn?
- Welche Funktionen verändern ihn indirekt?
- Welche Variablen bilden denselben Zustand mehrfach ab?
- Welche Variablen enthalten abgeleitete Werte?
- Welche Variablen besitzen eine kanonische Datenquelle?
- Welche Variablen werden über Prozessgrenzen übergeben?
- Welche Variablen werden nach einem Prozesswechsel überschrieben?
- Welche Variablen werden durch dynamisches Scoping verändert?
- Welche Variablen besitzen widersprüchliche Initialisierungsregeln?
- Welche Variablen können vollständig entfallen?
- Welche Konstanten werden unabhängig mehrfach gepflegt?
- Welche Zustände gehören fachlich zusammen?

AG-CODE-011 endet nicht bei Funktionen.

Dieselbe fachliche Information darf nicht unter mehreren Variablennamen oder in mehreren Zustandsdarstellungen unabhängig gepflegt werden.

Die Anzahl unterschiedlicher Variablennamen ist kein Nachweis vollständiger Variablenownership.

### 4.9 Fehlende kanonische Owner

Dein Bericht weist folgende Inventarspalten als vollständig leer aus:

| Spalte | Bearbeitet |
|---|---:|
| `effect_transitive` | 0 von 461 |
| `capability` | 0 von 461 |
| `equiv_group` | 0 von 461 |
| `owner_candidate` | 0 von 461 |
| `disposition` | 0 von 461 |

Damit fehlen genau diejenigen Untersuchungsergebnisse, die für die eigentliche Konsolidierung erforderlich sind.

Mir ist bewusst, dass eine leere Inventarspalte nicht zwangsläufig bedeutet, dass du noch nie über den entsprechenden Sachverhalt nachgedacht hast.

Dein eigener Bericht bestätigt allerdings ausdrücklich, dass die systematische Capability-, Äquivalenz-, Owner- und Dispositionsuntersuchung noch nicht durchgeführt wurde.

Die 250 Verdachtsnotizen und 38 Gruppen sind hierfür vorbereitende Erkenntnisse.

Sie sind kein Ersatz für die eigentliche Untersuchung.

### 4.10 Verhältnismäßigkeit deiner bisherigen Tätigkeit

Dein Bericht dokumentiert:

| Gegenstand | Dokumentierter Umfang |
|---|---:|
| Eigentliche setup.sh | 11.438 Zeilen |
| Eigene temporäre Shell-Skripte | 30 |
| Zeilen eigener temporärer Shell-Skripte | 3.494 |
| Scratch-Commits | 173 |
| Weitere Arbeitsablage-Commits | 23 |
| Advisor-Runden zu Pass 1 | 15 |
| Weitere Gate-Runden | 9 |
| Systematisch abgeschlossene Owner-Untersuchungen | 0 |
| Produktänderungen | 0 |

Deine internen Prüfskripte erreichten damit bereits einen Umfang von rund 30,5 Prozent der physischen Zeilenzahl des eigentlichen Untersuchungsgegenstands.

Ich leite daraus ausdrücklich keine Aussage über deren technische Qualität oder den tatsächlichen Zeitverbrauch pro Zeile ab.

Die Größenordnung verdeutlicht jedoch, wie umfangreich sich die Entwicklung interner Arbeitsmittel verselbstständigt hat.

Die dokumentierten Commit-Zeitspannen zeigen gleichzeitig, dass ein erheblicher Teil der bisherigen Tätigkeit auf diese Arbeitsmittel entfiel.

Ich habe Verständnis dafür, dass mechanische Untersuchungen zur Absicherung fachlicher Erkenntnisse verwendet werden.

Ich habe jedoch kein Verständnis dafür, dass deren Entwicklung über einen derart langen Zeitraum zur Voraussetzung einer Untersuchung gemacht wurde, die überwiegend eigenständiges fachliches Reasoning, Quellcodeverständnis und gezielte Recherche erfordert.

Dein eigener Bericht stellt fest, dass die weitere AG-CODE-011-Untersuchung nicht von diesen Werkzeugen abhängig ist.

Damit bestätigt dein Bericht zugleich, dass die bisherige Zurückstellung der eigentlichen Untersuchung nicht technisch erforderlich war.

### 4.11 Erwartung an die weitere Tätigkeit

Ich erwarte jetzt eine tatsächliche fachliche Untersuchung der Produktfunktionalität.

Ich erwarte insbesondere keine weitere Verlagerung der Tätigkeit auf:

- Neue Inventarisierungssoftware.
- Neue Vergleichssoftware.
- Neue Prüfskripte.
- Neue Negativkontrollen für eigene Arbeitsmittel.
- Neue Abnahmeschleifen für temporäre Werkzeuge.
- Neue Regeländerungsvorschläge aufgrund eigener Werkzeugprobleme.
- Neue formale Zwischenphasen.
- Neue Dokumentationssysteme.
- Neue Matrizen, deren Erstellung nicht unmittelbar zum fachlichen Ergebnis beiträgt.

Deine Arbeitsmittel bleiben deine Angelegenheit.

Die Qualität und Nachvollziehbarkeit der Untersuchungsergebnisse bleiben selbstverständlich verpflichtend.

Ich möchte jedoch Fortschritte bei der tatsächlichen Ermittlung kanonischer Owner sehen und nicht primär Fortschritte bei der Absicherung deiner eigenen Arbeitsmethodik.

## 5. Konkrete sachliche und dokumentarische Mängel des Entwicklungsberichts

Bei der Untersuchung deines Entwicklungsberichts sind mir mehrere konkrete Abweichungen aufgefallen.

Ich unterscheide hierbei zwischen eindeutigen Widersprüchen, unzureichend begründeten Aussagen und möglichen Übertragungsfehlern.

Die nachfolgenden Punkte sind keine Aufforderung, einen neuen Entwicklungsbericht zu erstellen oder eine zusätzliche Berichtsabnahme einzuleiten.

Sie dienen dazu, die Aussagekraft deiner bisherigen Ergebnisse richtig einzuordnen und vergleichbare Probleme bei der weiteren Untersuchung zu vermeiden.

### 5.1 Falsche Zuordnung der Secondary-Konfiguration

**Fundstelle:** Abschnitt 8.3.4, generierte Skripte und Konfigurationen.

Du ordnest die Secondary-ENV-Vorlage aus `cmd_secondary`, I-0438, der Verdachtsgruppe D-03 zu.

D-03 behandelt jedoch die Auflösung der Laufzeit-ENV-Datei.

Die doppelte Konfigurationserzeugung von Primary und Secondary wird in D-05 behandelt.

Die richtige fachliche Zuordnung für den beschriebenen Sachverhalt ist daher D-05.

Die wahrscheinlichste Erklärung ist eine nachträgliche Änderung der Gruppennummerierung, ohne sämtliche bereits vorhandenen Verweise entsprechend anzupassen.

Ob dies tatsächlich die Ursache war, geht aus dem Bericht nicht hervor.

Relevant ist daran nicht lediglich der fehlerhafte Verweis. Wenn du solche Zuordnungen später zur automatischen Gruppierung oder Bearbeitung verwendest, kann eine falsche Zuordnung dazu führen, dass ein Sachverhalt bei der richtigen Untersuchung nicht berücksichtigt wird.

### 5.2 Falsche Zuordnung der OpenRC-Befehlsverarbeitung

**Fundstelle:** Abschnitt 8.3.4.

Du ordnest die Erzeugung und das anschließende Rückparsen von OpenRC-Befehlsstrings der Gruppe D-07 zu.

D-07 behandelt die DHCP-Modi.

Die betreffenden Funktionen `write_lancache_openrc_services` und `stack_unit_install_dir` werden hingegen in D-13 behandelt.

Die korrekte Zuordnung ist D-13, gegebenenfalls mit weiteren Überschneidungen zu D-16.

Auch hier liegt vermutlich eine inkonsistent nachgepflegte Referenz vor.

Die genaue Ursache ist nicht belegt.

### 5.3 Falsche Zuordnung der README-Formatkopplung

**Fundstelle:** Abschnitt 8.3.4.

Du ordnest die vom Backup erzeugte und vom Restore wieder eingelesene README-Datei der Verdachtsgruppe D-20 zu.

D-20 behandelt die Verfügbarkeit und Benutzbarkeit von Werkzeugen.

Die Formatkopplung zwischen Backup und Restore wird in D-34 behandelt.

Die richtige Zuordnung ist daher D-34.

Fachlich ist dieser Zusammenhang besonders relevant, weil Schreiber und Leser dieselbe Formatdefinition besitzen müssen.

Eine falsche Zuordnung kann dazu führen, dass die gemeinsame Formatverantwortung nicht vollständig untersucht wird.

### 5.4 Verweis auf eine nicht vorhandene Verdachtsgruppe

**Fundstelle:** Abschnitt 8.4.1.

Du verweist hinsichtlich des teilweise widerlegten Befunds zu I-0176 auf D-06a.

Eine Verdachtsgruppe D-06a ist im gelieferten Bericht nicht vorhanden.

Der widerlegte Teilbefund wird tatsächlich in Abschnitt 8.5.2 unter M-21 beschrieben.

Hier liegt eine nicht auflösbare Referenz vor.

Vermutlich handelt es sich um eine frühere Gruppierung, die bei der abschließenden Berichtserstellung geändert wurde.

Ich erwarte, dass Befunde und ihre Belegverweise bei der weiteren Arbeit eindeutig nachvollziehbar bleiben.

### 5.5 Widersprüchliche Anzahl der WIZARD_INTROSPECT_MODE-Fundstellen

**Fundstelle:** Abschnitt 8.3.5.

Du schreibst, dass `WIZARD_INTROSPECT_MODE` an zwölf Stellen vorkommt.

Anschließend nennst du folgende Fundstellen:

195, 239, 665, 867, 10390, 10396, 10460, 10511, 10587, 10619, 10940, 10981, 11314.

Diese Aufzählung enthält dreizehn Fundstellen.

Damit stimmen Anzahl und Aufzählung nicht überein.

Aus dem Bericht allein lässt sich nicht entscheiden, ob die Anzahl zwölf falsch ist oder eine Fundstelle nicht in die Aufzählung gehört.

Die Ursache könnte eine nachträglich ergänzte Fundstelle sein, deren Gesamtzahl nicht aktualisiert wurde.

Das ist jedoch lediglich eine mögliche Erklärung.

### 5.6 Unvollständige Übernahme der Maintainer-Fragenliste

**Fundstelle:** Abschnitt 8.9.

Der Auftrag aus Punkt 8 verlangte die vollständige Übernahme der Maintainer-Fragenliste.

Du beschreibst deine Übernahme selbst als:

„Vollständiger Inhalt der Fragenliste, Version 21 (Artefakt maintainer_fragenliste), sinngemäß verdichtet.“

Eine sinngemäße Verdichtung ist nicht gleichbedeutend mit einer vollständigen Übernahme.

Insbesondere fehlen die vollständig dokumentierten ursprünglichen Ergebnisse der einzelnen Fragehürden.

Gerade diese Informationen sind relevant, um nachvollziehen zu können, weshalb eine Frage zunächst als unvermeidbar eingestuft und anschließend zurückgezogen wurde.

Die Zusammenfassung ermöglicht eine grundsätzliche Bewertung der Fragen, aber keine vollständige unabhängige Prüfung sämtlicher ursprünglicher Begründungen.

Damit wurde die entsprechende Berichtsanforderung nicht vollständig erfüllt.

Ich verlange hierfür keine erneute Berichtserstellung.

Ich erwarte allerdings zukünftig, dass ausdrücklich verlangte vollständige Inhalte nicht eigenständig verdichtet und anschließend als vollständig bezeichnet werden.

### 5.7 Verwechslung von Inventareinträgen und eigenständigen Ownern

**Fundstelle:** Abschnitt 8.10.

Du dokumentierst 461 fehlende Owner-Zuordnungen.

Als Aussage über eine vollständig leere Inventarspalte ist diese Angabe nachvollziehbar.

Sie darf jedoch nicht so verstanden werden, dass 461 eigenständige fachliche Owner benötigt werden.

Dein Inventar enthält Funktionen, verschachtelte Funktionen, Top-Level-Bereiche und extern gemeldete Befunde.

Mehrere dieser Einträge können dieselbe fachliche Fähigkeit betreffen.

Andere Einträge können mehrere Fähigkeiten berühren.

Ein externer Fehlerbefund ist ebenfalls nicht automatisch eine eigenständige fachliche Fähigkeit.

Ich möchte verhindern, dass du lediglich jedem Inventareintrag einen Owner zuordnest und die Anzahl ausgefüllter Tabellenfelder anschließend als Maßstab vollständiger Konsolidierung verwendest.

Die Zuordnung muss sich aus der tatsächlichen fachlichen Verantwortung ergeben.

Nicht aus der Notwendigkeit, eine Tabellenzelle auszufüllen.

### 5.8 Unzureichende Differenzierung zwischen statischem Befund und Laufzeitfehler

**Fundstelle:** Abschnitt 8.5.

Du beschreibst die meisten Befunde als statische Verdachtsfälle und verlangst grundsätzlich einen Ausführungsbeleg zur Bestätigung.

Die Trennung zwischen statischer Erkenntnis und tatsächlich beobachtetem Laufzeitverhalten ist richtig.

Allerdings müssen hier mehrere unterschiedliche Fragestellungen unterschieden werden:

- Existiert eine bestimmte Implementierung tatsächlich?
- Existiert eine funktionale Überschneidung?
- Wird dieselbe fachliche Regel mehrfach gepflegt?
- Ist ein bestimmter Kontrollfluss vorhanden?
- Ist ein fehlerhafter Pfad tatsächlich erreichbar?
- Besitzt dieser Pfad eine relevante Auswirkung?
- Ist diese Auswirkung unter realen Bedingungen reproduzierbar?
- Ist die tatsächliche Ursache nachgewiesen?

Eine doppelt implementierte Konfigurationsregel kann bereits im Quellcode erkennbar sein.

Dafür ist nicht zwangsläufig eine reale Lancache-Installation erforderlich.

Die konkrete Laufzeitauswirkung eines daraus möglicherweise entstehenden Fehlers ist hingegen getrennt zu untersuchen.

AG-CODE-011 verlangt außerdem ausdrücklich, nicht nachgewiesene Unabhängigkeit als Duplikation zu behandeln.

Diese Verpflichtung darf nicht dadurch relativiert werden, dass ein Laufzeitfehler noch nicht reproduziert wurde.

Gleichzeitig darf eine statische Auffälligkeit nicht ohne Nachweis ihrer Erreichbarkeit und materiellen Auswirkung als vollständig bestätigter Produktdefekt bezeichnet werden.

Beide Anforderungen sind gleichzeitig einzuhalten.

### 5.9 Unterschiedliche Angaben zum Aufwand der Werkzeugentwicklung

**Fundstellen:** Abschnitt 8.1.5 und Abschnitt 8.7.

In Abschnitt 8.1.5 beschreibst du ungefähr 21 Stunden Commit-Spanne für eigene Prüfwerkzeuge und damit verbundene Tätigkeiten.

In Abschnitt 8.7 nennst du ungefähr 24 Stunden Commit-Spanne.

Die Angaben sind nicht ohne weitere Erläuterung miteinander vergleichbar.

Deine detaillierte Zeittabelle enthält unter anderem:

- 15 Stunden und 34 Minuten für E-0047 bis E-0049.
- Drei Stunden und drei Minuten für die Bearbeitung und Gegenprüfung der callers-Spalte.
- Davon ungefähr 22 Minuten bis zur eigentlichen Befüllung.
- Fünf Stunden und 49 Minuten für weitere Werkzeugkorrekturen und Gates.

Je nachdem, welche Teile der callers-Untersuchung der Werkzeugentwicklung zugerechnet werden, können unterschiedliche Summen entstehen.

Dies könnte den Unterschied zwischen ungefähr 21 und ungefähr 24 Stunden erklären.

Der Bericht legt diese Abgrenzung jedoch nicht ausdrücklich dar.

Es handelt sich deshalb zunächst um eine nicht ausreichend erklärte Abweichung und nicht um einen Nachweis erfundener Arbeitszeiten.

Positiv ist, dass du Commit-Spannen ausdrücklich nicht als gemessene Nettoarbeitszeit ausgibst.

Diese Unterscheidung ist beizubehalten.

### 5.10 Falsche Anzahl werkzeugbezogener Maintainer-Fragen

**Fundstelle:** Abschnitt 8.1.5.

Du schreibst, dass sechs Maintainer-Fragen Regelwerk und Werkzeuge betrafen.

Als Fragen nennst du F-002 bis F-005 sowie F-007 bis F-009.

F-002 bis F-005 umfasst vier Fragen.

F-007 bis F-009 umfasst drei weitere Fragen.

Damit ergeben sich sieben und nicht sechs Fragen.

Deine spätere Bilanz, wonach lediglich zwei von neun Fragen tatsächliche Maintainer-Entscheidungen waren, entspricht ebenfalls sieben übrigen Fragen.

### 5.11 Falsche Referenz auf eine Mängelklasse

**Fundstelle:** Verdachtsgruppe D-02.

Du beschreibst, dass Werte aus `.env.local` in `.env` übernommen werden können, und verweist auf M-05.

M-05 behandelt jedoch die Exitstatus-Verarbeitung in Bedingungs- und Ersetzungskontexten.

Die Übernahme von Override-Werten in eine Basiskonfiguration betrifft zunächst die fachliche Konfigurations- und Prioritätssemantik.

Abhängig vom beabsichtigten Vertrag könnte sie außerdem mit M-02 oder anderen Konfigurationsmängeln zusammenhängen.

Der konkrete Verweis auf M-05 erklärt diese Problematik nicht.

### 5.12 Unvollständige Zuordnung zwischen Verdachtsnotizen und Gruppen

**Fundstellen:** Abschnitte 8.4.2 und 8.4.3.

Du erklärst, dass alle Inventar-IDs mit relevanten Duplikat-, Kopie-, Owner- oder Überlappungshinweisen mindestens einer Verdachtsgruppe zugeordnet wurden.

Innerhalb der Tabelle bestehen jedoch Auffälligkeiten.

Beispielsweise wird I-0404 in D-38 ausdrücklich im Zusammenhang mit der JSON-Erzeugung genannt.

In der anschließenden Zuordnungstabelle ist I-0404 nicht entsprechend aufgeführt.

Das ist zumindest eine Inkonsistenz zwischen der Gruppendarstellung und ihrer Zuordnungstabelle.

Außerdem enthält I-0083 einen ausdrücklichen Hinweis auf einen zweimal vorhandenen Confirm-oder-Die-Block.

Die zugeordnete Gruppe D-27 behandelt diesen konkreten Zusammenhang nicht ausdrücklich.

Damit ist zwar eine Gruppenzuordnung vorhanden, die vollständige Behandlung des konkreten Verdachts lässt sich daraus aber nicht ableiten.

Eine Inventar-ID einer Gruppe zuzuordnen, beweist nicht automatisch, dass sämtliche in dieser Inventarzeile dokumentierten Auffälligkeiten durch die Gruppe abgedeckt werden.

### 5.13 Einzelne Produktauffälligkeiten verschwinden in Sammelklassen

**Fundstelle:** Abschnitt 8.5.2 in Verbindung mit Anhang A.

Mehrere konkrete Auffälligkeiten werden nicht ausreichend deutlich in den Mängelklassen wiedergegeben.

Beispielsweise:

- I-0052 beschreibt eine mögliche Paketinstallation während einer DNS-Prüfung.
- I-0204 beschreibt eine mögliche Überlagerung von Konfigurationswerten durch gleichnamige interne Shell-Variablen.
- I-0213 beschreibt lokal gelöschte Konfigurationsschlüssel, die durch einen späteren Checkout zurückkehren können.
- I-0363 beschreibt möglicherweise verlorene Konvergenzzustände nach einer Prozessübergabe.
- I-0442 beschreibt einen nicht vollständig zurückgesetzten SOT-bezogenen Cache beim Wechsel von `SCRIPT_DIR`.

Diese Sachverhalte sind im Anhang vorhanden.

Ihre konkrete fachliche Bedeutung ist jedoch nicht immer ausreichend in der zusammengefassten Mängelklassifikation erkennbar.

Insbesondere I-0363 darf nicht allein aufgrund seiner Zuordnung zu M-20 als gewöhnliche Auffälligkeit geringer oder mittlerer Bedeutung behandelt werden.

Die exportierten Konvergenzvariablen werden in derselben Skriptversion beim erneuten Einlesen tatsächlich auf null initialisiert.

Welche Auswirkungen dies auf die Wiederaufnahme eines Updates und die Wiederherstellung des Konvergenzzustands besitzt, muss fachlich untersucht werden.

Eine Sammelklasse ersetzt diese Untersuchung nicht.

### 5.14 Unzutreffende Beschreibung des Locking-Verhaltens

**Fundstellen:** D-04, M-10 und I-0419.

Du schreibst, dass `apply_env_change_gated` Konfigurationswerte ohne Lock schreibt.

Die Quellcodegegenprüfung zeigt jedoch folgende vorhandene Aufrufstruktur:

`apply_env_change_gated`

→ `set_env_key`

→ `set_env_assignment`

→ `append_env_line` beziehungsweise `rewrite_env_key`

→ `with_env_lock`

Damit finden die eigentlichen einzelnen Schreiboperationen bereits unter Verwendung des vorhandenen Locking-Mechanismus statt.

Das eigentliche Problem liegt an anderer Stelle:

- Die Entscheidung, ob eine Zuweisung bereits existiert, erfolgt vor dem Erwerb der Sperre.
- Zwischen Existenzprüfung und Schreiboperation kann ein anderer Prozess die Konfiguration verändern.
- Zusammengehörige Änderungen werden einzeln statt unter einer gemeinsamen Sperre durchgeführt.
- Snapshot, Prüfung und zusammengehörige Mutation besitzen nicht zwangsläufig einen gemeinsamen atomaren Vertrag.

Die Aussage, dass überhaupt kein Lock verwendet wird, beschreibt die tatsächliche Aufrufkette daher nicht vollständig.

Die Unterscheidung ist wichtig, weil eine unzutreffende Ursachenbeschreibung zu einer weiteren Locking-Implementierung führen könnte.

Der vorhandene Owner `with_env_lock` ist stattdessen in die Untersuchung einzubeziehen.

### 5.15 Nicht ausreichend eingegrenzte Aussage über unbenutzten Code

**Fundstelle:** Abschnitt 8.4.4.

Du bezeichnest `is_valid_ipv6` als statisch bestätigt unbenutzten Code.

Gleichzeitig beschreibst du, dass der Rust-Monolith bei Teilen deiner Suche ausgenommen wurde.

Die Aussagekraft dieser Feststellung ist dadurch auf den tatsächlich untersuchten Bereich begrenzt.

Dass innerhalb der bislang untersuchten Aufrufmechanismen kein Aufrufer gefunden wurde, ist eine zulässige Erkenntnis.

Die vollständige repositoryweite Abwesenheit sämtlicher Verbraucher ist damit jedoch noch nicht nachgewiesen.

Auch die Entscheidung zwischen Entfernung und Wiederverwendung ist noch offen.

Ich möchte verhindern, dass ein zunächst nicht gefundener Aufrufer automatisch zur Entfernung einer vorhandenen fachlichen Fähigkeit führt, bevor ihre vollständige Ownership untersucht wurde.

### 5.16 Unzureichende Aussage zur Verhaltensgleichheit mechanischer Änderungen

**Fundstelle:** Abschnitt 8.6, SC2250.

Du beschreibst die Korrektur der Variablenschreibweise als mechanisch mögliche Änderung und nennst `bash -n` als Bestandteil des Gleichheitsnachweises.

`bash -n` prüft die syntaktische Gültigkeit.

Es beweist keine vollständige Verhaltensgleichheit.

Mechanische Korrekturen müssen weiterhin im tatsächlichen Kontext bewertet werden.

Darüber hinaus schließt AG-CODE-011 ausdrücklich keine Repositoryänderungen aufgrund ihrer vermeintlich geringen Größe oder ihres kosmetischen Charakters aus.

Die vorgeschriebene Anwendung der Regel bleibt auch für mechanische Korrekturen bestehen.

### 5.17 Anzahl der ShellCheck-Befunde ist nicht identisch mit der Anzahl notwendiger Verhaltensänderungen

**Fundstelle:** Abschnitt 8.10.

Du beschreibst, dass die SC2310-Korrektur das Fehlerverhalten von 995 Zeilen verändert.

Die Anzahl der betroffenen Fundstellen beweist jedoch nicht, dass an sämtlichen dieser Zeilen eine fachliche Verhaltensänderung erforderlich ist.

Mehrere Befunde können dieselbe zugrunde liegende Ursache besitzen.

Eine korrigierte gemeinsame Fehlerbehandlung kann zahlreiche Befunde gleichzeitig beheben.

Andere Befunde können auf bereits ausdrücklich behandelte Rückgabewerte hinweisen, deren Implementierungsform dennoch korrigiert werden muss.

Die Anzahl der ShellCheck-Befunde darf nicht ungeprüft mit der Anzahl eigenständiger Root Causes oder notwendiger Produktänderungen gleichgesetzt werden.

### 5.18 SC2154 und Variableninitialisierung

**Fundstelle:** Abschnitt 8.6, SC2154.

Du beschreibst die dynamische Initialisierung von `SECONDARY_REGISTRATION_TOKEN` über `printf -v`.

Als mögliche Korrektur nennst du unter anderem `${…:?}`.

Eine solche Expansion erzwingt jedoch zunächst die Existenz beziehungsweise einen nicht leeren Wert zur Laufzeit.

Sie beweist nicht, dass die fachlich richtige Initialisierung durchgeführt wurde.

Außerdem kann diese Änderung das bisherige Verhalten für fehlende oder leere Werte verändern.

Zu untersuchen ist deshalb die tatsächliche Ownership der Variableninitialisierung:

- Woher stammt der Schlüssel?
- Unter welchen Bedingungen wird er initialisiert?
- Ist seine Initialisierung für alle relevanten Betriebsarten verpflichtend?
- Welcher vorhandene Mechanismus besitzt diese Verantwortung?
- Welche anderen Secret-Variablen werden nach derselben Regel initialisiert?
- Weshalb unterscheidet sich dieser Schlüssel von den übrigen?

Ich erwarte eine ursachenbezogene Korrektur und nicht lediglich eine Schreibweise, durch welche ShellCheck die Variable anschließend akzeptiert.

### 5.19 SC2292 und Bootstrap-Kompatibilität

**Fundstelle:** Abschnitt 8.6, SC2292.

Du beschreibst `[[ ]]` unter `sh` allgemein als Syntaxfehler.

Diese Aussage ist für die unterschiedlichen möglichen `sh`-Implementierungen zu pauschal.

Entscheidend ist nicht die allgemeine Bezeichnung des Fehlers, sondern das tatsächliche Verhalten unter den unterstützten Bootstrap-Shells.

Die Bootstrap-Kompatibilität muss erhalten bleiben.

Eine Änderung darf nicht allein deshalb erfolgen, weil ShellCheck eine bevorzugte Bash-Schreibweise erwartet.

Vor der Korrektur sind der tatsächliche Bootstrap-Vertrag, die vorhandenen nativen Möglichkeiten und die Verhaltensgleichheit zu untersuchen.

### 5.20 Übertragungsfehler in einzelnen Berichtstabellen

In der mir vorliegenden Copy-and-paste-Fassung sind unter anderem folgende Tabellenzeilen teilweise beschädigt:

- D-27.
- M-20.
- Die Beschreibung von SC2310.
- Einzelne Befehlsformen innerhalb von D-38.

An diesen Stellen sind Tabellenspalten, Codebestandteile oder Trennzeichen nicht mehr eindeutig zugeordnet.

Ich kann anhand der vorliegenden Fassung nicht feststellen, ob diese Beschädigungen bereits im ursprünglichen Artefakt enthalten waren oder erst beim Kopieren entstanden sind.

Ich werte diese Punkte daher nicht als nachgewiesene Fehler deiner ursprünglichen Berichtserstellung.

Sie sind lediglich bei der Interpretation der gelieferten Fassung zu berücksichtigen.

### 5.21 Bedeutung dieser Berichtsauffälligkeiten

Die genannten Auffälligkeiten besitzen unterschiedliche Tragweite.

Ein falscher Gruppenverweis ist nicht mit einem nachgewiesenen Produktfehler gleichzusetzen.

Eine fehlerhafte Ursachenbeschreibung kann hingegen unmittelbare Auswirkungen auf die spätere Implementierung besitzen.

Die gemeinsame Problematik besteht darin, dass Dokumentation, Zuordnung, tatsächliches Verhalten und fachliche Schlussfolgerung konsistent bleiben müssen.

Ich möchte insbesondere verhindern, dass du mechanisch erzeugte oder manuell gebildete Klassifikationen anschließend als eigenständige fachliche Wahrheit behandelst.

Die tatsächliche Implementierung und ihre nachgewiesenen Verträge sind weiterhin maßgeblich.

## 6. Klarstellung zu F-006 und dem ShellCheck-Qualitätsmaßstab

F-006 wurde bereits beantwortet.

Ich habe den verschärften ShellCheck-Maßstab mit „Ack, machen wir erstmal so“ freigegeben.

Es besteht daher keine erneute offene Maintainer-Entscheidung darüber, welchen ShellCheck-Maßstab du auf die überarbeitete setup.sh anwenden sollst.

Die dokumentierte Ausgangslage lautet:

| Kennung | Anzahl |
|---|---:|
| SC2250 | 4.603 |
| SC2310 | 1.099 |
| SC2312 | 103 |
| SC2249 | 23 |
| SC2292 | 1 |
| SC2154 | 1 |
| Gesamt | 5.830 |

Diese Zahlen wurden unabhängig von deinem Entwicklungsbericht durch einen weiteren Live-Lauf bestätigt.

Die verwendete ShellCheck-Version ist 0.11.0.

Der freigegebene Prüfmaßstab lautet:

`shellcheck --norc -x --enable=all --severity=style`

Ziel sind null Befunde ohne Unterdrückung.

Dabei ist zwischen zwei unterschiedlichen Sachverhalten zu unterscheiden.

### 6.1 Produktkorrektur

Die Untersuchung und ursachenbezogene Behebung der ShellCheck-Befunde der setup.sh ist Bestandteil des bestehenden Entwicklungsauftrags.

Sie benötigt keine erneute grundsätzliche Entscheidung über den Qualitätsmaßstab.

Die vorhandenen Freigabegrenzen für tatsächliche Produktänderungen bleiben selbstverständlich bestehen.

### 6.2 Änderung des Regelwerks und der CI

Die ursprüngliche F-006-Freigabe betraf ebenfalls den vorgeschlagenen verschärften Regelwortlaut.

Die spätere Übernahme in AGENTS.md beziehungsweise die CI ist ein davon zu unterscheidender Sachverhalt.

Ich habe bereits klargestellt, dass du diese Diskussion nicht weiter zulasten der eigentlichen setup.sh-Untersuchung führen sollst.

Aus dem noch ausstehenden Repositoryeintrag darf kein künstlicher Blocker für den aktuellen Entwicklungsauftrag abgeleitet werden.

Die setup.sh ist der Gegenstand dieses Entwicklungsauftrags.

Die Änderung von AGENTS.md und der CI ist nicht eigenmächtig in diesen Auftrag einzubeziehen.

### 6.3 Keine isolierte Entwicklung neuer Fehlerbehandlungsmechanismen

Die 5.830 Befunde dürfen nicht dazu führen, dass du vor Abschluss der Owner-Untersuchung zahlreiche neue Funktionen zur Fehlerbehandlung, Validierung oder Datenverarbeitung entwickelst.

Insbesondere SC2310 und SC2312 müssen im Zusammenhang mit den vorhandenen Fehler- und Rückgabeverträgen betrachtet werden.

Die notwendige Fehlerbehebung ist mit der AG-CODE-011-Konsolidierung abzustimmen.

Das Ziel ist die Behebung der tatsächlichen Ursachen.

Nicht das mechanische Verschwinden einzelner Meldungen durch zusätzliche redundante Implementierungen.

## 7. Verbindliche Dateigrenze des Entwicklungsauftrags

Ich stelle ausdrücklich klar, dass die setup.sh weiterhin die Produktdateigrenze dieses Entwicklungsauftrags darstellt.

Die vollständige repositoryweite Untersuchung nach AG-CODE-011 bleibt davon unberührt.

| Bereich | Untersuchung | Produktänderung |
|---|---|---|
| setup.sh | Vollständig erforderlich | Nach vorgesehener Freigabe |
| Rust-Monolith | Soweit für Ownership erforderlich | Nicht freigegeben |
| Docker Compose | Soweit für Ownership erforderlich | Nicht freigegeben |
| SOT | Soweit für Ownership erforderlich | Nicht freigegeben |
| CI | Soweit für Ownership erforderlich | Nicht freigegeben |
| Weitere Produktdateien | Soweit für Ownership erforderlich | Nicht freigegeben |
| Dokumentation | Soweit für fachliche Verträge erforderlich | Nicht eigenmächtig |
| AGENTS.md | Vollständige Regelanwendung | Nicht Bestandteil der Produktüberarbeitung |

Die Dateigrenze stellt keine Suchgrenze dar.

Sie stellt keine Ausnahme von AG-CODE-011 dar.

Sie stellt keine Rechtfertigung für die erneute Implementierung bereits vorhandener Funktionalität dar.

Insbesondere bedeutet die bisherige Vorgabe, dass der Rust-Monolith-Auftrag tabu ist, nicht, dass du relevante Rust-Implementierungen von der lesenden Ownership-Untersuchung ausnehmen darfst.

Sie bedeutet, dass du diesen Entwicklungsauftrag nicht eigenmächtig veränderst oder übernimmst.

### 7.1 Vorhandener Owner außerhalb der setup.sh

Solltest du feststellen, dass eine fachliche Fähigkeit bereits außerhalb der setup.sh kanonisch bereitgestellt wird, ist zunächst vollständig zu untersuchen, ob diese Fähigkeit innerhalb der setup.sh wiederverwendet werden kann.

Dabei sind vorhandene Schnittstellen, native Fähigkeiten, bereits vorhandene Aufrufmechanismen und bestehende Ausführungsverträge zu berücksichtigen.

Ein außerhalb der setup.sh vorhandener Owner darf nicht allein wegen der Dateigrenze erneut in Bash implementiert werden.

### 7.2 Tatsächlich unvermeidbare externe Änderung

Ich gehe derzeit nicht davon aus, dass für die Konsolidierung zwangsläufig weitere Produktdateien geändert werden müssen.

Solltest du nach vollständiger Untersuchung dennoch zu diesem Ergebnis kommen, bin ich grundsätzlich bereit, eine tatsächlich notwendige Maintainer-Entscheidung zu treffen.

Hierfür musst du allerdings zuvor nachweisen:

1. Welche konkrete Fähigkeit betroffen ist.
2. Welche vorhandenen Implementierungen untersucht wurden.
3. Welcher kanonische Owner außerhalb der setup.sh liegt.
4. Weshalb vorhandene Schnittstellen nicht ausreichen.
5. Weshalb eine Erweiterung ausschließlich innerhalb der setup.sh nicht möglich oder nicht regelkonform wäre.
6. Welche nativen Fähigkeiten geprüft wurden.
7. Welche alternativen Lösungswege untersucht wurden.
8. Weshalb sämtliche zulässigen Alternativen ausscheiden.
9. Welche konkrete zusätzliche Produktdatei geändert werden müsste.
10. Welche minimale Änderung dort tatsächlich erforderlich wäre.
11. Welche Auswirkungen diese Änderung auf andere Entwicklungsaufträge und Produktbestandteile hätte.

Eine solche Rückfrage wird ausschließlich dann zugelassen, wenn zusätzlich sämtliche elf verbindlichen Fragehürden tatsächlich bestanden wurden.

Die bloße Feststellung eines Owners außerhalb der setup.sh rechtfertigt noch keine Erweiterung des Entwicklungsauftrags.

Die bloße technische Zweckmäßigkeit einer externen Änderung rechtfertigt ebenfalls keine Erweiterung.

Bis zur ausdrücklichen Freigabe bleibt die Dateigrenze bestehen.

## 8. Grundlegende Klarstellung zur Anwendung der elf verbindlichen Fragehürden

Bei der Untersuchung deiner bisherigen Maintainer-Fragen ist mir ein grundlegendes methodisches Problem aufgefallen.

Ich habe den Eindruck, dass du die elf Fragehürden teilweise als Checkliste verwendest, mit der eine bereits formulierte Rückfrage nachträglich legitimiert werden soll.

Das ist nicht ihr Zweck.

Die elf Fragehürden sollen nicht nachweisen, dass du Informationen zu einer Rückfrage zusammengetragen hast.

Sie sollen dich dazu zwingen, die Rückfrage kritisch zu widerlegen.

Sie sollen verhindern, dass Fragen an mich weitergegeben werden, die du durch eigenständiges Reasoning, Recherche, vorhandene Dokumentation, technische Untersuchung oder bereits bestehende Entscheidungen selbst beantworten kannst.

Die Fragehürden sind daher als aufeinanderfolgende, verbindliche Zugangshürden zu verstehen.

Nicht als Formular.

Nicht als Dokumentationspflicht allein.

Nicht als Liste, hinter deren Punkten pauschal „bestanden“ eingetragen werden kann.

Nicht als Möglichkeit, eine bereits gewünschte Rückfrage mit zusätzlichen Informationen zu versehen.

### 8.1 Grundannahme

Die Grundannahme lautet:

**Die Rückfrage ist zunächst nicht zugelassen.**

Du musst aktiv versuchen, nachzuweisen, dass die Rückfrage nicht erforderlich ist.

Die Untersuchung einer Rückfrage beginnt deshalb nicht mit der Frage:

„Wie kann ich nachweisen, dass ich den Maintainer fragen muss?“

Sie beginnt mit der Frage:

„Welche bereits vorhandene Information, Entscheidung, technische Fähigkeit oder eigenständig ermittelbare Erkenntnis macht diese Rückfrage überflüssig?“

Das ist eine grundlegend andere Herangehensweise.

### 8.2 Die elf Hürden sind eine Treppe

Du befindest dich zunächst am unteren Ende einer Treppe.

Der Maintainer befindet sich am oberen Ende.

Jede der elf Hürden stellt eine tatsächlich zu überwindende Stufe dar.

Du darfst die nächste Stufe erst betreten, wenn die vorherige Stufe nachweislich bestanden wurde.

Du darfst keine Stufe überspringen.

Du darfst keine nicht bestandene Stufe nachträglich als bestanden deklarieren.

Du darfst fehlende Kenntnisse nicht mit bestandenen Prüfungen gleichsetzen.

Du darfst vorhandene Unsicherheit nicht als Beweis für die Notwendigkeit einer Maintainer-Entscheidung verwenden.

Du darfst dich nicht dadurch an die Spitze der Treppe versetzen, dass du sämtliche Stufen in einer Tabelle mit „bestanden“ markierst.

Wenn bereits auf Stufe 2 eine dokumentierte Entscheidung gefunden wird, endet die Rückfrage dort.

Wenn auf Stufe 5 eine native Fähigkeit gefunden wird, durch welche die Frage technisch gelöst werden kann, endet die Rückfrage dort.

Wenn auf Stufe 7 eine eindeutig geeignete und bereits zulässige Lösung ermittelt wird, endet die Rückfrage dort.

Wenn sich auf Stufe 9 herausstellt, dass die Entscheidung in deiner technischen Verantwortung liegt, endet die Rückfrage dort.

Erst wenn du alle elf Stufen tatsächlich überwunden hast, darf die Rückfrage den Maintainer erreichen.

### 8.3 Jede Hürde ist als Negativprüfung anzuwenden

Die bereits bestehenden elf Fragehürden bleiben vollständig erhalten.

Ihre nachfolgende Konkretisierung beschreibt, wie sie tatsächlich anzuwenden sind.

| Nr. | Hürde | Verpflichtende Negativprüfung | Hürde nicht bestanden, wenn |
|---:|---|---|---|
| 1 | Spezifikation | Versuche, die Rückfrage aus dem vollständigen Entwicklungsauftrag und allen zugehörigen Unterlagen selbst zu beantworten. | Die Antwort bereits dokumentiert ist oder relevante Teile noch nicht untersucht wurden. |
| 2 | Entscheidungen | Versuche, eine bereits vorhandene Entscheidung, Freigabe, Einschränkung oder ein DISACK zu finden, welche die Frage überflüssig machen. | Eine passende Entscheidung existiert oder noch nicht vollständig berücksichtigt wurde. |
| 3 | Bestand | Versuche, die notwendige Lösung durch Untersuchung der vorhandenen Implementierung und ihrer tatsächlichen Verträge zu ermitteln. | Die bestehende Implementierung die Frage beantwortet oder noch nicht vollständig verstanden wurde. |
| 4 | AG-CODE-011 | Versuche, einen vorhandenen kanonischen Owner zu finden, wiederzuverwenden oder zu erweitern. | Die vorgeschriebene Untersuchung unvollständig ist oder ein geeigneter vorhandener Owner die Rückfrage überflüssig macht. |
| 5 | Native Fähigkeiten | Versuche, die Fragestellung durch vorhandene native Fähigkeiten zu lösen. | Eine geeignete native Fähigkeit existiert oder ihre Eignung noch nicht untersucht wurde. |
| 6 | Technische Recherche | Versuche, die Frage anhand verbindlicher Originaldokumentation, Spezifikationen und tatsächlicher Implementierungen selbst zu beantworten. | Die Antwort technisch ermittelbar ist oder die notwendigen Quellen noch nicht vollständig untersucht wurden. |
| 7 | Lösungsalternativen | Versuche, mindestens einen technisch geeigneten, regelkonformen und bereits zulässigen Lösungsweg zu finden. | Eine solche Lösung die Entscheidung überflüssig macht oder die Alternativen noch nicht ausreichend untersucht wurden. |
| 8 | Verifikation | Versuche, deine Annahmen über die vermeintliche Notwendigkeit der Rückfrage zu widerlegen. | Die Notwendigkeit lediglich auf Annahmen, nicht geprüften Behauptungen oder unzureichenden Nachweisen beruht. |
| 9 | Entscheidungszuständigkeit | Versuche nachzuweisen, dass die Entscheidung innerhalb deiner technischen Verantwortung liegt. | Es sich um eine eigenständig zu lösende technische Fragestellung handelt oder die Maintainer-Zuständigkeit nicht nachgewiesen wurde. |
| 10 | Unvermeidbarkeit | Versuche abschließend, jede verbleibende Möglichkeit einer eigenständigen Lösung zu finden. | Eine zulässige eigenständige Lösung existiert oder nicht ausreichend ausgeschlossen wurde. |
| 11 | Maintainer ist keine FAQ-Datenbank | Hinterfrage kritisch, ob du mir die Rückfrage ausschließlich deshalb stellen möchtest, weil eine weitere eigene Untersuchung aufwendig, unbequem oder schwierig wäre. | Auch nur eine vorherige Hürde nicht nachweislich bestanden wurde oder die Frage technische Arbeit an den Maintainer verlagert. |

### 8.4 Informationen gesammelt bedeutet nicht Hürde bestanden

Ich möchte ausdrücklich zwischen folgenden Aussagen unterscheiden:

„Ich habe die Spezifikation gelesen.“

„Ich habe die Frage anhand der Spezifikation untersucht und nachgewiesen, dass sie dort nicht beantwortet wird.“

Die erste Aussage dokumentiert eine Tätigkeit.

Die zweite Aussage beschreibt das notwendige Untersuchungsergebnis.

Entsprechendes gilt für sämtliche anderen Hürden.

Beispiele:

| Unzureichender Nachweis | Tatsächlich notwendiger Nachweis |
|---|---|
| AGENTS.md gelesen | Nachgewiesen, weshalb die bestehenden Regeln die Fragestellung nicht bereits beantworten |
| Repository durchsucht | Nachgewiesen, welche fachlichen Fähigkeiten gesucht wurden und weshalb kein vorhandener Owner die Frage löst |
| Native Fähigkeiten geprüft | Nachgewiesen, welche Fähigkeiten existieren und weshalb sie den konkreten Sachverhalt nicht ausreichend lösen |
| Alternativen betrachtet | Nachgewiesen, weshalb die bereits zulässigen Alternativen fachlich ausscheiden |
| Dokumentation gelesen | Nachgewiesen, weshalb die Originaldokumentation keine technisch eindeutige Antwort ermöglicht |
| Maintainer-Zuständigkeit geprüft | Nachgewiesen, welche konkrete Produktentscheidung tatsächlich dem Maintainer vorbehalten ist |
| Alle Hürden bestanden | Einzelner belastbarer Nachweis für jede tatsächlich überwundene Hürde |

Die Hürden verlangen Ergebnisse.

Nicht lediglich Tätigkeitsnachweise.

### 8.5 Eine unbekannte Antwort ist keine offene Maintainer-Entscheidung

Wenn dir eine Information fehlt, musst du zunächst ermitteln, weshalb sie dir fehlt.

Mögliche Ursachen sind:

- Du hast den Entwicklungsauftrag nicht vollständig berücksichtigt.
- Du hast eine frühere Entscheidung nicht wiedergefunden.
- Du hast die vorhandene Implementierung nicht ausreichend untersucht.
- Du hast eine native Fähigkeit nicht berücksichtigt.
- Du hast eine Originaldokumentation nicht gelesen.
- Du hast den tatsächlichen Fehler nicht reproduziert.
- Du hast die Root Cause nicht ermittelt.
- Du hast eine eigene Annahme nicht hinterfragt.
- Du hast die technischen Alternativen nicht vollständig untersucht.
- Du hast eine selbst eingeführte Einschränkung mit einer verbindlichen Maintainer-Vorgabe verwechselt.

Keine dieser Ursachen begründet automatisch eine Maintainer-Entscheidung.

Deine fehlende Kenntnis einer bereits vorhandenen Information ist keine offene Projektentscheidung.

### 8.6 Keine selbst erzeugten Blocker

Die bisherigen Fragen F-008 und F-009 verdeutlichen diese Problematik.

Bei F-008 hast du eine Ausnahme für Befunde in eigenen Prüfproben in Betracht gezogen.

Dein späterer Bericht stellt fest, dass die betreffenden Proben unter anderem Formen untersuchten, die in der setup.sh nicht vorkommen.

Das bedeutet nicht automatisch, dass jede abstrahierte technische Probe unzulässig ist.

Es bedeutet jedoch, dass ihre tatsächliche fachliche Relevanz zunächst hätte nachgewiesen werden müssen.

Bevor du eine Ausnahmegenehmigung von mir verlangst, musst du untersuchen, weshalb das betreffende interne Arbeitsmittel überhaupt notwendig ist und ob der zugrunde liegende Sachverhalt mit einer einfacheren, bereits geeigneten Methode untersucht werden kann.

Bei F-009 hast du eine Entscheidung über die Korrektur deines eigenen Prüfskripts verlangt.

Später hast du festgestellt, dass die angenommene Freigabepflicht aus einer selbst eingeführten Arbeitsregel stammte.

Die technische Ursache und der notwendige Korrekturweg waren eigenständig bestimmbar.

In beiden Fällen wurde die Rückfrage zunächst über die eigenen Fragehürden legitimiert, obwohl nachträglich festgestellt wurde, dass die Maintainer-Zuständigkeit nicht gegeben war.

Genau dieses Verhalten soll die verbindliche Negativprüfung verhindern.

### 8.7 Verbindliche Zustände einer Fragehürde

Für jede Hürde ist fachlich zwischen folgenden Zuständen zu unterscheiden:

| Zustand | Bedeutung | Konsequenz |
|---|---|---|
| Nicht untersucht | Die notwendige Untersuchung wurde noch nicht durchgeführt. | Keine Rückfrage zulässig |
| Unvollständig untersucht | Teile der notwendigen Untersuchung fehlen. | Keine Rückfrage zulässig |
| Widerlegt | Die Hürde zeigt, dass die Rückfrage nicht erforderlich ist. | Rückfrage entfällt |
| Unbelegt | Das behauptete Ergebnis besitzt keinen ausreichenden Nachweis. | Keine Rückfrage zulässig |
| Bestanden | Die Untersuchung hat nachweislich ergeben, dass die Rückfrage an dieser Hürde nicht eigenständig aufgelöst werden kann. | Nächste Hürde untersuchen |

Diese Zustände sind keine Aufforderung, ein neues Verwaltungssystem oder eine zusätzliche Prüfsoftware zu entwickeln.

Sie verdeutlichen lediglich, dass ausschließlich eine tatsächlich bestandene Hürde den Übergang zur nächsten Hürde erlaubt.

Ein unbekanntes Ergebnis ist nicht bestanden.

Ein unvollständiges Ergebnis ist nicht bestanden.

Ein lediglich behauptetes Ergebnis ist nicht bestanden.

Ein nicht ausreichend untersuchter Sachverhalt ist nicht bestanden.

### 8.8 Die Hürden dürfen nicht durch eigene Behauptungen legitimiert werden

Eine von dir selbst angelegte Datei, in der du behauptest, eine Hürde bestanden zu haben, ist kein ausreichender Nachweis dafür, dass diese Hürde tatsächlich bestanden wurde.

Eine Inventarzeile, eine Statusmeldung oder eine selbst formulierte Begründung ist nur dann belastbar, wenn sie auf den tatsächlich untersuchten fachlichen Sachverhalten beruht.

Es genügt nicht, eine Behauptung in mehreren Dateien zu wiederholen.

Es genügt nicht, dieselbe Annahme in eine andere Darstellungsform zu übertragen.

Es genügt nicht, durch ein eigenes Prüfskript bestätigen zu lassen, dass alle vorgesehenen Felder ausgefüllt wurden.

Es genügt nicht, dass ein Advisor die formale Vollständigkeit einer Fragenliste bestätigt.

Der Nachweis muss die tatsächliche fachliche Notwendigkeit der Maintainer-Entscheidung belegen.

### 8.9 Konsequenz einer nicht bestandenen Hürde

Sobald eine Hürde nicht bestanden wurde, darf die Rückfrage nicht an den Maintainer weitergegeben werden.

Abhängig vom tatsächlichen Ergebnis ist entweder:

- Die vorhandene Antwort anzuwenden.
- Die bestehende Entscheidung zu berücksichtigen.
- Die technische Untersuchung eigenständig fortzuführen.
- Eine vorhandene Implementierung wiederzuverwenden.
- Eine vorhandene native Fähigkeit zu verwenden.
- Eine bereits zulässige Lösung umzusetzen.
- Eine unbegründete Annahme zu korrigieren.
- Eine selbst eingeführte Einschränkung zu verwerfen.
- Die Rückfrage vollständig zurückzuziehen.

Die übrigen Hürden müssen nicht künstlich durchlaufen werden, wenn bereits eine frühere Hürde die Rückfrage aufgelöst hat.

Es geht nicht darum, für jede ursprünglich erwogene Rückfrage elf Prüfberichte zu produzieren.

Es geht darum, unnötige Rückfragen möglichst früh zu verhindern.

### 8.10 Tatsächlich notwendige Eskalationen bleiben verpflichtend

Die Anwendung der elf Fragehürden hebt keine verbindliche Eskalationspflicht auf.

AG-CODE-011 enthält ausdrücklich folgende Vorgabe:

> Uncertainty about reuse, independence, duplication, consolidation, or ownership MUST stop affected work and MUST be escalated to the repository owner; work remains stopped until a written decision is recorded in the applicable commit.

Diese Pflicht bleibt vollständig bestehen.

Ebenso bleiben bestehende Freigabegrenzen und notwendige Maintainer-Entscheidungen unberührt.

Die Negativprüfung soll verhindern, dass eine lediglich unvollständige technische Untersuchung als unvermeidbare Maintainer-Entscheidung dargestellt wird.

Sie darf nicht dazu verwendet werden, tatsächlich bestehende, verbindlich zu eskalierende Unsicherheiten zu verschweigen oder eigenmächtig zu entscheiden.

Betroffene Arbeiten bleiben entsprechend den geltenden Regeln gestoppt.

Davon unabhängige und bereits freigegebene Untersuchungen und Arbeiten sind eigenständig fortzuführen.

### 8.11 Übernahme in das bestehende Fragenartefakt

Tatsächlich unvermeidbare Rückfragen sind weiterhin gesammelt im bestehenden Markdown-Artefakt `maintainer_fragenliste` abzulegen.

Die bestehenden sieben Anforderungen an den Inhalt einer unvermeidbaren Rückfrage bleiben erhalten.

Die Ergebnisse der elf Hürden müssen dabei die tatsächliche Untersuchung wiedergeben.

Keine pauschalen Bestätigungen.

Keine bloße Wiederholung der Fragestellung.

Keine nachträgliche Rechtfertigung einer bereits formulierten Frage.

Keine selbst erzeugten Blocker.

Keine Delegation technisch bestimmbarer Entscheidungen an den Maintainer.

Ich erwarte eigenständiges Reasoning und technische Entscheidungsfindung.

Der Maintainer ist keine FAQ-Datenbank.

Der Maintainer ist kein Ersatz für Originaldokumentation.

Der Maintainer ist kein Ersatz für eine vollständige Repositoryuntersuchung.

Der Maintainer ist kein Ersatz für das Verständnis der vorhandenen Implementierung.

Der Maintainer ist kein Ersatz für die Ermittlung einer Root Cause.

Der Maintainer ist kein Ersatz für die Untersuchung vorhandener nativer Fähigkeiten.

**Der Maintainer entscheidet über das Produkt. Der Entwicklungsagent löst die technischen Aufgaben.**

## 9. Maßstab für die weitere Fortschrittsbewertung

Ich möchte die weitere Entwicklung nicht mehr hauptsächlich anhand der Anzahl vorhandener Inventareinträge, Prüfskripte, Scratch-Commits oder Advisor-Runden bewerten.

Diese Informationen können zur Nachvollziehbarkeit beitragen.

Sie sind jedoch keine eigenständigen Entwicklungsziele.

Für mich sind insbesondere folgende tatsächliche Ergebnisse relevant:

| Gegenstand | Erwartetes Ergebnis |
|---|---|
| Fachliche Fähigkeiten | Vollständig verstanden und nachvollziehbar abgegrenzt |
| Verwandte Implementierungen | Vollständig ermittelt |
| Teilweise überlappende Implementierungen | Vollständig ermittelt |
| Repositoryweite Suche | Nachweislich durchgeführt |
| Native Fähigkeiten | Vollständig berücksichtigt |
| Änderungskopplung | Fachlich untersucht |
| Unabhängigkeit | Nachgewiesen, sofern getrennte Implementierungen bestehen bleiben sollen |
| Kanonische Owner | Nachgewiesen |
| Redundante Funktionen | Vollständig identifiziert |
| Unnötige Wrapper und Adapter | Untersucht |
| Redundante Variablen | Vollständig untersucht |
| Redundante Konstanten | Vollständig untersucht |
| Mehrfach gepflegte Datenquellen | Vollständig untersucht |
| Primary-/Secondary-Kopien | Gemeinsamen Ownern zugeordnet |
| Transitive Seiteneffekte | Vollständig verstanden |
| Produktmängel | Ursachenbezogen untersucht |
| Konsolidierungen | Aus vorhandenen Ownern abgeleitet |
| Rückbauplan | Fachlich nachvollziehbar |
| ShellCheck | Vollständige Behebung ohne Unterdrückung |
| Historischer Schreibstil | Nachweislich wiederhergestellt |
| Produktfunktionalität | Erhalten |
| Dateigrenze | Eingehalten |

Ich möchte dabei ausdrücklich keine künstlichen Fortschrittsprozentsätze.

Ich möchte keine zusätzliche Fortschrittssoftware.

Ich möchte keine weitere Prüfmatrix, deren Erstellung die tatsächliche Untersuchung erneut verzögert.

Die bereits vorhandenen Nachweismöglichkeiten sind zu verwenden, soweit sie zweckmäßig sind.

Die eigentliche fachliche Untersuchung besitzt Vorrang.

## 10. Fortführung des Entwicklungsauftrags

Diese Manöverkritik ist keine Aufforderung zur erneuten Durchführung bereits abgeschlossener und belastbarer Untersuchungen.

Sie ist keine Aufforderung, den Entwicklungsbericht vollständig neu zu erstellen.

Sie ist keine Aufforderung, sämtliche bisherigen Scratch-Skripte erneut zu prüfen.

Sie ist keine Aufforderung, neue Prüfwerkzeuge zu entwickeln.

Sie ist keine Aufforderung, ein neues Abnahmeverfahren einzuführen.

Sie ist keine Aufforderung, für diese Klarstellung eine zusätzliche Entwicklungsphase anzulegen.

Sie ist keine Aufforderung, AGENTS.md eigenmächtig zu verändern.

Sie ist keine Aufforderung, die bestehende Produktdateigrenze zu erweitern.

Sie stellt insbesondere keine Freigabe für vorzeitige Produktänderungen dar.

Ich erwarte, dass du die genannten fachlichen und methodischen Klarstellungen unmittelbar in deiner weiteren Arbeit berücksichtigst.

Die vorhandenen Erkenntnisse sind weiterzuverwenden, soweit sie belastbar sind.

Fehlerhafte Annahmen sind bei der jeweiligen fachlichen Untersuchung zu korrigieren.

Die bestehenden Verdachtsgruppen sind als Ausgangspunkt zu verwenden, nicht als Untersuchungsgrenze.

Die eigentliche AG-CODE-011-Untersuchung ist vollständig durchzuführen.

Die vorhandenen Freigabegrenzen, Nachweispflichten und verbindlichen Qualitätsanforderungen bleiben bestehen.

Ich erwarte keine umfangreiche Stellungnahme zu dieser Manöverkritik und keine erneute Bestätigung jedes einzelnen Punktes.

Ich erwarte, dass sich die Umsetzung in deinen tatsächlichen fachlichen Arbeitsergebnissen widerspiegelt.

**Unterbrich deine laufende Tätigkeit für diese Klarstellung nicht. Setze den bestehenden Entwicklungsauftrag unmittelbar, eigenständig und ungehindert fort.**
