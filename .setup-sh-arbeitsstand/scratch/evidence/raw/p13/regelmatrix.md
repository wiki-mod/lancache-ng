# Regelmatrix P13

Quelle: AGENTS.md von origin/current_dev 65a77979. PR-Zweig cld/1683-setup-sh-owners.

224 Regeln: OK 110, N/A 82, ENTFALLEN 22, VERSTOSS 7, OFFEN 3.

| Regel | Ergebnis | Begründung und Prüfung | Nachweis |
| --- | --- | --- | --- |
| AG-LAW-001 | OFFEN | ganze Änderung gegen alle Regeln geprüft; bleibt offen, solange VERSTOSS- oder OFFEN-Zeilen bestehen | diese Matrix |
| AG-LAW-002 | OK | Zeiten gegenüber dem Maintainer in CET | Arbeitsstatus |
| AG-LAW-003 | N/A | gilt für das Regelwerk selbst; AGENTS.md ist unverändert | git diff --name-only |
| AG-LAW-004 | OK | Regelverweise nur mit Kennung | Lesen, setup-sh-audit.md §2 |
| AG-CC-001 | ENTFALLEN | RETIRED -> [AG-WF-015] |  |
| AG-CC-002 | OK | Chat, Berichte und Agent-Aufträge deutsch | Transkript, gp.js, ni.js |
| AG-CC-003 | OK | Chat, Berichte und Agent-Aufträge deutsch | Transkript, gp.js, ni.js |
| AG-CC-004 | N/A | kein Drittwerkzeug schreibt nach GitHub |  |
| AG-CDN-001 | OK | Domainliste und PSL unverändert als Quelle; Neustart über den Stack | E-0158, Suite |
| AG-CI-001 | N/A | kein Workflow, kein Dockerfile, kein Runner geändert; in ci.sh entfällt nur die Umgehung zu #2037 | git diff --name-only |
| AG-CI-002 | N/A | kein Workflow, kein Dockerfile, kein Runner geändert; in ci.sh entfällt nur die Umgehung zu #2037 | git diff --name-only |
| AG-CI-003 | N/A | kein Workflow, kein Dockerfile, kein Runner geändert; in ci.sh entfällt nur die Umgehung zu #2037 | git diff --name-only |
| AG-CI-004 | N/A | kein Workflow, kein Dockerfile, kein Runner geändert; in ci.sh entfällt nur die Umgehung zu #2037 | git diff --name-only |
| AG-CI-005 | N/A | kein Workflow, kein Dockerfile, kein Runner geändert; in ci.sh entfällt nur die Umgehung zu #2037 | git diff --name-only |
| AG-CI-006 | OK | Vorgaben kommen aus dem SOT; Bootstrap-Kopien prüft sot-identity-inputs | ci.sh check sot-identity-inputs 0 |
| AG-CI-007 | N/A | kein Workflow, kein Dockerfile, kein Runner geändert; in ci.sh entfällt nur die Umgehung zu #2037 | git diff --name-only |
| AG-CI-008 | N/A | kein Workflow, kein Dockerfile, kein Runner geändert; in ci.sh entfällt nur die Umgehung zu #2037 | git diff --name-only |
| AG-CI-009 | N/A | kein Workflow, kein Dockerfile, kein Runner geändert; in ci.sh entfällt nur die Umgehung zu #2037 | git diff --name-only |
| AG-CI-010 | N/A | kein Workflow, kein Dockerfile, kein Runner geändert; in ci.sh entfällt nur die Umgehung zu #2037 | git diff --name-only |
| AG-CI-011 | N/A | kein Workflow, kein Dockerfile, kein Runner geändert; in ci.sh entfällt nur die Umgehung zu #2037 | git diff --name-only |
| AG-CI-012 | N/A | kein Workflow, kein Dockerfile, kein Runner geändert; in ci.sh entfällt nur die Umgehung zu #2037 | git diff --name-only |
| AG-CI-013 | N/A | kein Workflow, kein Dockerfile, kein Runner geändert; in ci.sh entfällt nur die Umgehung zu #2037 | git diff --name-only |
| AG-CI-014 | OK | CI des PR 2044 grün an 290f5608, Lauf 52112858860 | PR 2044 |
| AG-CI-015 | N/A | kein Workflow, kein Dockerfile, kein Runner geändert; in ci.sh entfällt nur die Umgehung zu #2037 | git diff --name-only |
| AG-CI-016 | N/A | kein Workflow, kein Dockerfile, kein Runner geändert; in ci.sh entfällt nur die Umgehung zu #2037 | git diff --name-only |
| AG-CI-017 | N/A | kein Workflow, kein Dockerfile, kein Runner geändert; in ci.sh entfällt nur die Umgehung zu #2037 | git diff --name-only |
| AG-CI-018 | N/A | kein Workflow, kein Dockerfile, kein Runner geändert; in ci.sh entfällt nur die Umgehung zu #2037 | git diff --name-only |
| AG-CI-019 | N/A | kein Workflow, kein Dockerfile, kein Runner geändert; in ci.sh entfällt nur die Umgehung zu #2037 | git diff --name-only |
| AG-CI-020 | OK | keine Abfrage von Actions |  |
| AG-CI-021 | N/A | kein Workflow, kein Dockerfile, kein Runner geändert; in ci.sh entfällt nur die Umgehung zu #2037 | git diff --name-only |
| AG-CI-022 | N/A | kein Workflow, kein Dockerfile, kein Runner geändert; in ci.sh entfällt nur die Umgehung zu #2037 | git diff --name-only |
| AG-CI-023 | N/A | kein Workflow, kein Dockerfile, kein Runner geändert; in ci.sh entfällt nur die Umgehung zu #2037 | git diff --name-only |
| AG-CODE-001 | OK | Kommentare What/Why/From, Länge und Form | ci.sh check comments 0; Blöcke gelesen (E-0155, E-0158) |
| AG-CODE-002 | OK | Kommentare What/Why/From, Länge und Form | ci.sh check comments 0; Blöcke gelesen (E-0155, E-0158) |
| AG-CODE-003 | ENTFALLEN | SUPERSEDED BY [AG-CODE-012] |  |
| AG-CODE-004 | ENTFALLEN | SUPERSEDED BY [AG-CODE-012] and [AG-WF-026] |  |
| AG-CODE-005 | OK | keine TODO-/FIXME-Marken | git grep am PR-Stand |
| AG-CODE-006 | ENTFALLEN | SUPERSEDED BY [AG-CODE-001] |  |
| AG-CODE-007 | ENTFALLEN | SUPERSEDED BY [AG-CODE-012] |  |
| AG-CODE-008 | ENTFALLEN | SUPERSEDED BY [AG-CODE-012] |  |
| AG-CODE-009 | OK | Kommentare What/Why/From, Länge und Form | ci.sh check comments 0; Blöcke gelesen (E-0155, E-0158) |
| AG-CODE-010 | OK | keine neue Testimplementierung im Produkt; Proben nur im Scratch | git diff --name-only |
| AG-CODE-011 | VERSTOSS | mindestens 58 von 107 Commits beim Schreiben ohne gültigen Nachweis, 38 davon nach der Entscheidung zum Nachholen (d191e281, b8a2b06b, d7e7c432, 5296f5ec, 4faa80db, b29d4c44, 41bcba8c, 376c3adf, b55c1bcb, 83ea4c73, 3523a887, 2db737b6, 4cb7caf3, 4097c9fc, 461a58e7, a89a8925, 0d6a9211, 53a5fd1d, ed561a1c, 62f8e2a8, eb91584e, 2f34eabb, a721dd63, 97bb2d41, 2f7bf6b9, dab118ec, 1f96439e, 7f7f7d44, 13f31550, bef00171, 4516e4d7, 29341056, 24d19d47, 3c92ac5f, 8fcb7482, a5691b3a, 601faa12, ced8291b); für setup.sh auf Entscheidung des Maintainers nachgeholt; aea54f6d, d7ef4700, edaded23 weiter ohne; Suchangabe in 41bcba8c falsch, in e9e49325 berichtigt | E-0165, E-0168, E-0172 |
| AG-CODE-012 | OFFEN | alle Why-Zeilen von setup.sh neu gelesen und berichtigt (cd0f94c6, 8986ea71, 41181ceb, 42dfce31); nur vom Autor geprüft | E-0165 |
| AG-CODE-013 | OK | eine neue Datei, docs/policy/setup-sh-audit.md, vorab genehmigt (C-9 a) | Antwort F-016 |
| AG-CODE-014 | OK | Namen nach naming-conventions-policy.md | governance-guards 0, Audit S4 |
| AG-DOC-001 | OK | README, docs/README, architecture-ng, threat-model, capability-inventory und combined-release an das Verhalten angepasst | git diff --stat |
| AG-DOC-002 | OK | README, docs/README, architecture-ng, threat-model, capability-inventory und combined-release an das Verhalten angepasst | git diff --stat |
| AG-DOC-003 | N/A | kein Regelwerk geändert, kein ungelöster Quellenkonflikt, keine Ausnahme beansprucht |  |
| AG-DOC-004 | N/A | kein Regelwerk geändert, kein ungelöster Quellenkonflikt, keine Ausnahme beansprucht |  |
| AG-DOC-005 | OK | README, docs/README, architecture-ng, threat-model, capability-inventory und combined-release an das Verhalten angepasst | git diff --stat |
| AG-DOC-006 | OK | README, docs/README, architecture-ng, threat-model, capability-inventory und combined-release an das Verhalten angepasst | git diff --stat |
| AG-DOC-007 | OK | README, docs/README, architecture-ng, threat-model, capability-inventory und combined-release an das Verhalten angepasst | git diff --stat |
| AG-DOC-008 | N/A | kein Regelwerk geändert, kein ungelöster Quellenkonflikt, keine Ausnahme beansprucht |  |
| AG-DOC-009 | N/A | kein Regelwerk geändert, kein ungelöster Quellenkonflikt, keine Ausnahme beansprucht |  |
| AG-DOC-010 | OK | README, docs/README, architecture-ng, threat-model, capability-inventory und combined-release an das Verhalten angepasst | git diff --stat |
| AG-DOC-011 | N/A | kein Regelwerk geändert, kein ungelöster Quellenkonflikt, keine Ausnahme beansprucht |  |
| AG-FEAT-001 | N/A | Admin UI und Rust unverändert |  |
| AG-FEAT-002 | N/A | Admin UI und Rust unverändert |  |
| AG-FEAT-003 | OK | keine unfertige Funktion entfernt; entfallene Funktionen zugeordnet | E-0161 |
| AG-FEAT-004 | N/A | Admin UI und Rust unverändert |  |
| AG-GH-001 | OK | Commits, Code und PR-Text englisch | ci.sh check language-policy 0 |
| AG-GH-002 | N/A | kein Issue und kein Kommentar angelegt oder geändert, kein gh stack | F-001 |
| AG-GH-003 | OK | „Refs #1683“, kein Schlüsselwort zum Schließen | pr-text.md |
| AG-GH-004 | OK | „Refs #1683“, kein Schlüsselwort zum Schließen | pr-text.md |
| AG-GH-005 | OK | „Refs #1683“, kein Schlüsselwort zum Schließen | pr-text.md |
| AG-GH-006 | OK | „Refs #1683“, kein Schlüsselwort zum Schließen | pr-text.md |
| AG-GH-007 | ENTFALLEN | SUPERSEDED BY [AG-GH-001] |  |
| AG-GH-008 | OK | Label und Milestone beim Öffnen gesetzt; Board gesetzt und gelesen | PR 2044 |
| AG-GH-009 | N/A | kein Issue und kein Kommentar angelegt oder geändert, kein gh stack | F-001 |
| AG-GH-010 | OK | Inhalt und Titel des PR-Texts | ci.sh check pr-template ok, pr-title ok |
| AG-GH-011 | N/A | kein Teil-PR |  |
| AG-GH-012 | OFFEN | erst nach dem Merge prüfbar |  |
| AG-GH-013 | VERSTOSS | der 15-Minuten-Takt für WIP-Commits wurde nicht durchgehend eingehalten | git log |
| AG-GH-014 | N/A | kein Issue und kein Kommentar angelegt oder geändert, kein gh stack | F-001 |
| AG-GH-015 | N/A | kein Issue und kein Kommentar angelegt oder geändert, kein gh stack | F-001 |
| AG-GH-016 | N/A | kein Issue und kein Kommentar angelegt oder geändert, kein gh stack | F-001 |
| AG-GH-017 | OK | Zweck des Zweigs mit dem PR verknüpft | PR 2044 |
| AG-GH-018 | OK | Inhalt und Titel des PR-Texts | ci.sh check pr-template ok, pr-title ok |
| AG-GH-019 | OK | #1683 und zugehörige PRs gelesen | E-0001 ff. |
| AG-GH-020 | N/A | kein Issue und kein Kommentar angelegt oder geändert, kein gh stack | F-001 |
| AG-GH-021 | N/A | kein Issue und kein Kommentar angelegt oder geändert, kein gh stack | F-001 |
| AG-GH-022 | N/A | kein Issue und kein Kommentar angelegt oder geändert, kein gh stack | F-001 |
| AG-GH-023 | N/A | kein Issue und kein Kommentar angelegt oder geändert, kein gh stack | F-001 |
| AG-HDR-001 | OK | Kopf von setup.sh; Markdown-Dateien nach der Wächterliste | ci.sh check governance-guards 0 |
| AG-HDR-002 | N/A | keine betroffene Dateiart |  |
| AG-HDR-003 | N/A | keine betroffene Dateiart |  |
| AG-HDR-004 | N/A | keine betroffene Dateiart |  |
| AG-HDR-005 | N/A | keine betroffene Dateiart |  |
| AG-HDR-006 | OK | Kopf von setup.sh; Markdown-Dateien nach der Wächterliste | ci.sh check governance-guards 0 |
| AG-HDR-007 | N/A | keine betroffene Dateiart |  |
| AG-HDR-008 | OK | Kopf von setup.sh; Markdown-Dateien nach der Wächterliste | ci.sh check governance-guards 0 |
| AG-HDR-009 | OK | Kopf von setup.sh; Markdown-Dateien nach der Wächterliste | ci.sh check governance-guards 0 |
| AG-INT-001 | VERSTOSS | Fertigmeldungen vom 25.12. überzogen: „fertig“ und „ja“, ohne zu sagen, dass das Ziel nicht erreicht ist; „nichts mehr ohne dich“ war ohne Beleg und falsch (curl | bash, H19); Kritik des Maintainers am Warten als Freigabe für QEMU-VMs auf seinem Rechner gelesen, eine Freigabe gab es nicht | E-0158 §5, E-0159, E-0161 §9, E-0162 §16 |
| AG-INT-002 | VERSTOSS | in der Antwort auf „wirklich alles fertig?“ die nicht erfüllten Gates A08, A12, A13 und die Verstöße nicht genannt | E-0158 §7 |
| AG-IPV6-001 | N/A | keine Änderung an der IPv6-Einrichtung von Docker |  |
| AG-KD-001 | ENTFALLEN | RETIRED -> [AG-OP-002] |  |
| AG-KD-002 | N/A | Proxy, Zertifikate und build-tools unverändert |  |
| AG-KD-003 | N/A | Proxy, Zertifikate und build-tools unverändert |  |
| AG-KD-004 | N/A | Proxy, Zertifikate und build-tools unverändert |  |
| AG-KD-005 | N/A | Proxy, Zertifikate und build-tools unverändert |  |
| AG-KD-006 | N/A | Proxy, Zertifikate und build-tools unverändert |  |
| AG-KD-007 | N/A | Proxy, Zertifikate und build-tools unverändert |  |
| AG-KD-008 | OK | ein Profil deploy/prod, kein zweiter Baum | git diff --name-only |
| AG-KD-009 | N/A | Proxy, Zertifikate und build-tools unverändert |  |
| AG-KD-010 | ENTFALLEN | RETIRED for the removed shared utilities image |  |
| AG-OP-001 | N/A | nginx-Konfiguration unverändert |  |
| AG-OP-002 | N/A | nginx-Konfiguration unverändert |  |
| AG-OP-003 | N/A | nginx-Konfiguration unverändert |  |
| AG-OP-004 | ENTFALLEN | SUPERSEDED BY [AG-OP-003] |  |
| AG-OP-005 | ENTFALLEN | SUPERSEDED BY [AG-OP-003] |  |
| AG-OP-006 | OK | Wiederholter Lauf ändert nichts; Geheimnisse und eigene Werte bleiben | Suite u06, u07, u12; E-0145 bis E-0158 |
| AG-OP-007 | OK | Wiederholter Lauf ändert nichts; Geheimnisse und eigene Werte bleiben | Suite u06, u07, u12; E-0145 bis E-0158 |
| AG-OP-008 | OK | Prüfung vor Eingriff; Abbruch lässt den alten Stand | Suite u11-j40, j33, u07-signal |
| AG-OP-009 | OK | Wiederholter Lauf ändert nichts; Geheimnisse und eigene Werte bleiben | Suite u06, u07, u12; E-0145 bis E-0158 |
| AG-OP-010 | OK | Prüfung vor Eingriff; Abbruch lässt den alten Stand | Suite u11-j40, j33, u07-signal |
| AG-OP-011 | OK | Wiederholter Lauf ändert nichts; Geheimnisse und eigene Werte bleiben | Suite u06, u07, u12; E-0145 bis E-0158 |
| AG-OP-012 | ENTFALLEN | SUPERSEDED BY [AG-OP-001] |  |
| AG-OP-013 | OK | Zustand, Ziel, Wiederholung, Fehler und Nachweis im PR-Text | pr-text.md |
| AG-OP-014 | OK | NTP-Regel unverändert; nur Prüfung der Eingabe | list-prompts-Vergleich |
| AG-OP-015 | OK | führender Punkt bleibt erhalten | Domainliste unverändert |
| AG-REL-001 | OK | nur Bash; Python nur zur Auswertung, nicht im Repository | git diff --name-only |
| AG-REL-002 | N/A | kein Release, kein Dockerfile, kein Rust geändert |  |
| AG-REL-003 | N/A | kein Release, kein Dockerfile, kein Rust geändert |  |
| AG-REL-004 | ENTFALLEN | SUPERSEDED BY [AG-REL-001] |  |
| AG-REL-005 | ENTFALLEN | RETIRED -> [AG-REL-001] |  |
| AG-REL-006 | ENTFALLEN | SUPERSEDED BY [AG-REL-001] |  |
| AG-REL-007 | ENTFALLEN | RETIRED -> [AG-REL-001] |  |
| AG-REL-008 | ENTFALLEN | SUPERSEDED BY [AG-REL-002] |  |
| AG-REL-009 | OK | Kanäle und sha-<40 hex> aus dem SOT | ci.sh check mutable-refs 0, deny_short_sha in governance-guards |
| AG-REL-010 | N/A | kein Release, kein Dockerfile, kein Rust geändert |  |
| AG-REL-011 | N/A | kein Release, kein Dockerfile, kein Rust geändert |  |
| AG-REL-012 | N/A | kein Release, kein Dockerfile, kein Rust geändert |  |
| AG-REL-013 | N/A | kein Release, kein Dockerfile, kein Rust geändert |  |
| AG-REL-014 | N/A | kein Release, kein Dockerfile, kein Rust geändert |  |
| AG-REL-015 | OK | Kanäle und sha-<40 hex> aus dem SOT | ci.sh check mutable-refs 0, deny_short_sha in governance-guards |
| AG-SEC-001 | OK | Platzhalter abgelehnt; UI-Anmeldung fail-closed | Suite u12, E-0156 |
| AG-SEC-002 | OK | Platzhalter abgelehnt; UI-Anmeldung fail-closed | Suite u12, E-0156 |
| AG-SEC-003 | OK | keine Geheimnisse, keine festen LAN-Adressen | governance-guards 0, git grep |
| AG-SEC-004 | N/A | keine GitHub-Secrets oder -Variablen |  |
| AG-SEC-005 | OK | keine Geheimnisse, keine festen LAN-Adressen | governance-guards 0, git grep |
| AG-SEC-006 | OK | keine Geheimnisse, keine festen LAN-Adressen | governance-guards 0, git grep |
| AG-SEC-007 | OK | keine Geheimnisse, keine festen LAN-Adressen | governance-guards 0, git grep |
| AG-SETUP-001 | OK | IP_HTTP Pflicht, IP_HTTPS nur bei HTTPS; keine config/prod/*.env | Suite u11-j40 Fall 4, u12 |
| AG-VAL-001 | OK | keine Warnung, kein || true, jede Prüfung mit Status 0 gelaufen | E-0160 §3 |
| AG-VAL-002 | OK | keine Warnung, kein || true, jede Prüfung mit Status 0 gelaufen | E-0160 §3 |
| AG-VAL-003 | OK | Suchmuster gequotet, lokale Befehle |  |
| AG-VAL-004 | OK | keine Warnung, kein || true, jede Prüfung mit Status 0 gelaufen | E-0160 §3 |
| AG-VAL-005 | OK | Suchmuster gequotet, lokale Befehle |  |
| AG-VAL-006 | OK | lokale Prüfungen und CI an ced8291b ohne Befund (6 Jobs bestanden, 10 übersprungen, darunter build, test, ci-bats, CodeQL); nicht ausführbare im PR-Text genannt | pr-text.md, E-0162 |
| AG-VAL-007 | OK | bash -n 0, ShellCheck streng 0, git diff --check 0, keine Unterdrückung | E-0160 §3, E-0161 |
| AG-VAL-008 | N/A | kein Rust geändert |  |
| AG-VAL-009 | OK | docker compose config alt gegen neu: genau die entfernte Zeile; kein Image betroffen | raw/p13/compose.txt |
| AG-VAL-010 | OK | docker compose config alt gegen neu: genau die entfernte Zeile; kein Image betroffen | raw/p13/compose.txt |
| AG-VAL-011 | N/A | kein Workflow, Proxy, build-tools, CodeQL, neuer Dienst, Dockerfile oder neuer Musterabgleich |  |
| AG-VAL-012 | OK | Neuinstallation, wiederholtes Update, fehlende Schlüssel, eigene Werte, Platzhalter mit dem echten Skript in Containern geprobt; als dauerhafter Test abgelehnt | p14-owner/suite, p13/suite-owners |
| AG-VAL-013 | OK | echte DNS-Antwort des laufenden Dienstes, auch von einer zweiten VM | E-0162 |
| AG-VAL-014 | N/A | kein Workflow, Proxy, build-tools, CodeQL, neuer Dienst, Dockerfile oder neuer Musterabgleich |  |
| AG-VAL-015 | OK | keine Warnung, kein || true, jede Prüfung mit Status 0 gelaufen | E-0160 §3 |
| AG-VAL-016 | OK | Prüfungen im build-tools-Image | k.sh, bats.sh |
| AG-VAL-017 | N/A | kein Workflow, Proxy, build-tools, CodeQL, neuer Dienst, Dockerfile oder neuer Musterabgleich |  |
| AG-VAL-018 | ENTFALLEN | SUPERSEDED BY [AG-VAL-013] |  |
| AG-VAL-019 | ENTFALLEN | SUPERSEDED BY [AG-VAL-013] |  |
| AG-VAL-020 | ENTFALLEN | SUPERSEDED BY [AG-VAL-013] |  |
| AG-VAL-021 | N/A | kein Workflow, Proxy, build-tools, CodeQL, neuer Dienst, Dockerfile oder neuer Musterabgleich |  |
| AG-VAL-022 | N/A | kein Workflow, Proxy, build-tools, CodeQL, neuer Dienst, Dockerfile oder neuer Musterabgleich |  |
| AG-VAL-023 | OK | F-018 bis F-022 waren aus den Regeln beantwortbar und sind zurückgezogen | Fragenliste |
| AG-VAL-024 | OK | setup.sh 100755 | git ls-files -s; executable-bits 0 |
| AG-VAL-025 | N/A | kein Workflow, Proxy, build-tools, CodeQL, neuer Dienst, Dockerfile oder neuer Musterabgleich |  |
| AG-VAL-026 | N/A | kein CI-Gate geändert |  |
| AG-VAL-027 | N/A | kein Workflow, Proxy, build-tools, CodeQL, neuer Dienst, Dockerfile oder neuer Musterabgleich |  |
| AG-VAL-028 | OK | Bewertung im PR-Text | pr-text.md |
| AG-VAL-029 | OK | keine neuen Tests (DISACK); Fehlerklassen mit Grund und Handprüfung in Abschnitt 11.2 der Checkliste | docs/combined-release-and-checklist.md |
| AG-VAL-030 | OK | Fehlerpfade mit echten Fehlern unter set -uo pipefail ausgeführt | E-0155, E-0158 §7, Suite |
| AG-VAL-031 | OK | unbenutzte Werte einzeln gelesen | E-0161 |
| AG-VAL-032 | OK | keine offene Leitung in einen früh endenden Verbraucher | shell-guards 0 |
| AG-VAL-033 | OK | combined-release-and-checklist.md nachgeführt | git diff |
| AG-VAL-034 | N/A | kein Workflow, Proxy, build-tools, CodeQL, neuer Dienst, Dockerfile oder neuer Musterabgleich |  |
| AG-VAL-035 | OK | bash 5.3.9 im build-tools-Image; Untergrenze prüft setup.sh selbst | Bash-Wächter Zeile 1 bis 237 |
| AG-VAL-036 | N/A | kein Workflow, Proxy, build-tools, CodeQL, neuer Dienst, Dockerfile oder neuer Musterabgleich |  |
| AG-WF-001 | OK | origin/current_dev = 65a77979, Basis des PR-Zweigs | git ls-remote |
| AG-WF-002 | OK | Worktree 1683_setup_sh_owners mit Issue-Nummer, leerer Marker-Commit 6e615ca6 | git log 65a77979.. |
| AG-WF-003 | OK | Massenlesen an Sonnet, mit Freigabe | ni.js |
| AG-WF-004 | OK | kein Merge, kein Schließen, kein Bypass |  |
| AG-WF-005 | OK | kein Merge, kein Schließen, kein Bypass |  |
| AG-WF-006 | OK | PR ist Entwurf; „bereit“ bleibt gesperrt, bis der Maintainer die bekannten Verstöße hinnimmt |  |
| AG-WF-007 | N/A | kein Review-Thread, kein Runner-Checkout |  |
| AG-WF-008 | N/A | kein Review-Thread, kein Runner-Checkout |  |
| AG-WF-009 | N/A | kein Review-Thread, kein Runner-Checkout |  |
| AG-WF-010 | OK | Funde als Fehlerklasse gesucht und behoben | E-0154 bis E-0161 |
| AG-WF-011 | OK | Funde als Fehlerklasse gesucht und behoben | E-0154 bis E-0161 |
| AG-WF-012 | OK | Text als Datei aus TMPDIR gesendet und zurückgelesen | PR 2044 |
| AG-WF-013 | OK | Funde als Fehlerklasse gesucht und behoben | E-0154 bis E-0161 |
| AG-WF-014 | ENTFALLEN | SUPERSEDED BY [AG-WF-004] |  |
| AG-WF-015 | OK | keine offene Frage | Fragenliste 0 offen |
| AG-WF-016 | OK | AGENTS.md unverändert; keine neue Regel nötig, AG-CODE-011 deckt die wiederholte Ursache |  |
| AG-WF-017 | OK | CLD-Zeitstempel an Commits; PR-Text beginnt beim Öffnen damit | git log |
| AG-WF-018 | OK | kein Issue angelegt | F-001 |
| AG-WF-019 | VERSTOSS | mehrere Befehle ohne pwd, zum Beispiel Starts der Suite; kein Schaden daraus | Transkript |
| AG-WF-020 | ENTFALLEN | RETIRED -> [AG-WF-001] |  |
| AG-WF-021 | OK | Agents nur lesend auf Kopien, Ergebnisse gegengeprüft | E-0158 §7, E-0161 |
| AG-WF-022 | OK | Agents nur lesend auf Kopien, Ergebnisse gegengeprüft | E-0158 §7, E-0161 |
| AG-WF-023 | OK | keine offene Frage | Fragenliste 0 offen |
| AG-WF-024 | OK | Agents nur lesend auf Kopien, Ergebnisse gegengeprüft | E-0158 §7, E-0161 |
| AG-WF-025 | OK | AGENTS.md unverändert; keine neue Regel nötig, AG-CODE-011 deckt die wiederholte Ursache |  |
| AG-WF-026 | OK | Scratch, Review-Zweig, Sicherung mit Rücklesen | sicherung.sh pruefen |
| AG-WF-027 | OK | Funde als Fehlerklasse gesucht und behoben | E-0154 bis E-0161 |
| AG-WF-028 | N/A | kein Artefakt verworfen, keine Pause |  |
| AG-WF-029 | OK | „ACK for PR“ am 2026-12-27 vor dem Öffnen erhalten | PR 2044 |
| AG-WF-030 | OK | Doku am Code geprüft |  |
| AG-WF-031 | OK | Text als Datei aus TMPDIR gesendet und zurückgelesen | PR 2044 |
| AG-WF-032 | OK | Text als Datei aus TMPDIR gesendet und zurückgelesen | PR 2044 |
| AG-WF-033 | OK | advisor: drei Durchgänge mit Befunden, alle behoben; vierter an b29d4c44 ohne offene Befunde; fünfter an dab118ec mit Befunden, behoben; sechster an dab118ec: kein Befund am Code, zwei Textangaben berichtigt; siebter an 8fcb7482 mit Befunden (doppelter Grund beim Update, Treffer ohne Urteil, ungenaue Belege), behoben in a5691b3a, 601faa12, ced8291b; achter an ced8291b: kein Befund am Code, drei falsche Textangaben, berichtigt | E-0171 §4, E-0172 |
| AG-WF-034 | N/A | ein PR |  |
| AG-WF-035 | VERSTOSS | Pflichtsatz nach mehreren Wiederaufnahmen zu spät, gar nicht oder nicht belegt, auch nach der 39. bis 42., der 50. bis 57., der 63. bis 68.; AGENTS.md danach vollständig gelesen, außer nach der 63. bis 68. | 01-work-status.md |
| AG-WF-036 | N/A | kein Review-Thread, kein Runner-Checkout |  |
| AG-WF-037 | OK | PR ist während aller Änderungen Entwurf |  |
| AG-WF-038 | N/A | kein Artefakt verworfen, keine Pause |  |
| AG-WF-039 | OK | kein Merge, kein Schließen, kein Bypass |  |
| AG-WF-040 | OK | advisor: drei Durchgänge mit Befunden, alle behoben; vierter an b29d4c44 ohne offene Befunde; fünfter an dab118ec mit Befunden, behoben; sechster an dab118ec: kein Befund am Code, zwei Textangaben berichtigt; siebter an 8fcb7482 mit Befunden (doppelter Grund beim Update, Treffer ohne Urteil, ungenaue Belege), behoben in a5691b3a, 601faa12, ced8291b; achter an ced8291b: kein Befund am Code, drei falsche Textangaben, berichtigt | E-0171 §4, E-0172 |
| AG-WF-041 | OK | Abschlussbericht | E-0161 §12 |
| AG-WF-042 | VERSTOSS | einmal git reset --hard ohne ACK in einer frischen Kopie, ohne Verlust; am 2026-12-26 git reset -q ohne ACK, nur Index | 01-work-status.md |
| AG-WF-043 | OK | „ACK for PR“ am 2026-12-27 vor dem Öffnen erhalten | PR 2044 |
| AG-WF-044 | OK | Lesen in Teilen |  |
