def r(p,ps):
    s=open(p,encoding='utf-8',newline='').read()
    for a,b in ps: assert s.count(a)==1,(p,s.count(a),a[:70]); s=s.replace(a,b)
    open(p,'w',encoding='utf-8',newline='').write(s)
NEU='''## Stand heute (2026-12-27, 17:00 CET)

Dieser Abschnitt ist neu. **Alles ab „Kurzfassung“ ist der Stand vom 05.12.2026 und überholt.** Der Bericht wurde dazwischen 22 Tage nicht fortgeschrieben.

| Punkt | 05.12.2026 | heute |
|---|---|---|
| Produktcode | keine Änderung | 72 Commits, PR 2044 als Entwurf gegen current_dev, CI grün (e9e49325) |
| ShellCheck mit --enable=all | 5.830 Befunde | 0, ohne Unterdrückung |
| Verdachtsfälle zu Duplikaten | 38, keiner geprüft | geprüft und zusammengelegt oder mit Grund getrennt; keine Dublette bekannt |
| Größe von setup.sh | 11.438 Zeilen, 427 Funktionen | 14.041 Zeilen, 573 Funktionen |
| Echte Installation | keine | Primary und Secondary per curl und bash auf nacktem Debian 13, Exit 0 und healthy |

**Heute dazugekommen**
- 46 Fähigkeiten in setup.sh neu durchsucht. Gefunden und behoben: sechs Dubletten und ein Fehler. Der Fehler: Brach der Rückweg der DNS-Einstellung oder eines 0.3-Umzugs ab, lief der Konvergenz-Timer trotzdem wieder an.
- Danach erneut geprüft: Erstinstallation, zweite Installation, Update, toter DNS-Server mit und ohne Abbruch, Secondary, 20 Läufe des 0.3.2-Umzugs.

**Noch nicht erfüllt**
- AG-CODE-011: 20 Commits hatten beim Schreiben keinen gültigen Nachweis. Er wurde auf Entscheidung des Maintainers für setup.sh nachgeholt. Drei Commits außerhalb von setup.sh sind weiter ohne Nachweis: aea54f6d, d7ef4700, edaded23.
- Lesenachweis je Funktion am Endstand und Nachweis der dynamischen Aufrufe.
- Nach einem Neustart des Rechners fehlt die zweite IP für HTTPS, wenn setup.sh sie angelegt hat. Dann starten DNS und Proxy nicht. Das war schon vorher so.
- Unabhängige Prüfung, Freigabe des PR und Merge.

---

'''
alt='## Kurzfassung (ehrlicher Stand)\n'
r('entwicklungsbericht_setup_sh.md',[(alt,NEU+'## Kurzfassung (Stand 2026-12-05)\n')])
r('entwicklungsbericht_setup_sh.html',[(alt,NEU+'## Kurzfassung (Stand 2026-12-05)\n')])
open('.arbeit/neu.md','w').write(NEU)
r('evidence/E-0165.md',[('**nicht erfüllt**, 20 Commits (dazu de0e692f) | oben |','teilweise: für setup.sh am 2026-12-27 nachgeholt (Entscheidung des Maintainers); aea54f6d, d7ef4700, edaded23 weiter ohne Nachweis | E-0168, e9e49325 |'),
 ('**offen**: Entscheidung zu A08, Ready, Merge','**offen**: Ready, Merge')])
s=open('evidence/E-0168.md',encoding='utf-8',newline='').read(); a='- Keine echte Installation mit den fünf Commits.\n'; assert s.count(a)==1
s=s.replace(a,'''- Echter Lauf mit e9e49325 (`real-e9e49325/`), nacktes Debian 13, setup.sh nur per curl | bash: Primary mit HTTPS Exit 0; zweite Installation „nein“ (`.env` unverändert) und „ja“; update; Secondary; toter DNS-Server mit Rückweg; TERM im Rückweg: Timer aus, Meldung nennt den Befehl.
- 0.3.2-Umzug, 20 Läufe (`umzug/neu-teil*.txt`) mit e9e49325: gleich wie endstand; nur die Volume-Liste hat im Nachbau eine zufällige Reihenfolge.
''')
open('evidence/E-0168.md','w',encoding='utf-8',newline='').write(s)
