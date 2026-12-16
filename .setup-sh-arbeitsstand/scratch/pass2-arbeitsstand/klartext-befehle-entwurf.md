# Klartext-Übersicht der setup.sh-Befehle (Entwurf für Pass 2 / 07-capabilities; Arbeitsstand, nicht Evidence)
Grundlage: Hilfetext print_usage (baseline 6483–6547), Erreichbarkeit aus calls (.arbeit/pass2-erreichbarkeit.tsv,
statisch, alle Zweige = Über-Approximation), effects_direct aus inventory.tsv (sha256 1da3a772…), Stand 2026-12-05.
Wirkungen hier: was der Befehl auf irgendeinem Zweig erreichen KANN, nicht was er bei jedem Lauf tut.
Code außerhalb von Funktionen (TOP, gelesen aus effects_direct 2026-12-05): vor jedem Befehl laufen nur I-0002..I-0234
(Shell-Optionen, LANG/LC_ALL, umask 022, SCRIPT_DIR, Farben, Pausenstatus-Variablen) und der Dispatcher I-0444
(Kanal-Variable, bei list-prompts Antwortdatei auf fd 9); keine Wirkung außerhalb des Prozesses. Die Install-TOPs
I-0445..I-0459 laufen nur bei install (u. a. git nachinstallieren, .env.local sichern, .env schreiben, Verzeichnisse,
Images ziehen, Stack und Auto-Update-Timer starten).

| Befehl | Hilfetext (Kundensicht) | erreichbare Wirkungen (Kategorien) |
|---|---|---|
| install | geführte Erstinstallation | Pakete, Dateien/Einstellungen, Netz nach außen, Container, Git, Netzkonfiguration, Host-Dienste |
| install-requirements | nur Voraussetzungen installieren | Pakete, Dateien, Netz nach außen, Host-Dienste |
| list-prompts | Trockenlauf der Installationsfragen | (Install-Pfad im Introspektionsmodus; Wirkungen je Zweig in Prüfpunkt (4)) |
| update | bestehenden Stack aktualisieren | Pakete, Container, Dateien, Netz, Git, Prozesszustand, Host-Dienste |
| auto-update | geplante Update-Prüfung (Timer) | wie update |
| update-ip | HTTP/HTTPS-IPs ändern | Pakete, Container, Dateien, Netz, Git, Netzkonfiguration, Host-Dienste |
| configure-upstream-dns | externen DNS-Server setzen/ändern/entfernen | Pakete, Container, Dateien, Netz, Git, Host-Dienste |
| debug | Diagnose ausgeben | Netz, Container, Dateien (nur: alte .env.local in .env umbenennen, runtime_env_file_for_install_dir) |
| compose | docker compose mit Stack-Einstellungen | Netz, Container, Dateien (dieselbe Umbenennung) |
| create-logs-for-issue | Logs/Konfiguration geschwärzt bündeln | Pakete, Dateien, Container, Prozesszustand |
| secondary | sekundären DNS-Knoten registrieren/starten | Pakete, Container, Dateien, Netz, Git, Netzkonfiguration, Host-Dienste |
| backup | Konfigurations- oder Vollsicherung | Pakete, Dateien, Netz, Container, Prozesszustand, Host-Dienste |
| restore | Sicherung zurückspielen | Pakete, Container, Dateien, Netz, Git, Prozesszustand, Host-Dienste |
| reset-to-last-known-good-config | Dienst auf letzte gute Konfiguration zurück (wenn UI nicht erreichbar) | Pakete, Netz, Container, Dateien |
| reset-sign-in | UI-Anmeldung nach Aussperrung abschalten | Pakete, Dateien, Container, Host-Dienste |
| (intern) converge-tick, converge-reconcile, openrc-loop | nicht in der Hilfe; von installierten Host-Units aufgerufen | converge-tick: Netz, Container, Dateien, Host-Dienste; converge-reconcile: Dateien, Host-Dienste; openrc-loop: Prozesszustand |

Fragen für Pass 2 (nicht an den Maintainer, erst prüfen):
- „Pakete“ taucht fast überall auf: install_missing_tools hat 17 Aufrufer (inventory calls/via); einer davon ist
  with_env_lock (2148–2173), das vor jedem .env-Schreiben `install_missing_tools flock` aufruft (gelesen 2026-12-05).
  Jeder Befehl, der die .env schreibt, kann also flock nachinstallieren. Je Befehl prüfen, welcher Zweig real erreichbar ist.
- debug/compose ändern Dateien nur über die Umbenennung .env.local -> .env (Altinstallation); Verhalten je Zweig lesen.
- Nur von einem Befehl erreicht (calls-Graph): reset-to-last-known-good-config 17 (Kea-/DNS-Snapshots, ui_container_exec),
  secondary 12, create-logs-for-issue 8, install 8, restore 6, openrc-loop 3, auto-update 2, übrige nur ihr cmd_*.
  print_command_help steht dort bei secondary, wird aber auch vom Dispatcher für `<befehl> --help` aller Befehle
  aufgerufen (I-0444 calls print_command_help@10370, Baseline 10365–10370); die Tabelle nennt den Dispatcher nur,
  wenn sonst kein Befehl die Funktion erreicht („-“). Für die Übersicht: Spalte „auch über Dispatcher“ ergänzen.
