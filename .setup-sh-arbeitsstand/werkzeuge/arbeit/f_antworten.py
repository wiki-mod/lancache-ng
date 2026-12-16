import html,re,sys
p='maintainer_fragenliste.html'
s=open(p,encoding='utf-8',newline='').read()
E=html.escape
def row_span(s,fid):
    a=s.index('<td class="id">%s</td>'%fid)
    nxt=s.find('<tr>\n  <td class="id">',a)
    end=s.index('</tbody>',a)
    b=end if nxt<0 else min(nxt,end)
    b=s.rindex('</tr>',a,b)
    return a,b
def patch(s,fid,status_cls,status_txt,answer,folge):
    a,b=row_span(s,fid); r=s[a:b]
    old_st=re.search(r'<td class="st [a-z-]+">[^<]*</td>',r).group()
    r=r.replace(old_st,'<td class="st %s">%s</td>'%(status_cls,status_txt),1)
    k=r.rindex('\n  <td></td>\n  <td>')
    tail=r[k+len('\n  <td></td>\n  <td>'):]
    assert tail.endswith('</td>\n'), repr(tail[-40:])
    fol=tail[:-len('</td>\n')]
    r=r[:k]+'\n  <td>'+answer+'</td>\n  <td>'+fol+'<br>[2026-12-16 nach Antwort] '+folge+'</td>\n'
    return s[:a]+r+s[b:]
q=lambda t:'„'+E(t)+'“'
s=patch(s,'F-013','st-done','BEANTWORTET',
 q('Die Freigabe für den einmaligen S1/S2-Vergleich bleibt bestehen. Kein neues Issue: #1683 gehört zum setup.sh-Rewrite. PR #2021 hat diese Nummer für den setup.sh-Umbau bereits verwendet, nachdem #1683 geschlossen war. Verwende 1683_c022-sonnet-vergleich als Worktree und dokumentiere die Bindung in den vorgeschriebenen Marker-Commits. #1683 bleibt geschlossen. Gib für das Ergebnis den dauerhaften Ablageort und die Rückleseprüfung nach AG-WF-026 an.')+' (2026-12-16)',
 'Worktree <code>1683_c022-sonnet-vergleich</code>, Bindung an #1683 nur über die Marker-Commits, #1683 bleibt geschlossen. Vor dem Start lege ich den dauerhaften Ablageort des Ergebnisses und die Rückleseprüfung nach [AG-WF-026] fest und trage beides hier nach.')
s=patch(s,'F-014','st-done','BEANTWORTET',
 '<b>Struktur:</b> '+q('Meine Vorgabe ist eine saubere Hauptstruktur unter /opt/lancache-ng: setup.sh liegt oben als gemeinsamer Einstieg. latest/ und nightly/ sind die Unterordner für die Quellen des jeweiligen Kanals. Beide dürfen vorhanden sein; daraus folgen keine zwei gleichzeitig laufenden Stacks. secondary/ ist der vorgesehene Bereich für die Secondary-Rolle, kein zusätzlicher Update-Kanal. Weise im Plan konkret aus, was dort liegt, was in den Kanalordnern bleibt und wie die bereits vorhandenen DNS-Datenpfade dazu passen. current zeigt auf den aktiven Stand. Prüfe die vorhandene Rolle und Konfiguration vor Änderungen am aktiven Stand. Ein Aufruf für die falsche Rolle darf current nicht umschalten. Lege für einen zulässigen Kanalwechsel dar, wann umgeschaltet wird und wie bei einem Fehlschlag der vorige Stand wiederhergestellt wird.')
 +'<br><b>Quelle:</b> '+q('Ein ausdrücklich ausgewählter lokaler Checkout oder ein vollständiges Archiv kann die Quelle sein. Die Installation verwendet trotzdem die vorgesehene Struktur unter /opt/lancache-ng. Setze den ursprünglichen Checkout nicht zurück und ersetze die gewählte Quelle nicht still durch einen anderen Stand aus dem Netz. Ohne lokale Quelle gehört der dokumentierte Download zum ausdrücklich gestarteten Bootstrap. Ein Aufruf ohne Befehl zeigt Hilfe. Die vorhandenen Befehls-Aliase bleiben im Vorschlag erhalten.')
 +'<br><b>Ref und Images:</b> '+q('LANCACHE_SETUP_GIT_REF wählt den Quellcode per Branch, Tag oder Commit. Die Images folgen ihrem Kanal oder dem ausdrücklich gesetzten Image-Tag. Prüfe, dass Quelle und Images zusammenpassen, und melde Widersprüche vor Änderungen am bestehenden Stand. Trenne im Plan die bereits dokumentierte Kanalstruktur von den neu präzisierten Punkten: Einstieg oben und Aufgabe von secondary/. Einen Umzug bestehender Installationen führe als eigene Migration mit Wirkung und Rückweg auf. Leite ihn nicht still aus F-014 ab.')+' (2026-12-16)',
 'D04/D05 sind damit vorgegeben. Im überarbeiteten Plan (F-016) folgen: (1) Belegung von <code>secondary/</code>, Kanalordnern und DNS-Datenpfaden; (2) Rollen- und Konfigurationsprüfung vor jeder Änderung an <code>current</code>, Umschaltzeitpunkt und Rückweg beim Kanalwechsel; (3) Quelle aus lokalem Checkout oder Archiv, ohne Zurücksetzen und ohne stillen Ersatz aus dem Netz; (4) Abgleich von Git-Ref und Image-Tag vor Änderungen; (5) Trennung „bereits dokumentiert“ gegen „neu präzisiert“; (6) Umzug bestehender Installationen als eigene Migration mit Wirkung und Rückweg, nicht still abgeleitet.')
s=patch(s,'F-015','st-done','BEANTWORTET',
 q('Für What/Why/From gilt die bestehende Regel AG-CODE-012. Der Vergleich in E-0118 zeigt zwischen r1 (8452d6493a10e980b22410cad7b7d40660ae418b) und current_dev keinen ungeklärten Unterschied in der Kommentarform. Der ältere Stand belegt, wann die Kommentarform eingeführt wurde. Berichtige den historischen Zählfehler in E-0118 getrennt vom Stilbefund. Die Formatierung ist bereits geregelt.')+' (2026-12-16)',
 'Maßstab für die Kommentarform ist [AG-CODE-012]. r1 belegt nur den Zeitpunkt der Einführung. Den Zählfehler in E-0118 berichtige ich als eigenen Nachtrag, getrennt vom Stilbefund.')
s=patch(s,'F-016','st-open','NACHARBEIT',
 q('Die Bestandsaufnahme ist nutzbar. Die F-016-Liste muss aber vor der Freigabe mit den Originalbefunden abgeglichen werden. Trenne bereits entschiedene Punkte, technische Korrekturen und die tatsächlich noch offenen Entscheidungen. Ich möchte nicht 49 Einzelantworten geben, um widersprüchliche Einträge in der Liste geradezuziehen.')
 +'<br><b>Einzelkorrekturen (gekürzt):</b> P-W3-1: Die Probe zeigt nur, dass <code>current</code> von nightly auf latest wechselte und nach dem Fehler dort blieb. Ein Überschreiben der Secondary-.env, ein Dienststopp oder Datenverlust ist nicht belegt; als Reihenfolgefehler mit Schreibpfad, vorheriger Rollenprüfung und Rückweg führen. J-07: nur ganze GiB; Altwert unverändert sichern, nicht darstellbare Einstellung dokumentieren, keine stille Rundung. J-18: Proxy-Zugriffsregel, kein DNS-Modus. J-21: Der Host liest <code>KEA_CTRL_ADDRESS</code>, nicht <code>DHCP_API_HOST</code>. J-38: Erhalt von .bak/.merged belegen. J-33/J-34/J-36/J-44: Vorschau, Registrierung und spätere Fehler trennen; eigene Secondary-Adressen auch ohne Terminal vor der Registrierung prüfen; kein vorsorglicher Neustart bei unverändertem zweitem Lauf; ein fehlgeschlagener Gesundheitscheck ist kein Erfolg; fehlender Altstand betrifft nur den Rollback.<br>'
 +q('Führe pro Änderung die konkrete Wirkung, den zuständigen Code, den Originalbeleg, die Gegenprobe und den Rückweg in einer gemeinsamen Liste. Trenne darin Codebefunde, simulierte Proben und Beobachtungen am echten Stack. Eine Meldung, die ein Testskript selbst ausgibt, belegt keinen Neustart und keine Registrierung.')
 +' '+q('Diese Nachricht ist keine pauschale P08-Freigabe. setup.sh bleibt eine eigenständige Kundendatei ohne CI-Abhängigkeit.')+' (2026-12-16)',
 'Die Liste in dieser Zeile ist überholt. Die neue, versionierte Liste hat drei Teile: (A) bereits entschieden (F-001, F-014, F-015, Auftrag); (B) technische Korrekturen mit Wirkung, zuständigem Code, Originalbeleg, Gegenprobe, Rückweg und Belegart (Code, simulierte Probe, echter Stack); (C) die wenigen echten Entscheidungen. Vorher gleiche ich sie gegen E-0111 bis E-0129 ab, dann ersetzt sie diese Zeile. Bis dahin gilt keine Freigabe, und setup.sh bleibt unverändert.')
a,b=row_span(s,'F-017'); r=s[a:b]
old='Eine Liste der offiziell unterstützten Systeme gibt es im Repository nicht (Suche in allen <code>*.md</code> auf current_dev ergab nichts).'
assert r.count(old)==1
r=r.replace(old,'[berichtigt 2026-12-16] Die unterstützten Systeme sind dokumentiert: README.md „Requirements“ (Z. 264 ff.: Linux-Rechner, Docker mit Compose-Plugin), Z. 59 (Paketverwaltungen apt, dnf, yum, pacman, apk) und Z. 739 (systemd oder OpenRC), dazu docs/threat-model.md Z. 423. Offen ist deshalb nur die <b>erlaubte Realausführung</b>, nicht die Liste der Systeme.')
old2='<li>Bestand: bestanden. Kein Dokument im Repository nennt unterstützte Systeme oder eine Testumgebung.</li>'
assert r.count(old2)==1
r=r.replace(old2,'<li>Bestand: [berichtigt] Die unterstützten Systeme nennt README.md, dieser Teil der Frage entfällt. Für die erlaubte Realausführung bestanden: Kein Dokument erlaubt echte Ausführung auf bestimmten Rechnern.</li>')
s=s[:a]+r+s[b:]
open(p,'w',encoding='utf-8',newline='').write(s)
print('ok')
