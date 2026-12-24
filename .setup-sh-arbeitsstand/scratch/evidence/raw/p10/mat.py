import re,subprocess
L=open("n14.sh").read().split("\n"); have=set(re.findall(r"^\s*([a-z_][a-z0-9_]*)\(\)","\n".join(L),re.M))
A=set(re.findall(r'^\s*([a-z_][a-z0-9_]*)\(\)',open('alt.sh').read(),re.M))
her={}
for l in open('herkunft.tsv'):
    c,z,f=l.rstrip('\n').split('\t')
    if z=='+': her[f]=c
weg={
'_compose_parse_env_value':('env_file_parse','J-01, J-41'),
'_env_keys_restore_locked':('_env_keys_set_locked','J-32'),
'append_env_line':('append_env_line_locked','E-0154: nur Hülle ohne Aufrufer'),
'rewrite_env_key':('remove_env_key','E-0154: nur Hülle'),
'free_bind_ip_suggestion':('free_bind_ip_into','J-36'),
'port_holders':('port_holders_into','J-36'),
'logbundle_cleanup':('on_exit, exit_frame, remove_work_paths','J-14'),
'migrate_proxy_security_mode_for_update':('note_strict_proxy_networks','J-18, freigegebene Änderung: strict bleibt'),
'pxe_boot_pointer_answers_are_complete':('require_complete_pxe_boot_pointer','J-47'),
'pause_convergence_for_command':('begin_stack_change, pause_convergence','J-14, J-39'),
'pause_convergence_until_exit':('begin_stack_change','J-14, J-39'),
'pause_lancache_convergence_for_update':('pause_convergence','J-14, J-39'),
'start_update_convergence_pause':('begin_stack_change','J-14, J-39'),
'resume_convergence_for_command':('resume_convergence_at_exit','J-14, J-39'),
'resume_lancache_convergence_after_failed_update':('resume_convergence_at_exit','J-14, J-39'),
'resume_lancache_convergence_after_update':('resume_convergence','J-14, J-39'),
'restore_clear_stale_env_local_if_unarchived':('restore_move_unarchived_files_aside','J-40'),
'rollback_update_after_env_failure':('rollback_unstarted_update','C-3'),
'warn_env_key_overridden':('die_if_env_local_sets','J-03, freigegebene Änderung: ablehnen statt warnen')}
assert set(weg)==A-have,(set(weg)^(A-have))
for f,(o,_) in weg.items():
    for x in o.split(', '): assert x in have,x
def kom(f):
    i=next(i for i,l in enumerate(L) if l.startswith(f+'()')); w=y=''
    while i>0:
        i-=1
        if L[i].startswith('# What: '): w=L[i][8:]; break
        if L[i].startswith('# Why: '): y=L[i][7:]
        if not L[i].strip(): break
    return w,y
neu=sorted(have-A); o=['# E-0156: Stilprüfung (P10) und Verlustfreiheit (P12), Zwischenstand','',
'Stand: Fassung n14 auf 6811fa73. Endgültig erst nach F-021, weil sich der Code dann noch ändert.','',
'## 1. Prüfungen nach docs/policy/setup-sh-audit.md','',
'| Prüfung | Ergebnis |','| --- | --- |',
'| S1 Aufbau, Auftrag §7.3 | Rund 40 globale Werte standen zwischen den Funktionen. Die neuen aus dem Umbau stehen jetzt im Kopf, das Verhalten ist gleich. Die alten sind F-021 C20. |',
'| S2 Variablen | kein `local x=$(…)`. Schreibzugriffe ohne `local` sind Rückgabekanäle (Großschreibung) oder gehören der aufrufenden Funktion (`info`, `rc`, `svc`, Listen von `poll_until`-Runden) |',
'| S3 SOT-Werte | kein Laufzeitwert der SOT als Literal; vier Treffer sind gleiche Texte aus dem CI-Teil |',
'| S4 Namen | keine Funktion mit Großbuchstaben |',
'| S5 Syntax | `bash -n`, ShellCheck (alle Prüfungen), shell-guards: 0 |',
'| S6 Fehler | kein `set -e`, kein `\\|\\| true`; einmal `2>/dev/null` in `terminal_available` (der Fehler ist dort das „nein“) |',
'| S7 Kommentare | ci.sh check comments: 0. Inhalt je Kommentar nicht neu gelesen |',
'| S8 Ausgabe | ein `read` vom Terminal, `/dev/tty` nur in `terminal_available` und `ask`, ein Farb-Owner |',
'| S9 Dispatcher | je ein `case` für alte Schreibweisen und für Befehle. Fünf interne Befehle ohne Hilfe: Absicht, im Code vermerkt, wie früher |',
'| S10, S11 | nur über E-0155 und die Gesamtprüfung (E-0154); neuer Fund: `install` ohne Terminal ändert den Host, bevor es scheitert (F-021 A7) |',
'','Laufproben (`raw/p10/lauf.sh`): Hilfe je Befehl ohne Farbcodes und ohne geänderte Datei; unbekannter Befehl rc 1 auf stderr. Die einzige neue Datei',
'(`/run/lancache-ng/operation.lock`) stammt von `converge-tick --help`, das den Befehl ausführt.','',
f'## 2. Entfallene Funktionen ({len(weg)} von {len(A)})','','| Alt | Nachfolger | Grundlage |','| --- | --- | --- |']
o+=[f'| `{f}` | {", ".join("`"+x+"`" for x in a.split(", "))} | {b} |' for f,(a,b) in sorted(weg.items())]
o+=['',f'## 3. Neue Funktionen ({len(neu)})','','What und Why stammen aus dem Code; Commit ist der erste des Arbeitszweigs mit der Funktion.','','| Funktion | Commit | What | Why |','| --- | --- | --- | --- |']
o+=[f'| `{f}` | {her.get(f,"n14")} | {kom(f)[0]} | {kom(f)[1]} |'.replace('||','\\|\\|') for f in neu]
o+=['','## 4. Zahlen','','| Messgröße | current_dev 65a77979 | n14 |','| --- | --- | --- |',f'| Zeilen | {len(open("alt.sh").read().splitlines())} | {len(L)-1} |',f'| Funktionen | {len(A)} | {len(have)} |','| ShellCheck (alle Prüfungen) | siehe E-0154 | 0 |','',
'Offen für den Abschluss: Aufrufstellen, Zahl der Owner und Duplikate nach F-021; reale Läufe auf den VMs.']
open('E-0156.md','w').write('\n'.join(o)+'\n')
print(len(weg),len(neu),[f for f in neu if not kom(f)[0]])
