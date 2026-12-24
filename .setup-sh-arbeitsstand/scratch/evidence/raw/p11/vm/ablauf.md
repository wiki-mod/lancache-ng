# P11: Ablauf auf den beiden Wegwerf-VMs

Die Skripte sind nur mit `bash -n` und ShellCheck gelesen, noch nie ausgeführt.
Ein Fehler im Treiber zeigt sich erst beim ersten Lauf; darum zuerst P1 und P2.

## 1. Vorbereitung je VM (vor dem Snapshot „leer“)

- Pakete: `bash`, `curl`, `python3`, `sudo`, SSH. Sonst nichts.
  Überschneidung mit dem, was setup.sh selbst installiert: `curl`. Alles andere (Docker, jq, dig, ip, flock, git, GNU-Werkzeuge auf Alpine) bleibt weg.
  Weil `bash` vorhanden ist, ist „bash fehlt ganz“ nicht geprüft.
- R2 braucht `openssl`. Fehlt es, endet R2 mit NICHT GELAUFEN.
- Benutzer `TESTNUTZER` anlegen.
- `touch /root/WEGWERF-VM` (ohne die Datei bricht jedes Skript ab).
- Diesen Ordner nach `/root/vm` kopieren, `werte.env.beispiel` nach `werte.env`, ausfüllen, `chmod 600 werte.env`.
- Aufruf: `cd /root/vm && bash p.sh P1`. Ohne Fallnamen zeigt jedes Skript seine Fälle.
- Exit 0 alle OK, 1 mindestens ein FEHLER, 2 etwas NICHT GELAUFEN, 3 Sicherung oder Werte fehlen.
- Die Protokolle liegen in `PROTO_ROOT/<Fall>-<VM>/`. PROTO_ROOT nach jedem Fall auf den Host sichern, bevor ein Snapshot zurückgesetzt wird.
  Dabei geht auch der Merker der Negativkontrolle verloren: PROTO_ROOT zurückspielen oder `NK` erneut laufen lassen.

## 2. Zielstand

- `ZIEL_COMMIT`: die Skripte holen `setup.sh` von genau diesem Commit und setzen `LANCACHE_SETUP_GIT_REF`.
  Ist `ZIEL_IMAGE_TAG` gesetzt, setzen sie den Tag und als Ref denselben Stand.
  Ohne Tag kommen die Images vom Kanal. setup.sh bricht ab, wenn der Commit nicht zu den Kanal-Images passt
  (`require_images_fit`, setup.sh). Dann braucht es `ZIEL_IMAGE_TAG`.
- `update` beachtet `LANCACHE_SETUP_GIT_REF` nicht (`channel_checkout_target`, setup.sh). Für R6 bis R11 und M1 bis M3 muss
  ein Image-Tag des Zielstands veröffentlicht sein.
- Erfolgreiche Installations-, Update- und Secondary-Läufe vergleichen `HEAD` unter `current` mit `ZIEL_COMMIT`.
  Abbruch- und Rückwegfälle vergleichen mit dem Stand davor oder prüfen keinen Commit.

## 3. Snapshots

| Name | Inhalt | Wer stellt ihn her |
| --- | --- | --- |
| leer | frisch, ohne Docker, Vorbereitung aus Abschnitt 1 | Mensch |
| installiert | nach bestandenem R1 | Mensch nach `r.sh R1` |
| alt | ältere Version installiert und gesund | Mensch, mit dem Einzeiler der alten Version |
| secondary | nach bestandenem S1 | Mensch |
| alt-secondary | alter Aufbau `./<name>` unter `ALT_SEC_ELTERN` | Mensch |
| quickstart | 0.3.x Quickstart mit Daten und DHCP-Leases (nur D) | Mensch |
| v04 | 0.4.x, Code direkt in /opt/lancache-ng | Mensch |

## 4. Reihenfolge

D ist zuerst Primary, A Secondary. Danach Rollen tauschen (`VM` bleibt, die Netzwerte werden angepasst).
Vor jeder Zeile den genannten Snapshot einspielen.

| Nr | VM | Snapshot | Aufruf | Handarbeit |
| --- | --- | --- | --- | --- |
| 1 | B | leer je Fall | `p.sh P1 P2 P3`, dann `p.sh P4` (P4 installiert nach gelesenem Code Pakete, danach zurücksetzen) | |
| 2 | B | leer | `p.sh P5` | pakete.diff prüfen |
| 3 | B | leer je Fall | `p.sh P6`, `P7`, `P8` | andere VM läuft (P8) |
| 4 | B | leer | `r.sh R1` | danach Snapshot „installiert“ |
| 5 | B | installiert | `r.sh NK R4` | |
| 6 | B | installiert | `r.sh R3-vor`, VM neu starten, `r.sh R3-nach` | Neustart |
| 7 | B | installiert je Fall | `r.sh R5`, `R12`, `R14`, `R17`, `R18`, `R19`, `R20` | UI-Anmeldung (R20) |
| 8 | A | installiert bzw. secondary | `s.sh`: S1-gefuehrt, S1-argumente (je leer), NK, S2, S3, S4, S5, S6, S7, S8 (leer), S9 | Token aus der UI, Primary aus (S2), Schlüssel wechseln (S5), UI-Liste (S3, S7, S8) |
| 9 | B | alt je Fall | `r.sh NK R6`, `R7`, `R8-…`, `R9`, `R10-clone`, `R10-pull`, `R11-voll`, `R11-ro` | |
| 10 | D | installiert | `r.sh R13` | auf A: dnsmasq als DHCP-Server starten, danach stoppen |
| 11 | B | installiert / leer | `r.sh R15`, `R16` (leer), `R21-vor` (leer), `R21-nach`, `R2` (leer) | |
| 12 | D/B | quickstart bzw. v04 | `m.sh M1`, `M2`, `M3` | |

Hinweise:

- S9-primary läuft auf der Primary-VM (Snapshot installiert), S9-secondary auf der Secondary-VM.
- S7: erst auf D die Secondary abschalten (`S7_D_SECONDARY_AUS=1`), dann auf A aus „leer“.
- R10 sperrt `github.com` bzw. `ghcr.io` in `/etc/hosts`; SSH bleibt. Die Datei wird am Fallende zurückgespielt.
- R11-voll füllt die Platte bei der Meldung „Update needed“; der Treiber löscht die Fülldatei, bevor er sein Protokoll schreibt.
- R14 legt die Sicherungen (mit Geheimnissen) unter /root/p11-sicherungen an und löscht sie am Fallende.
- R11-ro legt einen nur lesbaren Bind-Mount auf /opt/lancache-ng und nimmt ihn zurück.
- R7, R8, R9, S8, M3 lösen an Meldungen von setup.sh aus. Erscheint die Meldung nicht, steht NICHT GELAUFEN.
  R7 und M3 brauchen, dass das UI-Image neu gestartet wird; bleibt der Container gleich, greift das Anhalten nicht.
- R14 ändert die Zone mit `pdnsutil` im DNS-Container. Ob das Werkzeug dort so arbeitet, ist nicht geprüft.
- Nach jedem FEHLER zurück auf den Snapshot.

## 5. Wo die Erwartung aus vm-faelle.md vom Code abweicht

Die Skripte prüfen die Erwartung oder nennen die Abweichung als offen; sie passen sie nicht still an.

Die Zeilenangaben der Tabelle stammen aus einer Zwischenfassung; maßgeblich ist der Funktionsname.

| Fall | Erwartung | neu.sh |
| --- | --- | --- |
| P2 | jedes `<befehl> --help` rc 0 | `compose --help` hat keine Hilfe (12232) |
| P4 | Abbruch vor jeder Änderung | Voraussetzungen werden vor der ersten Frage installiert (ab 12355) |
| P6 | „n“ ändert nichts | `.env` und Host-Dienste sind vor „Start now?“ geschrieben; bei n werden Images gezogen und Units aktiviert (ab 13305) |
| P6 | fremde und leere Eingabe wird wiederholt | leer nimmt den Default (291-293); jede gültige IPv4 wird genommen |
| P7 | Konflikt vor der ersten Änderung | Docker und Pakete werden vorher installiert |
| S4 | S1 wiederholen | ohne `--rotate` Abbruch „already exists“ (11688) |
| S6 | alte Kopien nach dem nächsten Lauf weg | gelesen: nur Kanalordner werden geräumt (`remove_moved_secondary_settings`); nicht ausgeführt |

## Trockenlauf (2026-12-24)

P1, P2, P4 und P6 liefen einmal im Labor gegen Ersatz-Docker (`trocken.sh`, `trocken-aus.txt`), mit ausgeschalteter Prüfung „Snapshot leer“. Treiber, Antworten, Protokoll und Vergleich arbeiten. P6 endet dort am fehlenden Paket argon2 (kein Netz), nicht am Skript. Alle anderen Fälle sind ungelaufen.
