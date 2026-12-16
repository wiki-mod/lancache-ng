#!/usr/bin/env python3
# Baut die Zeile F-016 (P08-Freigabe) für maintainer_fragenliste.html.
# Ausgabe: .arbeit/f016_row.html (genau der Text, der lokal und im Artefakt eingefügt wird).
import sys

C = lambda s: f"<code>{s}</code>"

# (nr, titel, heute, danach, ohne_antwort, huerden)
GRUND = [
 ("D06", "Ordnerstruktur auf dem Server bleibt wie sie ist",
  "Installiert wird nach " + C("/opt/lancache-ng/&lt;kanal&gt;") + ", " + C("current") + " zeigt auf den aktiven Kanal.",
  "Keine Änderung. Der Auftrag (§9.3) schlug " + C("/opt/lancache-ng/{repository,primary,secondary}") + " vor. Die Prüfung der sieben Fragen ergab: Ein Umzug bringt keinen Nutzen, kostet aber eine Migration für jede bestehende Installation (E-0119 §3.1).",
  "Struktur bleibt. Es findet ohnehin kein Umzug statt (D07).",
  "H1 §17 D06 verlangt deine Entscheidung; H3 E-0119 §3.1 (F1–F7); H7 Alternative Ziel-Layout = Migrationsplan nach §9.3 und Doku-Freigaben; H10 ohne Antwort keine Sperre"),
 ("D09", "Vertrag „eine Rolle je Host“ bestätigen",
  "Ein Host ist entweder Primary oder Secondary. Ein Secondary-Install neben einem Primary wird vor jeder Änderung abgelehnt. Für den umgekehrten Fall fehlt die Prüfung (siehe BF-021).",
  "Der Vertrag gilt ausdrücklich. Beide Rollen nutzen dasselbe Compose-Projekt, dieselben Container- und Unit-Namen. Eine Koexistenz wäre eine neue Betriebsart mit Änderungen an Compose, SOT und UI (E-0119 §3.2).",
  "Vertrag gilt wie heute stillschweigend. BF-021 setze ich dann nicht um, weil sein Fix diesen Vertrag voraussetzt.",
  "H1 §17 D09; H3 E-0119 §3.2, E-0124; H7 Koexistenz = neue Betriebsart (D10, außerhalb Auftrag Z. 72); H10 sperrt nur BF-021"),
 ("D15", "Ablageort der neuen Audit-Anleitung für den Shell-Stil",
  "Die Anleitung (S01–S14) liegt nur als Entwurf im Arbeitsstand (" + C(".setup-sh-arbeitsstand/scratch/03-audit-anleitung-setup-sh-entwurf.md") + ").",
  "Vorschlag: eigene Datei " + C("docs/policy/setup-sh-audit.md") + " im setup.sh-PR, verlinkt aus CONTRIBUTING.md (Shell-Abschnitt). Alternative: Abschnitt in " + C("docs/policy/naming-conventions-policy.md") + ".",
  "Die Anleitung bleibt Arbeitsfassung im Scratch. Der PR enthält dann keine Doku-Änderung, und §18 (verbindliche Anleitung) bleibt offen.",
  "H1 §7.6/§17 D15/§18; H3 E-0117 (keine Shell-Audit-Datei vorhanden), E-0121; H9 Doku-Ort ist Maintainersache (D10/D15); H10 sperrt nur den Doku-Teil"),
 ("AX-001", "Ausnahme: Zeile 11 von setup.sh benutzt " + C("[ ]") + " statt " + C("[[ ]]"),
  "Zeile 11 prüft, ob setup.sh mit bash läuft. Sie muss auch unter " + C("sh") + " funktionieren, um „needs bash“ melden zu können. " + C("[[ ]]") + " gibt es unter sh nicht.",
  "Die Zeile bleibt, wie sie ist, und steht als begründete Ausnahme AX-001 in der Audit-Anleitung (S12).",
  "Die Audit-Regel S06 meldet die Zeile weiter als Abweichung, ohne Ausnahme.",
  "H3 E-0121 §3 Punkt 3; H4 einziger Owner ist der Bash-Guard; H8 Probe E-0121; H10 nur Audit-Text"),
 ("J-53", "Zwei Fehler außerhalb von setup.sh (Rust/SOT, Compose): im setup.sh-PR oder als eigene Änderung?",
  "Rust schreibt " + C("DHCP_PROXY_BOOT_FILENAME") + " ungeprüft in die dnsmasq-Konfiguration, und der Schlüssel fehlt im SOT-Schema (V-8). Compose " + C("restart: always") + " startet Dienste, die in der UI gestoppt wurden, beim Docker-Neustart wieder (V-41).",
  "Vorschlag: eigene Änderung außerhalb des setup.sh-PR (Auftrag Z. 72). setup.sh ändert sich dafür nicht.",
  "Nichts. Beide stehen als Meldung D10-08 im Arbeitsstand.",
  "H1 Auftrag Z. 72; H3 E-0114 §8 J-53; H9 Rust/Compose = anderer Owner; H10 sperrt nichts in setup.sh"),
]

KORR = [
 ("J-01", "Lesen der " + C(".env") + " wie Docker Compose",
  "setup.sh liest die " + C(".env") + " mit einer eigenen, engeren Grammatik als Compose (Anführungszeichen, Kommentare). Die Schwärzung im debug-Bericht übersieht manche Zeilenformen.",
  "Ein Leser folgt der Compose-Grammatik. Die Schwärzung findet alle Zeilenformen.",
  "Werte, die Compose anders liest als setup.sh, bleiben möglich. Secrets in ungewöhnlicher Form können im debug-Bericht stehen.",
  "H3 BF-001/002/003, V-6; H4 Owner " + C("_compose_parse_env_value") + "; H10 Charge U-02"),
 ("J-02", "Wert aus " + C(".env.local") + " nicht in die " + C(".env") + " übernehmen",
  "Beim Schreiben der " + C(".env") + " wird ein Wert aus " + C(".env.local") + " (deine Übersteuerung) mitgeschrieben.",
  "Beim Schreiben der " + C(".env") + " wird nur die " + C(".env") + " gelesen.",
  "Eine Übersteuerung kann dauerhaft in die " + C(".env") + " wandern und bleibt nach dem Löschen aus " + C(".env.local") + " wirksam.",
  "H3 BF-004, V-79; H10 Charge U-02"),
 ("J-03", "Eine Regel, wenn " + C(".env.local") + " einen Schlüssel übersteuert, den setup.sh setzen will",
  "Install und Update schreiben den Wert und warnen, er wirkt aber nicht. " + C("reset-sign-in") + " und die Rust-Seite lehnen ab.",
  "Vorschlag: Alle Schreiber lehnen mit derselben Meldung ab, wie Rust und " + C("reset-sign-in") + ". Nichts wird still wirkungslos geschrieben.",
  "Uneinheitlich wie heute.",
  "H3 E-0113 §8 Nr. 16, EG-005; H4 Owner " + C("with_env_lock") + "-Pfad; H10 Charge U-02"),
 ("J-05", "Pfadschlüssel nur speichern, wenn sie vom Standard abweichen",
  "Install schreibt " + C("KEA_DATA_DIR") + "/" + C("NTP_DATA_DIR") + " in die " + C(".env"),
  "Auch Install speichert sie nur bei Abweichung, wie das Update.",
  "Das erste Update entfernt sie wieder. Hin und her bleibt.",
  "H3 V-18 (EG-131); H10 Charge U-02/U-12"),
 ("J-06", "Übernommene Standardwerte nicht ausschreiben",
  "Install schreibt Vorgaben in die " + C(".env") + ", die Migration lässt sie weg.",
  "Eine Form: nur Abweichungen, wie J-05.",
  "Zwei Formen je nach Weg.",
  "H3 ED-10 (E-0111), Owner EG-070; H10 Charge U-12"),
 ("J-07", "Cache-Größe exakt umrechnen",
  C("CACHE_MAX_SIZE=500m") + " wird still zu 50 GiB.",
  "m und k werden exakt umgerechnet. Unbekannte Einheit: Abbruch mit Meldung.",
  "Falsche Cache-Größe ohne Hinweis.",
  "H3 BF-015, V-94; H10 Charge U-01"),
 ("J-09", "Plattform früh gegen die gebauten Images prüfen",
  "Die frühe Prüfung lässt Plattformen durch, für die keine Images gebaut werden. Der Abbruch kommt erst später.",
  "Vor jeder Installation wird gegen die Plattformliste der SOT (" + C("platform_arch") + ") geprüft.",
  "Später Abbruch nach ersten Änderungen.",
  "H3 BF-014; H10 Charge U-04"),
 ("J-10", "Kanal und Image-Tag widerspruchsfrei speichern",
  "Kanal und Tag können sich in der " + C(".env") + " widersprechen.",
  "Eine Rangfolge im Owner I-0289.",
  "Widerspruch bleibt möglich.",
  "H3 BF-006; H10 Charge U-05"),
 ("J-11", "Lokale Commits beim Kanalwechsel nicht still verwerfen",
  "Beim Wechsel (" + C("git checkout -B") + ") gehen lokale Commits und Änderungen im Checkout verloren.",
  "Vorher prüfen. Gibt es Commits ohne Remote oder einen Stash, Abbruch mit Hinweis.",
  "Datenverlust im Checkout möglich.",
  "H3 BF-007, E-0116 A6b; H10 Charge U-05"),
 ("J-12", "„Vor Ort installieren“ nur im eigenen Checkout",
  "Ein fremdes Repo wird als „in place“ erkannt, der Abbruch kommt erst später. Einem fremden Benutzer gehörende Checkouts werden benutzt.",
  "Die Bedingung prüft der Checkout-Owner am Anfang.",
  "Später Abbruch.",
  "H3 BF-016, V-14, V-91; H10 Charge U-06"),
 ("J-13", "Ein kanonischer Pfad für den Stack",
  "Logischer Pfad (über " + C("current") + ") und echter Pfad werden gemischt. Das kann die Compose-Identität ändern.",
  "Ein kanonischer Pfad. Rückwegrisiko: Eine ältere Fassung könnte einen zweiten Stack sehen (E-0114 §3a U-06).",
  "Mischform bleibt.",
  "H3 V-37; H10 Charge U-06"),
 ("J-14", "Abbruch mit Strg+C während des Restore sauber behandeln",
  "Ein Signal im Restore-Fenster startet einen halben Stack. Nach einem Abbruch steht „complete“ da, und Arbeitsdateien bleiben liegen.",
  "Abschlussflag statt " + C("$?") + ", ein Aufräumrahmen für Arbeitsdateien.",
  "Fehlmeldung und halber Stack bleiben möglich.",
  "H3 BF-013, V-81/82/83/85 (EG-177, EG-032); H10 Charge U-07"),
 ("J-15", "Secondary: HTTPS-Bindadresse aus Compose übernehmen",
  "Der Secondary setzt die Adresse selbst.",
  "Vorgabe aus Compose, ein Owner.",
  "Zweite Regel bleibt.",
  "H3 EG-158; H4 NATIVE Compose-Interpolation; H10 Charge U-08"),
 ("J-16", "IP_HTTP: eine IPv4-Regel an einer Stelle (mit Korrektur V-26)",
  "setup.sh nimmt nur IPv4, das Schema erlaubt auch IPv6. Das Update stirbt an Werten, die Schema und UI annehmen. Die IPv4-Regel hängt am HTTPS-Schalter.",
  "Eine IPv4-Regel für alle Wege, denn die Rust-Verbraucher (DNS-A-Record, dnsmasq, NTP-Option) brauchen IPv4. Den Schema-Teil melde ich getrennt (D10-09).",
  "Uneinheitliche Prüfung bleibt.",
  "H3 ED-5/ED-6, V-25, V-26, Probe J-16 (E-0115); H8 Rust-Belege lng.rs 8870/6417/4329/4349; H10 Charge U-08/U-09"),
 ("J-17", "Weiterleitungs-Zonen wie Rust prüfen",
  "Die eigene LAN-Zone mit Schlusspunkt wird als Weiterleitung angenommen. Die Regel ist schmaler als Rust, „.“ gilt als „alle“.",
  "Normalisierung und Regelinhalt wie Rust, die Prüfung bleibt in Bash.",
  "Fehlkonfiguration möglich.",
  "H3 BF-005, V-57, V-58 (Befund niedrig, E-0092:839); H10 Charge U-09"),
 ("J-18", "DNS-Modus " + C("strict") + " nicht still umschreiben",
  C("strict") + " wird bei leerer CIDR-Liste still zu " + C("lazy") + ".",
  "Regel aus dem Schema. Bei Widerspruch Meldung statt stiller Änderung.",
  "Stille Umschreibung bleibt.",
  "H3 BF-011, V-78; H10 Charge U-09"),
 ("J-19", C("DHCP_DNS_SERVERS") + " statt Altpaar",
  "setup.sh schreibt " + C("DHCP_DNS_PRIMARY") + "/" + C("SECONDARY") + ", Rust liest zuerst " + C("DHCP_DNS_SERVERS") + ".",
  "Neuer Schlüssel, das Altpaar wird migriert. Das ist ein Einweg, Rückweg siehe E-0114 §3a U-09.",
  "Altpaar bleibt.",
  "H3 EG-155, V-60, lng.rs 4321; H10 Charge U-09"),
 ("J-20", "Meldungen des Owners statt eigener Meldungen an zweiter Stelle",
  "Prüfungen an zweiter Stelle melden anders oder gar nicht (LAN-Domain, ausgemusterte Kanalnamen, fehlende Stack-" + C(".env") + ").",
  "Überall dieselbe Meldung des Owners. Ausgabetexte ändern sich.",
  "Uneinheitliche Meldungen.",
  "H3 EG-023, EG-041, EG-126; H10 Charge U-09/U-05/U-12"),
 ("J-21", "IPv6-Kea-Adresse in eckigen Klammern",
  "Eine IPv6-Adresse in " + C("DHCP_API_HOST") + " landet ohne Klammern in der URL.",
  "Klammern wie bei " + C("host_port") + ".",
  "Ungültige URL bei IPv6.",
  "H3 V-3, E-0113 §13a; H10 Charge U-09"),
 ("J-23", "Platzhalter-Secrets: eine Erkennungsregel in setup.sh",
  "Bash und Rust haben verschiedene Listen für Platzhalter.",
  "In setup.sh gilt ein Wert als Platzhalter, wenn eine der beiden Regeln ihn erkennt. Ein Platzhalter wird nie als echtes Secret behalten. Den Rust-Teil melde ich getrennt (D10-10).",
  "Ein Platzhalter kann als Secret durchgehen.",
  "H3 EG-074; H10 Charge U-10"),
 ("J-25", "Restore: eine Entpackform",
  "Entpacken an einer Stelle ohne " + C("-p") + ", an anderer " + C("rsync --numeric-ids") + ".",
  "Eine Entpackform über den Owner, mit " + C("-p") + ". Probe E-0126: Als root ändert sich nichts. Ohne root bleiben die Rechte aus dem Archiv erhalten, statt durch die umask beschnitten zu werden.",
  "Zwei Formen bleiben.",
  "H3 EG-191, V-75; H8 Probe E-0126; H10 Charge U-11"),
 ("J-26", "Umschalten des aktiven Kanals: Fehler führt zum Abbruch",
  "Der Rücksprung meldet einen Fehler beim Setzen von " + C("current") + " nur mit " + C("return 1") + ".",
  "Ein Setzer mit einem Fehlervertrag (Abbruch mit Meldung).",
  "Fehler kann übersehen werden.",
  "H3 EG-048; H10 Charge U-11"),
 ("J-27", C("debug") + " ändert nichts mehr",
  C("./setup.sh debug") + " benennt " + C(".env.local") + " um.",
  "Pfadauflösung ohne Seiteneffekt, umbenannt wird nur in der Migration.",
  "Diagnose ändert Dateien.",
  "H3 BF-008; H10 Charge U-12"),
 ("J-28", "Update löscht gesetztes " + C("PDNS_DIR") + " nicht mehr",
  "Das Update entfernt " + C("PDNS_DIR=&lt;Wurzel&gt;/pdns") + ", obwohl es gesetzt wurde.",
  "Vergleich mit dem Rollenteil aus der SOT.",
  "Einstellung geht verloren.",
  "H3 BF-010; H10 Charge U-12"),
 ("J-29", "setup.sh schreibt nie in " + C(".env.local"),
  "setup.sh schreibt in deine Übersteuerungsdatei.",
  "Nie.",
  "Deine Datei wird verändert.",
  "H3 BF-012, V-80; H10 Charge U-12"),
 ("J-30", "Abgeleitete und tote Schlüssel nicht mehr schreiben",
  C("UI_BIND_IP") + " wird als Kopie von " + C("IP_HTTP") + " geschrieben, ebenso der tote Schlüssel " + C("DHCP_PROXY_CUSTOM_OPTIONS") + ".",
  "Nicht mehr schreiben. Compose leitet ab (prod-compose 461), Rust liest " + C("DHCP_CUSTOM_OPTIONS") + ".",
  "Kopien laufen auseinander.",
  "H3 V-31 (EG-134), V-61; H10 Charge U-12"),
 ("J-31a", "Fester Image-Tag wird bei der Auflösung selbst geprüft (nur Teil a)",
  "Bei einem festen Tag fehlt die Prüfung. Bei " + C("sha-…") + " meldet die erste Meldung einen „fehlenden Tag“, erst danach kommt der richtige Abbruch (Probe E-0129 §3, BF-027).",
  "Der Owner I-0266 prüft den Tag, drei Leerprüfungen entfallen. Teil b hängt an F-014.",
  "Irreführende Meldung.",
  "H3 EG-092, V-4, V-16; H8 Probe E-0129 §3 (BF-027); H10 Charge U-05"),
 ("J-32", "Prüfen und Schreiben der " + C(".env") + " unter einer Sperre, und nie zwei Updates gleichzeitig",
  "Die Prüfung läuft vor der Sperre, das Rückschreiben ohne Sperre. Ein Kanalwechsel kopiert die " + C(".env") + " bei laufender UI. Zwei Updates (z. B. von Hand und das nächtliche Auto-Update) laufen ungehindert gleichzeitig. In der Probe stoppten zwei überlappende Läufe beide den Stack; bei gleichzeitigem Start bricht einer mit einer irreführenden Git-Meldung ab (E-0128, BF-024).",
  "Prüfen und Schreiben unter " + C("with_env_lock") + ". Dazu kommt eine Ablaufsperre über denselben Mechanismus für update, auto-update, restore und backup: Ein zweiter Lauf bricht sofort mit einer Meldung ab, die den laufenden Vorgang nennt.",
  "Wettlauf mit der UI und zwischen zwei Update-Läufen möglich.",
  "H3 V-5, V-28, V-29, V-72 (EG-005, EG-101); H8 Probe E-0128 (BF-024); H10 Charge U-02/U-07"),
 ("J-33", "Erneuter Install über laufende Installation wie ein Update absichern",
  "Die " + C(".env") + " wird ohne Kopie überschrieben, die UI bleibt nach einem Abbruch offen, es gibt keinen Neustart, und der Converge-Tick läuft weiter.",
  "Kopie, Pause und Neustart wie beim Update (Owner EG-055).",
  "Kein Rückweg bei Abbruch.",
  "H3 V-44, V-45, V-46, V-47; H10 Charge U-08"),
 ("J-34", "Secondary-Install und " + C("--rotate") + ": erst prüfen, dann handeln (mit BF-018, BF-019, BF-020)",
  "Bevor der Primary überhaupt geantwortet hat, startet Docker neu (BF-018), springen Checkout und " + C("current") + " auf den neuen Stand (BF-019) und erfolgt die Registrierung beim Primary (BF-020). Scheitert etwas, bleibt dieser Zustand stehen. Außerdem verwirft " + C("--rotate") + " Werte, gestoppte Container werden gestartet, und das Token steht in der Prozessliste.",
  "Eine Install-Folge mit Rollenparameter: prüfen → sichern → handeln. " + C("current") + " wird erst nach bestandener Vorprüfung gesetzt, mit Rücknahme bei Abbruch.",
  "Ein fehlgeschlagener Kontakt zum Primary hinterlässt einen umgebauten Secondary (Ursache der Secondary-Störung, E-0120).",
  "H3 V-30, V-33, V-43, V-48–V-51, E-0120; H8 Probe E-0123 (BF-018/019/020); H10 Charge U-08"),
 ("BF-021", "Primary-Install neben einem Secondary ablehnen (setzt D09 voraus)",
  "Probe E-0124: Ein Primary-Install auf einem Host mit Secondary läuft ohne Prüfung durch, stellt " + C("current") + " um und schreibt eine Primary-" + C(".env") + ". Das folgende " + C("docker compose up") + " träfe dasselbe Projekt " + C("lancache-ng") + ".",
  "Ein Wächter „Host frei für diese Rolle“ für beide Rollen, vor der ersten Änderung. Die doppelte Ordnerliste wird dabei zusammengeführt (P-W3-2).",
  "Ein Secondary kann von einem Primary-Install überschrieben werden.",
  "H3 E-0119 §4, E-0124; H8 Probe E-0124; H4 Owner " + C("assert_secondary_host_free") + " erweitern; H10 Charge U-08; nur mit ACK für D09"),
 ("BF-022", "Update: Code des laufenden Stacks erst beim Neustart wechseln",
  "Beim Update innerhalb eines Kanals wird der Code-Ordner des laufenden Stacks schon vor dem Image-Download auf die neue Fassung gesetzt. Bis zum Neustart liest die alte UI dann neue Vorlagen und Sprachdateien (Probe E-0125). Ob das stört, hängt davon ab, wie sehr sich die Vorlagen zwischen den Versionen unterscheiden.",
  "Vorschlag: Der neue Code wird in einem Nachbarordner vorbereitet und beim Neustart gegen den alten getauscht. Nach dem Update ist der Ordnerpfad derselbe, " + C("current") + ", Units und Compose-Projekt bleiben, also keine Layoutänderung (D06). Während des Updates liegen zwei Code-Ordner nebeneinander. Der Rückweg ist der Tausch zurück statt eines Git-Rücksprungs. Tauschprobe in E-0125. Alternative: Stack bis zum Neustart gestoppt lassen. Preis: DNS fällt für die ganze Download-Dauer aus.",
  "Das Fenster mit gemischtem Stand bleibt bestehen.",
  "H3 E-0119 §4, E-0125; H8 Probe E-0125 (Mechanismus und Tausch); H4 Owner = Kanalwechsel-Weg " + C("switch_channel_dir_and_resume") + "; H10 Charge U-06"),
 ("J-35", "Root- und Rollenprüfung am Anfang jedes Befehls",
  "Die Prüfungen fehlen oder kommen spät. Beispiel: " + C("reset-sign-in") + " auf einem Secondary schreibt erst die " + C(".env") + " und scheitert dann. " + C("auto-update") + " läuft auf einem Secondary den Primary-Update-Ablauf und stoppt den Stack, wenn dort von Hand Auto-Update eingeschaltet wurde (BF-026). " + C("update") + " als Nicht-Root bricht mit einer Git-Meldung statt „nur als root“ ab (BF-025).",
  "Vorbedingungen am Befehlsanfang über die Owner.",
  "Teiländerungen vor dem Abbruch.",
  "H3 V-1, V-2, V-59, V-88 (EG-054, EG-056); H8 Probe E-0129 §1–2 (BF-025, BF-026); H10 Charge U-04/U-11"),
 ("J-36", "Alle gebundenen Ports und Adressen vorab prüfen, auch gegen andere Geräte im LAN",
  "Geprüft wird nur " + C("DNS_PORT") + ". Eine " + C("%dev") + "-Bindung gilt als frei, und " + C("IP_HTTP") + " wird nicht am Host geprüft. Der Wizard fügt eine IP hinzu, die im LAN schon einem anderen Gerät gehört; Vorgabe ist „Ja“ (Probe E-0127, BF-023).",
  "Prüfung für alle gebundenen Ports und Adressen. Vor dem Hinzufügen einer IP prüft " + C("arping -D") + ", ob ein anderes Gerät sie schon nutzt. Wenn ja: kein Hinzufügen, Abbruch mit Meldung. Neues benötigtes Werkzeug: " + C("arping") + ".",
  "Start scheitert später an belegten Ports. Ein Adresskonflikt im LAN ist möglich.",
  "H3 V-53–V-56 (EG-152, EG-153); H8 Probe E-0127 (BF-023); H10 Charge U-08"),
 ("J-37", "Ja/Nein-Schlüssel wie im Schema lesen",
  "Bool-Schlüssel gelten nur bei " + C("1") + ". Die UI schreibt den Rohwert.",
  "Ein Bool-Leser mit der Schemaform.",
  C("true") + " wirkt nicht.",
  "H3 EG-077, V-64, V-65, V-68; H10 Charge U-01"),
 ("J-38", "Alle Kopien über einen Owner",
  "Neben dem Owner (" + C("rsync -aH --numeric-ids") + ") kopieren " + C("cp -p") + "/" + C("cp -a") + " an sieben Stellen.",
  "Alle über den Owner. Besitzer und Hardlinks bleiben dann gleich erhalten (das ist eine Änderung).",
  "Uneinheitliche Kopien.",
  "H3 EG-033; H10 Charge U-12"),
 ("J-39", "Ein Owner für Units, Timer und Konvergenz",
  "Ein Leerzeichen im Pfad bricht die Units. Der Timer hebt einen Stopp auf. Ohne Dienstmanager gibt es keine Konvergenz, und nach dem Update ist der Timer aus. Es fehlt ein Ausschluss zwischen den Startern.",
  "Ein Lebenszyklus-Owner mit Ausschluss für alle Starter.",
  "Diese Fehler bleiben.",
  "H3 V-17, V-35, V-38–V-40, V-70, V-71, V-86, V-87 (EG-179); H10 Charge U-07"),
 ("J-40", "Restore: erst prüfen, dann stoppen",
  "Die Primary-Migration läuft auch auf einem Secondary. Der Vorzustand wird ignoriert, gestoppt wird vor der Prüfung, und die Override-Datei bleibt liegen.",
  "Prüfen vor Stoppen, Rolle aus dem Archiv, Override nach K-017.",
  "Restore kann einen laufenden Stack ohne Not stoppen.",
  "H3 V-27, V-32, V-34, V-63, V-73, V-74 (K-017, EG-014); H10 Charge U-11"),
 ("J-41", "Feste Rangfolge Umgebung/" + C(".env") + " wie Compose",
  "Ob ein Wert aus der Shell-Umgebung oder aus der " + C(".env") + " gilt, ist je Stelle verschieden, und " + C(".env") + "-Werte werden teils ungeprüft übernommen.",
  "Ein Leser mit der Rangfolge von Compose und Prüfung der Werte.",
  "setup.sh und Compose können verschiedene Werte sehen.",
  "H3 V-19, V-20, V-24 (EG-094, EG-109, EG-127; V-9 statisch ohne Fehlwirkung, E-0129 §4); H10 Charge U-02"),
 ("J-42", "Paketnamen und " + C("os-release") + " korrekt",
  "Der Buildx-Paketname ist falsch, Buildx fehlt, wenn Docker schon installiert ist, und es gibt keinen Rückfall auf " + C("/usr/lib/os-release") + ".",
  "Paketname aus der Distribution, Buildx wird immer geprüft, os-release nach Norm.",
  "Install scheitert auf manchen Systemen.",
  "H3 V-10, V-11, V-13; H10 Charge U-04"),
 ("J-43", "Update respektiert „ohne Anmeldung“",
  "Das nächste Update hebt " + C("reset-sign-in") + " wieder auf.",
  "Der Zustand bleibt.",
  "Anmeldung kehrt unerwartet zurück.",
  "H3 V-42; H10 Charge U-10"),
 ("J-44", "Sieben Stellen: Fehler weitergeben statt teils verschlucken",
  "An 7 Stellen (Schreiben der " + C(".env") + ", Backup-Aufräumen, Stack-Start) bricht ein Fehler auf manchen Wegen das Skript ab, auf anderen wird er verschluckt.",
  C("|| return $?") + ": Der Fehler geht an den Aufrufer. Wo dieser " + C("|| die") + " hat, erscheint eine Meldung statt eines stillen Endes.",
  "Ein Schreibfehler der " + C(".env") + " kann unbemerkt bleiben. Zusätzlich: Das alte Verhalten hängt hier davon ab, wie der Aufrufer die Funktion aufruft. Ohne " + C("set -e") + " ließe es sich nur mit einem neuen Aufrufer-Parameter nachbauen (neuer Mechanismus, Manöverkritik §6.3). Ohne ACK bleiben an diesen 7 Stellen also ShellCheck-Befunde (SC2310), und das Ziel „null Befunde ohne Unterdrückung“ ist nicht erreichbar.",
  "H3 E-0122 §4 Punkt 3 (2179, 2202, 2265, 2267, 2459, 6282, 8048); H8 Analyse Stand 3; H10 U-13/U-14 (ShellCheck null Befunde)"),
 ("J-45", "Gewolltes Auslassen nicht als Warnung melden",
  "Zeile 5989 meldet einen bewusst übersprungenen Schritt mit ⚠.",
  C("print_skip") + ".",
  "Falsche Warnung.",
  "H3 EG-030; H10 Charge U-01"),
 ("J-47", "PXE: eine Regel für unvollständige Angaben",
  "Install leert den PXE-Server mit Warnung, die Migration bricht bei „Dateiname ohne Server“ ab.",
  "Vorschlag: In beiden Wegen Abbruch mit Meldung, nichts wird still verworfen.",
  "Zwei Regeln.",
  "H3 EG-073, Owner I-0059; H10 Charge U-09"),
 ("J-48", "Migration: nur geänderte Schlüssel zurückspielen",
  "Bei einem Fehler spielt die Migration die ganze " + C(".env") + " zurück, auch fremde Änderungen.",
  "Nur die geänderten Schlüssel, wie Rust " + C("edit_and_adopt") + ".",
  "Parallele Änderungen gehen verloren.",
  "H3 EG-101, V-28; H10 Charge U-12"),
 ("J-49", "Ein Test „alter Ort hält Daten“",
  "Es gibt vier verschiedene Tests.",
  "Einer im Owner I-0148. Randfälle können anders ausgehen.",
  "Vier Antworten bleiben möglich.",
  "H3 EG-129; H10 Charge U-12"),
 ("J-50", "Altdatei nur geprüft übernehmen",
  "Ein Weg übernimmt den Rohtext (I-0211), der andere den geprüften Wert (I-0378).",
  "Ein Übernahmeweg mit Prüfung.",
  "Ungeprüfte Werte möglich.",
  "H3 EG-176; H10 Charge U-12"),
 ("BF-017", "Farbcodes nicht in umgeleitete Fehlerausgabe",
  "Bei " + C("./setup.sh … 2&gt;datei") + " im Terminal landen ANSI-Farbcodes in der Datei.",
  "Farbe wird je Ausgabekanal entschieden (ein Owner).",
  "Logdateien enthalten Steuerzeichen.",
  "H3 E-0118 §4a; H8 Probe w1-probe-bf017; H10 Charge U-01"),
]

HINWEIS = [
 ("J-22", "bleibt: Kea-Rückweg in Bash (Umstellung auf " + C("lancache-ng dhcp kea-rollback") + " nur, wenn du sie ausdrücklich willst)"),
 ("J-51", "bleibt: Passwort-Hash in Bash, solange der Rust-Weg im alten UI-Image fehlt"),
 ("EG-049/EG-143", "Zusammenführung mit Parameter, Verhalten gleich: Rückgabewert von " + C("stack_up") + " (vier Aufrufer) und Timer „nur aktivieren“ (Owner " + C("reconcile_auto_update_timer_state") + "), E-0114 §8 Kopf"),
 ("J-46", "technische Wahl ohne Vertragsänderung: ein Helfer für Auswahllisten, die Auswahl per ID bleibt"),
 ("D10", "Meldungen an andere Owner, keine Antwort nötig, kein setup.sh-Schritt wartet darauf: D10-01 bis D10-06 (doppelte Regeln in Rust/CI), D10-09 (" + C("IP_HTTP") + " Schema-Typ), D10-10 (Platzhalter in Rust), D10-11 (Token-Rotation in Rust), D10-12 (UI-Kanalbefehl, gehört zu F-014). Liste im Arbeitsstand " + C("01-work-status.md") + ", Abschnitt D10"),
 ("F-014", "J-08, J-52 (gesperrt durch D05), J-54 (D04) und J-31 Teil b hängen an F-014 und sind hier nicht enthalten"),
 ("F-015", "Stilvorlage (D01/D02) ist eine eigene Frage"),
]

def tr(nr, titel, heute, danach, ohne, h):
    return (f"<tr><td class=\"id\">{nr}</td><td><b>{titel}</b></td><td>{heute}</td><td>{danach}</td>"
            f"<td>{ohne}</td><td>{h}</td></tr>")

def subtable(rows):
    head = "<tr><th>Nr</th><th>Punkt</th><th>Heute</th><th>Danach</th><th>Ohne Antwort</th><th>Hürden je Punkt</th></tr>"
    return "<table class=\"sub\">" + head + "".join(tr(*r) for r in rows) + "</table>"

frage = (
 "<b>P08-Freigabe: Welche Korrekturen darf ich beim Umbau von setup.sh (P09) umsetzen?</b> "
 "Ab hier ändere ich setup.sh. Laut Auftrag darf ich das erst, wenn du P08 freigibst (Z. 556). "
 "Jede Korrektur, die Verhalten ändert, braucht deine Freigabe (§12.1 Satz 3). "
 "Reine Zusammenführungen ohne Verhaltensänderung brauchen keine eigene Zeile, sie kommen mit der Freigabe des Plans.<br><br>"
 "<b>So antwortest du:</b> je Punkt <code>ACK</code> oder <code>nein</code> mit der Nummer, z. B. <code>ACK D06, D09, J-01–J-21; nein J-38</code>. "
 "Eine Antwort wie „alles“ ist nicht vorgesehen (§15.2). Du kannst aber beliebig viele Nummern in einer Antwort nennen. "
 "Was du nicht nennst, gilt als nicht freigegeben: Dort bleibt das alte Verhalten.<br><br>"
 "<b>1. Grundsatz</b>" + subtable(GRUND) +
 "<br><b>2. Korrekturen in setup.sh</b>" + subtable(KORR) +
 "<br><b>3. Nur zur Kenntnis</b> (keine Antwort nötig)<ul>" +
 "".join(f"<li><code>{n}</code>: {t}</li>" for n, t in HINWEIS) + "</ul>"
)

wartet = ("Der gesamte Umbau P09. Ohne Freigabe ändere ich setup.sh nicht. "
          "Mit Teilfreigabe setze ich nur die freigegebenen Punkte um, die übrigen Stellen behalten ihr Verhalten.")

belege = ("<ul><li>Plan und Chargen: E-0114 (§3, §3a Rückweg, §8), Einordnung A/B/C/T: E-0115 §2</li>"
          "<li>Nachweise W-1 bis W-7: E-0116 bis E-0124</li>"
          "<li>Befunde BF-017 bis BF-021: <code>01-work-status.md</code> (BF-Tabelle), Proben unter <code>evidence/raw/</code></li>"
          "<li>Arbeitsstand live: Branch <code>cld/setup-sh-konsolidierung</code>, Ordner <code>.setup-sh-arbeitsstand/</code></li></ul>")

huerden = ("<ol>"
 "<li>Spezifikation: bestanden. Z. 556 (P09 erst nach P08), §12.1 Satz 3 (Freigabe jeder Korrektur), §15.2 (einzeln beantwortbar).</li>"
 "<li>Entscheidungen: keine vorhanden. F-001 bis F-015 geprüft, D04/D05 in F-014, D01/D02 in F-015.</li>"
 "<li>Bestand: Der frühere Stopp (Status 2026-12-16 03:45: W-1 bis W-5 offen, errexit ungeprüft) ist aufgehoben. W-1 bis W-7 sind erledigt (E-0115 bis E-0124), errexit ist geprüft (E-0122).</li>"
 "<li>AG-CODE-011: Je Punkt ist ein Owner benannt. Doppelte Korrekturen sind zusammengelegt (J-34 mit BF-018/019/020).</li>"
 "<li>Native Fähigkeiten: Compose-Grammatik und -Interpolation, Rust-Owner als Vorbild, ShellCheck-Primärquelle (J-44).</li>"
 "<li>Technische Recherche: Belege je Punkt in der Hürdenspalte der Untertabelle.</li>"
 "<li>Alternativen: je Punkt die Spalte „Ohne Antwort“ (altes Verhalten, E-0114 §2 Punkt 2).</li>"
 "<li>Verifikation: statisch oder per Probe belegt. Alle Verdachtseinträge der Liste sind geprobt oder statisch geschlossen (E-0125 bis E-0129). Einziger offener Verdacht ist V-76; er steht nicht in dieser Liste und braucht die laufende UI (P11).</li>"
 "<li>Zuständigkeit: Die Freigabe liegt beim Maintainer (Auftrag Z. 556, §12.1).</li>"
 "<li>Unvermeidbarkeit: Ohne Freigabe darf P09 nicht beginnen. Das ist der einzige verbleibende Weg zum PR.</li>"
 "<li>Keine FAQ: Weder Auftrag noch Doku beantworten das.</li></ol>")

alt = ("<ul><li>Ohne Antwort: setup.sh bleibt unverändert, und der PR kommt nicht zustande.</li>"
       "<li>Teilfreigabe: Umbau mit den freigegebenen Punkten, die übrigen behalten das alte Verhalten (Owner mit Parameter oder Stelle unverändert).</li></ul>")

empf = "<code>ACK " + ", ".join(r[0] for r in GRUND + KORR) + "</code>. Begründung: Jede Korrektur behebt einen belegten Defekt mit genau einem Owner. Ohne sie bleibt der jeweilige Defekt bestehen."
zust = "Auftrag Z. 556 und §12.1 Satz 3: Die Freigabe von P08 und jeder Verhaltenskorrektur liegt beim Maintainer."
folge = "Nach der Antwort: Umbau P09 Charge für Charge (U-01 bis U-15), danach Proben P11 und PR gegen current_dev."

row = ("<tr>\n  <td class=\"id\">F-016</td>\n  <td class=\"st st-open\">OFFEN</td>\n  <td>2026-12-16</td>\n"
       f"  <td class=\"wide\">{frage}</td>\n  <td>{wartet}</td>\n  <td>{belege}</td>\n  <td>{huerden}</td>\n"
       f"  <td>{alt}</td>\n  <td>{empf}</td>\n  <td>{zust}</td>\n  <td></td>\n  <td>{folge}</td>\n</tr>\n")

css = ("td.wide { max-width: none; min-width: 1500px; }\n"
       "table.sub { min-width: 0; width: 100%; margin: 6px 0; font-size: .92em; }\n"
       "table.sub th { position: static; text-transform: none; letter-spacing: 0; }\n"
       "table.sub td { max-width: 320px; }\n")

open(sys.argv[1], "w").write(row)
open(sys.argv[2], "w").write(css)
print(len(row), len(GRUND), len(KORR), len(HINWEIS))
