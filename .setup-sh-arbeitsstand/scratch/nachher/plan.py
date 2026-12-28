"""Änderungszeilen nach Auftrag §13.2 aus Urteilen, alten Zeilen und Fehlerliste."""
import csv,re,collections
R='/opt/lancache_ng/scratch/setup.sh/'
q=lambda p: list(csv.DictReader(open(R+p,encoding='utf-8',newline=''),delimiter='\t',quoting=csv.QUOTE_NONE))
m={r['Funktion']:r for r in q('matrix.tsv')}
V={'C008':'V1','C024':'V2','C029':'V2','C030':'V2','C034':'V2','C017':'V3','C004':'V4','C005':'V4','C032':'V4','C019':'V5','C018':'V5'}
def zeilen(g):
    if '@' not in g: return 0
    n=0
    for t in g.split('@')[1].split(','):
        a=re.findall(r'\d+',t); n+=int(a[-1])-int(a[0])+1 if a else 0
    return n
st=q('nachher/e-0178/stellen.tsv'); F={}; grp={}
off=[x for x in st if x['Vorsortierung'] in('ruft Owner nicht','Owner entfallen oder nativ')]
o2=collections.OrderedDict()
for x in sorted(off,key=lambda x:(x['Owner'],x['Gruppe'])): o2.setdefault((x['Owner'],x['Gruppe'].split('@')[0]),[]).append(x)
i=0
for v in o2.values():
    for x in v: i+=1; F[i]=x
out=[]; themen=collections.OrderedDict()
for l in open(R+'nachher/e-0178/urteile.txt',encoding='utf-8'):
    a,k,t=l.rstrip('\n').split('|')
    if k not in 'GD': continue
    x,y=(a.split('-')+[a])[:2]; n=t if k=='D' else 'gelöst durch '+t
    for j in range(int(x),int(y)+1): themen.setdefault((k,n),[]).append(F[j])
for x in st:
    if x['Vorsortierung']=='ruft Owner': themen.setdefault(('G','gelöst durch '+x['Owner']),[]).append(x)
nr=0; su=collections.Counter()
for (k,t),v in themen.items():
    nr+=1; fn=list(dict.fromkeys(x['Funktion'] for x in v)); alt=sum(zeilen(x['Gruppe']) for x in v)
    ow=[w for w in re.findall(r'[a-z_][a-z_0-9]{3,}',t) if w in m] if k=='G' else []
    neu=sum(int(m[w]['Zeilen'])+4 for w in ow if m[w]['Herkunft']=='neu'); c=(m[ow[0]]['Fähigkeit'] if ow else next((m[f]['Fähigkeit'] for f in fn if f in m and m[f]['Fähigkeit']),'')).split(';')[0]
    d=len(v)+neu-alt if alt else ''
    out.append({'ID':f'Z-{nr:03}','Paket':V.get(c,'K2') if neu and k=='G' else 'K2','Fähigkeit':c,'Änderung':t if k=='D' else 'eine zuständige Stelle: '+(', '.join(ow) or t[13:]),'Ursache':f'{len(v)} Stellen mit gleicher Aufgabe','Vorhanden in':'; '.join(fn),'Owner':'; '.join(ow) or 'in der Überlegung zu bestimmen','Wirkung beim Kunden':'keine, Verhalten bleibt gleich','Zeilen geschätzt':d,'Freigabe':'nötig','Vorlage in PR 2044':'ja' if k=='G' else 'nein'})
    if d!='': su[(out[-1]['Paket'],k)]+=d; su['mit Zeilen']+=1
for l in open(R+'nachher/plan-fehler.txt',encoding='utf-8'):
    a=l.rstrip('\n').split('|'); out.append({'ID':a[0],'Paket':a[1],'Fähigkeit':a[2],'Änderung':'Fehler beheben: '+a[4],'Ursache':a[4],'Vorhanden in':a[3].replace(', ','; '),'Owner':a[3].split(',')[0],'Wirkung beim Kunden':a[5],'Zeilen geschätzt':int(a[6]),'Freigabe':a[7],'Vorlage in PR 2044':a[8] or 'nein'}); su[(a[1],'F')]+=int(a[6])
gem={'Aufrufer und Verträge':'Aufrufer laut Spalte „Vorhanden in“; Befehle, Ausgaben und Exitcodes bleiben','Prüfung und Rückweg':'ShellCheck, Repo-Prüfungen, Proben alt gegen neu, echter Lauf; ein eigener Commit, einzeln zurücknehmbar','Andere Dateien':'keine','Abhängigkeit':'nach K1'}
for r in out: r.update(gem)
with open(R+'nachher/aenderungen.tsv','w',encoding='utf-8',newline='') as o:
    w=csv.DictWriter(o,out[0].keys(),delimiter='\t',quoting=csv.QUOTE_NONE,lineterminator='\n',quotechar=None); w.writeheader(); w.writerows(out)
print(len(out),'Änderungen',collections.Counter(r['Paket'] for r in out)); print({str(k):v for k,v in su.items()})
print('größte Ersparnis:',[(r['ID'],r['Zeilen geschätzt'],r['Änderung'][:60]) for r in sorted((r for r in out if r['Zeilen geschätzt']!=''),key=lambda r:r['Zeilen geschätzt'])[:12]])
print('größte Kosten:',[(r['ID'],r['Paket'],r['Zeilen geschätzt'],r['Änderung'][:60]) for r in sorted((r for r in out if r['Zeilen geschätzt']!=''),key=lambda r:-r['Zeilen geschätzt'])[:14]])
