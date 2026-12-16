# 00 Baseline – setup.sh-Auftrag (P-028)

Erstellt: 2026-12-04 13:35 CET

## Inventurbasis (gepinnt)
| Feld | Wert |
|---|---|
| Repository | wiki-mod/lancache-ng |
| Branch | cld/1683-multi-domain-dns (Head von PR #2019, OPEN, Ziel current_dev) |
| Commit | e265117cadd6d38cd201c3c2af1d0569d1b9dbfe |
| Pfad | setup.sh |
| Blob | 42d7557843df1c7caa97d4917dd9741d6a77536d |
| sha256 | 526a8b469dbe61d7343273db107b9750407fbd41c413c9a05fb7398942c7ca83 |
| Lokale Kopie | baseline/setup.sh (chmod 444); alle Zeilennummern beziehen sich NUR auf diese Kopie |
| Zeilen | 11438 (LF-terminiert, letztes Byte \n, keine künstliche Leerzeile) |

Begründung der Basis: Auftrag §3.3/D03 (Zielbasis #2019 inkl. #2020); #2019 Scope Boundaries: "remaining duplicates in setup.sh (work list P-028; maintainer decision 2026-12-03: own setup.sh audit after this PR)"; PR #2021 (gemergt in diesen Branch, 2026-11-26) hat setup.sh bereits umgebaut (+2176/-1756).

## Vergleichsstände
| Ref | Commit | setup.sh-Blob |
|---|---|---|
| current_dev | 46b822cf832e5afa93d36109f7b185a918b74a5c | c7849d70c2ec2f35e948c96dc3e58ac02c4d2aac (10484 Zeilen; Auftrag §2 nennt 10.485 Segmente / 386 Funktionen – gilt NICHT für die Inventurbasis) |
| master | 6cd04bc122406e6047304284a26186ee7cec42bd | nicht erhoben |

Hinweis: Kandidatennamen aus Auftrag §6.4 stammen von current_dev; nach #2021 existieren viele nicht mehr. §6.4 ist keine Abarbeitungsliste.

## Regelstand
AGENTS.md current_dev 46b822cf, Blob ec785d4703b7dc269524897b6b2ca7f2f5d1063f, vollständig gelesen (E-0000). #2019 ändert AGENTS.md (+/-4, u. a. [AG-SETUP-001]: IP_HTTPS nur bei HTTPS) – vor Umsetzung die Fassung der Umsetzungsbasis lesen.

## Wiederaufnahme-Prüfung (vor jeder Weiterarbeit)
1. git fetch; git rev-parse origin/cld/1683-multi-domain-dns:setup.sh == Blob oben?
2. Falls nicht: Diff gegen Baseline, betroffene Inventar-Bereiche als STALE markieren.
3. Status von PR #2019 (Merge?) prüfen.

## Nachtrag 2026-12-04 14:24 CET: #2019 gemergt
- PR #2019 MERGED 2026-12-04 14:06:43 CET (GitHub mergedAt 13:06:43Z, umgerechnet mit `TZ=Europe/Berlin date -d`), Merge-Commit 37921576e8fef2ac73365dc2116e254d421c20f8. Branch cld/1683-multi-domain-dns ist auf dem Remote gelöscht (`git fetch` meldet "couldn't find remote ref").
- origin/current_dev = 37921576 (Fetch 14:24 CET). `origin/current_dev:setup.sh` = 42d7557843df1c7caa97d4917dd9741d6a77536d = Inventurbasis. Die Basis ist damit current_dev; kein Bereich STALE.
- Regelstand: origin/current_dev:AGENTS.md = e1f693380700502d0d3ecc7d28e7b1acc1a5d5b6. Diff gegen ec785d47 nur [AG-CI-011] und [AG-SETUP-001] (IP_HTTPS nur bei HTTPS-Modus). Lokaler Main-Checkout steht auf 46b822cf (nur gelesen, nicht verändert); die Regeltexte wurden per `git diff HEAD origin/current_dev` nachgelesen. CLAUDE.md, .github/AGENTS.md, .github/agent-dispatch-checklist.md unverändert.
- Wiederaufnahme-Prüfung ab jetzt: Schritt 1 gegen `origin/current_dev:setup.sh` statt gegen den gelöschten Branch; Schritt 3 entfällt.
