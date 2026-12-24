# P11: Prüffälle für die beiden Test-VMs

Stand: 2026-12-24. Grundlage: Auftrag §14.2 (V001–V038), §14.3, Antwort F-017 (Debian mit systemd, Alpine mit OpenRC). Die Systeme benennt der Maintainer. Noch nichts davon ist ausgeführt.

## 1. Voraussetzungen

| Punkt | D (Debian, systemd) | A (Alpine, OpenRC) |
| --- | --- | --- |
| Zustand | frisch, ohne Docker, Snapshot „leer“ | frisch, ohne Docker, Snapshot „leer“ |
| Zugang | root über SSH | root über SSH |
| Netz | Internet; ein LAN-Segment, das beide VMs sehen; je zwei freie IPs | wie D |
| DHCP | im Segment kein produktiver DHCP-Server | wie D |
| Platz | 30 GB, 4 GB RAM | wie D |

Rollen: D ist zuerst Primary, A Secondary. Danach werden die Rollen getauscht, damit beide Init-Systeme jeden Weg laufen.

`<Z>` = Zielcommit des PR. Vor jedem Fall steht der Snapshot fest, von dem er ausgeht.

## 2. Beobachtung vor und nach jedem Fall

Der Stand vor und nach dem Fall wird verglichen (§14.3). Keine Geheimnisse, von `.env` nur Schlüsselnamen und Prüfsumme.

```bash
docker ps -a --format '{{.Names}}' | sort | xargs -r docker inspect -f '{{.Name}} {{.Id}} {{.State.StartedAt}} {{.RestartCount}} {{if .State.Health}}{{.State.Health.Status}}{{end}}'
readlink /opt/lancache-ng/current; ls -la /opt/lancache-ng
find /opt/lancache-ng /etc -xdev -newer /root/marke -type f | sort
docker volume ls -q | sort
```

- D: `systemctl list-units 'lancache*' --all`, `systemctl is-enabled` je Unit.
- A: `rc-status -a`, `rc-update show default`.
- Unterbrechungen: `docker events --filter type=container` läuft während des ganzen Falls mit. Dazu fragt eine Schleife jede Sekunde mit `dig @<IP> <CDN-Name>` und schreibt jede Lücke auf.
- **Negativkontrolle der Beobachtung:** einmal `docker restart` von Hand. Die Schleife und die Ereignisliste müssen das zeigen, sonst gilt keine Aussage „keine Unterbrechung“.

## 3. Fälle

Spalte VM: D, A oder beide (B).

### 3.1 Aufruf und Preflight (Snapshot „leer“)

| Fall | V | VM | Aktion | Erwartung |
| --- | --- | --- | --- | --- |
| P1 | V001 | B | `sh setup.sh install` (dash bzw. ash) | Hinweis auf bash, rc 1, keine Änderung |
| P2 | V002 | B | ohne Befehl, `--help`, `<befehl> --help` für alle, `quatsch` | Hilfe rc 0, unbekannt rc ≠ 0, keine Datei neu |
| P3 | V005 | B | `install` als normaler Nutzer | klare Meldung, nichts geändert |
| P4 | V006 | B | `curl … \| bash -s -- install` ohne Terminal (`ssh` ohne `-t`) | klarer Abbruch vor jeder Änderung |
| P5 | V003, V004 | B | `curl … \| sudo bash -s -- install` mit Terminal, Docker fehlt | fragt am Terminal, installiert nur Genanntes, Code einmal geholt |
| P6 | V013 | B | in P5: ungültige IP, fremde IP, leere Eingabe, am Ende „n“ | wiederholt die Frage; „n“ ändert nichts am Produkt |
| P7 | V012 | B | Port 53 bzw. 80 vorher belegt (`nc -l`) | Konflikt vor der ersten Änderung gemeldet |
| P8 | V012 | B | gewählte IP gehört der anderen VM | `arping` meldet den anderen Rechner, Abbruch |

### 3.2 Primary

| Fall | V | VM | Aktion | Erwartung |
| --- | --- | --- | --- | --- |
| R1 | V007, V034 | B | Installation HTTP | alle Container gesund; `dig` liefert die Cache-IP; Download über den Proxy, zweiter Abruf HIT; keine zweite IP verlangt |
| R2 | V008 | B | Installation HTTPS | zweite IP; `openssl s_client` zeigt das Zertifikat der eigenen CA |
| R3 | V034 | B | Neustart der VM | Stack und Timer laufen von selbst; genau ein Satz Units |
| R4 | V014 | B | R1 wiederholen, gleiche Antworten | Container-ID und StartedAt gleich, `.env` bytegleich |
| R5 | V014 | B | `install` mit einer geänderten Antwort | nur die betroffenen Container neu |
| R6 | V020 | B | `update` von einem älteren Stand auf `<Z>` | gesund, Sicherung angelegt, `current` umgestellt |
| R7 | V022 | B | `update`, ui wird im Gesundheitstest angehalten | Rückweg auf den alten Stand, rc ≠ 0, alter Stack gesund |
| R8 | V032 | B | Strg-C und `kill -TERM` während R6, je beim Pull, beim Start, während des Rückwegs | alter Stand läuft; nächster Lauf räumt auf |
| R9 | V021 | B | `auto-update` parallel zu `update`; Tick des Converge-Timers | die Sperre lässt nur einen laufen |
| R10 | V031 | B | Netz weg vor Clone, vor Pull | Abbruch, laufender Stack unverändert |
| R11 | V033 | B | Dateisystem voll (`fallocate`); Zielordner nur lesbar | Fehler, `.env` unbeschädigt |
| R12 | V027 | B | `update-ip` hin und zurück; `configure-upstream-dns` setzen, falscher Server, entfernen | `dig` belegt die Wirkung; falscher Server wird zurückgenommen |
| R13 | V028, V029 | D | DHCP-Modi wechseln; fremder DHCP-Server im Segment (dnsmasq auf A) | Warnung bzw. Frage; keine ungewollte Aktivierung |
| R14 | V023, V024 | B | `backup --config`, `--full`; eine Zone und einen Wert ändern; `restore` | alte Werte, Zonen und Volumes zurück |
| R15 | V016 | B | Kanal wechseln über `install <kanal>` | Code und Images des Kanals; Commit passt zu `git log` |
| R16 | V019 | B | eigener Installationsordner und `LANCACHE_STATE_DIR` | alle Pfade dort |
| R17 | V035 | B | `debug`, `create-logs-for-issue` | Archiv ohne Geheimnisse (Suche nach den echten Werten aus `.env`); keine Änderung |
| R18 | V036 | B | `--reconfigure`, `install-requirements-primary`, `-secondary` | wie der heutige Befehl |
| R19 | V025, V026 | B | `.env.local` mit Leerzeichen, Anführungszeichen, `$`; zwei gleichzeitige Schreiber (UI und `update-ip`) | gleicher Wert bei Compose und setup.sh; kein verlorener Eintrag |
| R20 | – | B | `reset-sign-in`, dann neue Anmeldung in der UI | Anmeldung aus, danach mit neuem Kennwort an |
| R21 | V037 | B | `reset-to-last-known-good-config stack\|kea\|dns` vor und nach dem Stackstart | vorher klare Meldung, nachher Rückkehr zum Stand |

### 3.3 Secondary

| Fall | V | VM | Aktion | Erwartung |
| --- | --- | --- | --- | --- |
| S1 | V009 | B | `secondary` geführt und mit Argumenten | registriert, Zone per AXFR da, `dig` an der Secondary antwortet |
| S2 | V010 | B | Primary aus, `secondary --rotate` | Abbruch; DNS-Schleife an der Secondary ohne Lücke |
| S3 | V011 | B | falsches Token | Abbruch; Liste in der UI unverändert; laufende Secondary unberührt |
| S4 | V015 | B | S1 wiederholen, gleiche Antworten | Container-ID gleich |
| S5 | V030 | B | `--rotate` nach neuem Schlüssel am Primary | nur der DNS-Container neu |
| S6 | V030 | B | Umzug des alten Aufbaus `./<name>` nach `<state root>/secondary` | Zonendaten erhalten; alte Kopien erst nach dem nächsten Lauf weg |
| S7 | V030 | D+A | Secondary zieht von D nach A um, gleicher Name | in der UI ein Eintrag, neue Adresse |
| S8 | V032 | B | Strg-C nach der Registrierung, vor dem Start | nächster Lauf führt zu Ende; ein Eintrag |
| S9 | V005 | B | `secondary` auf einem Primary und umgekehrt | sofortiger Abbruch, nichts geändert |

### 3.4 Altbestände

| Fall | V | VM | Aktion | Erwartung |
| --- | --- | --- | --- | --- |
| M1 | V017 | D | 0.3.x Quickstart mit Daten, dann `update` | Volumes, Geheimnisse und Leases erhalten; altes Bündel nach Erfolg weg |
| M2 | V018 | B | 0.4.x (Code direkt in /opt/lancache-ng), dann `update` | neuer Aufbau mit `current`; Daten am alten Ort weiter benutzt |
| M3 | V017 | D | M1 mit Fehler im Gesundheitstest | Quickstart läuft wieder |

V038 ist kein VM-Fall; das leistet `docs/policy/setup-sh-audit.md`.

## 4. Protokoll je Fall

Commit, VM, Snapshot, Versionen (Kernel, Docker, Compose, bash), Aktion wortgetreu, rc, Ausgabe, Vergleich vorher/nachher, Ergebnis. Ablage: `evidence/raw/p11/<fall>-<vm>/`. Ein Fall ohne Protokoll gilt als nicht geprüft.

Reihenfolge: P1–P8, R1, R4, R3, R12, R14, R17–R20, S1–S9, R6–R11, R13, R15, R16, R21, R2, M1–M3. Nach jedem Fehlerfall zurück auf den Snapshot.
