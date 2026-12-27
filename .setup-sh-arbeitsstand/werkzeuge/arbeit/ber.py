def r(p,ps):
    s=open(p,encoding='utf-8',newline='').read()
    for a,b in ps: assert s.count(a)==1,(p,s.count(a),a[:70]); s=s.replace(a,b)
    open(p,'w',encoding='utf-8',newline='').write(s)
r('evidence/raw/p09-pr/pr-text.md',[
('every other commit holds one group of capabilities and names in its message the owner, the search, what was merged and what stays apart.','every other commit holds one group of capabilities. Its message should name the owner, the search, what was merged and what stays apart; 20 commits do not do that, or say it wrongly, see "AG-CODE-011" under the known rule breaks.'),
('Before, it started again on a half restored stack.','Before, it started again on a half restored stack. Run for the DNS setting; for the cut off migration this path was only read.'),
('Nobody searched properly before those commits, and this does not claim it. ','This does not claim that the rule was kept at that time:\n\n  - 5 confirmed a search that had not been done that way, so the text was untrue when written: 1389b5ff, f99279c6, b558a5c4, b987e0ad, 62ac88fe\n  - 13 have no confirmation or a shortened one: 6e615ca6, 2fd209ed, b3951a95, d7ef4700, edaded23, 920f7ace, aea54f6d, 83d2558e, cd0f94c6, 8986ea71, 41181ceb, 53d336dd, 42dfce31\n  - 2 searched the whole repository only after the change was drafted: 00439926, de0e692f\n\n  '),
('# 20 of 20 clean, with the 27 default Bats tests','# at 920f7ace: 20 of 20 clean, with the 27 default Bats tests'),
])
r('evidence/raw/p09-pr/pr-text.md',[('see "AG-CODE-011" under the known rule breaks.','see "AG-CODE-011: 20 of the 72 commits" below.')])
T='erfüllt, statisch: Aufrufer in setup.sh, externe am HEAD, dynamische mit allen Zielen'
r('evidence/E-0165.md',[
('## Commits ohne gültigen AG-CODE-011-Nachweis: 19 von 59','## Commits ohne gültigen AG-CODE-011-Nachweis beim Schreiben: 20 von 72'),
('Suche im ganzen Repository erst nach der Änderung, im Commit offengelegt (1): 00439926.','Suche im ganzen Repository erst nach der Änderung (2): 00439926 (im Commit offengelegt), de0e692f.'),
(T,'erfüllt, statisch: Aufrufer in setup.sh, externe am HEAD, dynamische an den Aufrufstellen gelesen')])
s=open('evidence/E-0169.md',encoding='utf-8').read()
def q(a,b):
    global s; assert s.count(a)==1,a; s=s.replace(a,b)
q('Skript `nachher/dynamisch.py`, Ausgabe `nachher/dynamische-aufrufe.txt`, vollständig gelesen.','Skript `nachher/dynamisch.py`, Ausgabe `nachher/dynamische-aufrufe.txt`, vollständig gelesen. Das Skript übersah Aufrufe hinter einem einzelnen `|` und Namen am Anfang einer Folgezeile; diese Stellen sind danach mit eigener Suche nach jedem Verteiler am Code gelesen und unten ergänzt.')
q('_list_answer_ok, lower_case','_list_answer_ok, is_offered_channel (1908), lower_case')
q('dns_upstream_server_problem, dns_forward_zone_problem, dns_upstream_zone_problem, lan_domain_problem','dns_upstream_server_problem (1206), dns_forward_zone_problem (1217), dns_upstream_zone_problem (1225, Folgezeile), lan_domain_problem (13247)')
q('die Paketprüfung des Aufrufers','apt_has_compose_v2 (2221, 2225), apt_package_available (2241, 7388)')
q('grep, git und Prüffunktionen des Aufrufers','cmp (3711, 9663), grep (3805, 8052, 8262), git (4945, 6739)')
q('write_file_atomically, replace_literal_in_file |','write_file_atomically, replace_literal_in_file, mv (5996) |')
q('| run_rollback 9210','| _tar_through 7873 (hinter `|`) | der Packer aus archive_compressor |\n| logbundle_capture 10838 | ls, stack_compose, Dienstprotokolle; über output_with_exit |\n| run_rollback 9210')
q('die Update-Schritte aus apply_stack_update_ordered','STEPS')
q('Diagnosebefehle des Log-Pakets, stack_compose','docker, compose_v2_version, uname, df, uptime, free, ps, stack_compose')
import re
L=open('/opt/lancache_ng/worktree/1683_setup_sh_owners/setup.sh',encoding='utf-8').read().split('\n')
print('\n'.join(L[9259:9272])); print('\n'.join(L[6738:6742])); print('\n'.join(L[11029:11032]));print('\n'.join(L[5530:5534]))
open('evidence/E-0169.md','w',encoding='utf-8').write(s)
for p in ('entwicklungsbericht_setup_sh.md','entwicklungsbericht_setup_sh.html'):
    r(p,[('Stand: 2026-12-05, 22:40 CET. Verfasser','Stand: oberer Abschnitt 2026-12-27, alles Übrige 2026-12-05, 22:40 CET. Verfasser'),
('- Unabhängige Prüfung, Freigabe des PR und Merge.\n','''- Nach einem Umzug von 0.3 bleibt eine alte Datei liegen: `services/ui/nginx/public_suffix_list.dat`.
- Drei Funktionen, die Fehler melden, sind in keinem Lauf erreicht worden: die_convergence_kept_paused, manifest_mismatch_die, print_host_addresses_failed.
- Regelverstöße sind bekannt und im PR genannt, darunter fünf Commits mit einer Suchbestätigung, die beim Schreiben nicht stimmte.
- Drei Fehler in der CI liegen auf master, nicht in diesem PR: Der Nightly-Ablauf ruft die Rust-Sperren nicht auf, ein Statusbericht nennt den Bau-Job nicht, und eine Sperrprüfung endet ohne Meldung.
- Unabhängige Prüfung, Freigabe des PR und Merge.
''')])
