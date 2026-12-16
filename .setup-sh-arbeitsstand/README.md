# Arbeitsstand setup.sh-Konsolidierung (Review-Branch)

Dieser Ordner ist nur für die laufende Prüfung durch den Maintainer da.
Er wird vor dem Öffnen eines PR entfernt und ist kein Produktbestandteil.

| Ordner | Inhalt |
| --- | --- |
| `scratch/` | committeter Stand des Scratch-Repos (Status, Inventar, Nachweise E-xxxx, Fragenliste, Audit-Entwurf) |
| `scratch/01-work-status.md` | Einstieg: Phasenstand P00–P14, offene Punkte, Blocker |
| `scratch/evidence/` | ein Nachweis je Lesevorgang/Probe; `raw/` enthält Rohdaten |
| `werkzeuge/arbeit/` | interne Analyse-Skripte (z. B. `errexit_reach.py`) |
| `werkzeuge/proben/` | Probenskripte (laufen im build-tools-Image mit `--rm --network none`) |

Stand der Umsetzung: An `setup.sh` selbst ist noch nichts geändert.
Die Umsetzung (P09) wartet laut Auftrag auf die P08-Freigabe.
Bisher gibt es Analyse, Owner-Untersuchung (AG-CODE-011) und Proben.
Codeänderungen an `setup.sh` erscheinen später als eigene Commits auf diesem Branch.

Aktualisiert wird der Ordner über `werkzeuge/arbeitsstand_sync.sh`.
