# Maintainer-Aussage 2026-12-05 (Chat, ca. 11:57 CET) – Brainstorming, rein informativ

Status: ausdrücklich als Brainstorming und rein informativ bezeichnet, per Spracheingabe diktiert (Wortlaut evtl. nicht 1:1). **Keine Freigabe und keine Entscheidung im Sinne von AG-WF-029.** Sinngemäß festgehalten, damit es den Chat überdauert (AG-WF-026); maßgeblich für den Abgleich in capability/equiv_group/owner_candidate und für den Rückbauplan (P03 ff.).

## Ursprüngliche Absicht hinter setup.sh
1. **Ein Installationsweg.** Primary, Secondary (und künftig weitere Rollen) laufen intern über denselben Installationsweg. Unterschieden wird nur anhand der Argumente, was danach zusätzlich passiert. Für den Secondary wird nicht noch einmal dasselbe geschrieben wie für den Primary.
2. **Wiederverwendbare Bausteine:** Konfiguration lesen, Konfiguration schreiben, Textanzeige über eine Funktion. Jede Funktion ist zuerst definiert nach dem, was sie tut. Das ist die Grundidee von AG-CODE-011.
3. **Geltungsbereich von AG-CODE-011 für diese Arbeit:** setup.sh als eigene Einheit, also Duplikate innerhalb von setup.sh. Kein Wühlen in fremden Dateien des Repos. Grund: setup.sh muss konvergent und idempotent sein und vollständig selbst laufen, bevor es den Rest aus dem Repo geholt hat.
4. **Zweck:** die Kundendatei, mit der der Stack installiert, konfiguriert, verändert und deinstalliert wird, und mit der sich im Fehlerfall ein Fehlerlog für ein Issue erstellen lässt.
5. **Paketinstallation:** keine vielen Listen mit doppelten Einträgen. Eine Abfrage stellt fest, welches System vorliegt und was gebraucht wird. Unterschiede der Paketnamen je Distribution werden nur dort unterschieden, wo sie bestehen; gleiche Namen werden wiederverwendet.
6. **Grundsatz „feststellen, prüfen, sichern, erst dann handeln“:**
   - zuerst lesen und prüfen, ohne Aktion, die den Stack gefährdet;
   - dann den Stand sichern (Backup);
   - erst wenn die Vorprüfungen positiv sind, den Stack für die weiteren Aktionen abschalten.
   - Der Stack bleibt bis zum letzten möglichen Punkt erreichbar.
   - Bei einer Neuinstallation gelten dieselben Vorprüfungen, weil ein ungenutzter Altbestand Probleme machen kann.
   - Eine prüfende Lesung ändert nichts, sonst würde sie auch den Stand verändern, den das Backup sichern soll.
7. **Leser und Schreiber getrennt:** Der Leser prüft, ob alles da ist und funktioniert. Erst danach entscheidet das Skript über die Änderung.
8. **Erwartung des Maintainers (Vermutung, nicht belegt):** Werden die Doppelungen konsequent entfernt, schrumpft setup.sh deutlich.

## Hinweise und Fragen des Maintainers
- **Secondary:** Er hat den Eindruck, der Secondary-Pfad sei (zumindest in alten Versionen) als vollständige Kopie dazugeschrieben worden, statt die Funktionen zu erweitern. Außerdem deaktiviere er zuerst den Stack, prüfe dann und schreibe schon vorher. → Verdacht, im Code zu prüfen (Reihenfolge der Wirkungen in cmd_secondary I-0438 und dessen Hülle).
- **reset-to-last-known-good-config:** Warum kommt es aus der CI? Es müsste eine native Funktion sein. Die Änderungen der KI an setup.sh beim Schreiben von CI 2.0 sind nicht nachvollziehbar, weil sie ohne Nachvollziehbarkeit gemergt wurden.

## Abgleich mit dem Code (Stand Baseline 42d7557, nur was bisher belegt ist)
- reset-to-last-known-good-config **ist** ein nativer Befehl von setup.sh (Dispatcher I-0444 Zeile 10440–10441 → cmd_reset_to_last_known_good_config I-0395). Die CI ruft ihn nur auf: `.github/scripts/ci.bats` 494–509 `_ci_validate_setup_rollback` startet `setup.sh reset-to-last-known-good-config <dienst> <dir> … --yes` als Test der dns- und Kea-Rückrollung (`raw/p2-extern-stellen.txt`). Ob setup.sh Code enthält, der nur der CI dient, ist offen (Prüfpunkt 4, Spalte capability).
- Einen Befehl zum **Deinstallieren** gibt es in setup.sh nicht: `grep -n -i -E 'uninstall|deinstall|remove the stack|purge' baseline/setup.sh` rc 1 (keine Treffer), und die Befehlsliste in print_usage und im Dispatcher enthält keinen. → Abweichung von der Absicht (Punkt 4), Produktentscheidung des Maintainers; Kandidat für die Fragenliste nach den elf Hürden.
