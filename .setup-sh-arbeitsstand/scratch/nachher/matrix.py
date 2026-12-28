"""Schreibt die eine Tabelle (matrix.tsv) fort: alte Matrix + heutige setup.sh + Schritte mit Beleg."""
import csv,re,subprocess,hashlib,json,collections,sys
W='/opt/lancache_ng/worktree/1683_setup_sh_owners'; R='/opt/lancache_ng/scratch/setup.sh/'
def git(*a): return subprocess.run(['git','-C',W,*a],capture_output=True,text=True,check=True).stdout
def fs(t):
    o={};s=None;L=t.split('\n')
    for i,l in enumerate(L,1):
        m=re.match(r'([A-Za-z_]\w*)\(\)\s*[{(]',l)
        if m and s is None:
            s=(m[1],i)
            if re.search(r'[})]\s*$',l) and not l.rstrip().endswith(('{','(')): o[m[1]]=(i,i,l);s=None
        elif s and re.match(r'^[})]',l): o[s[0]]=(s[1],i,'\n'.join(L[s[1]-1:i]));s=None
    return o,L
def norm(b): # Körper ohne Kommentare, Einrückung und ${x}-Klammern
    b='\n'.join(x.strip() for x in b.split('\n') if x.strip() and not x.strip().startswith('#'))
    return re.sub(r'\$\{(\w+)\}',r'$\1',b)
def tsv(p): return list(csv.DictReader(open(R+p,encoding='utf-8',newline=''),delimiter='\t',quoting=csv.QUOTE_NONE))
alt,_=fs(git('show','65a77979:setup.sh')); neu,L=fs(open(W+'/setup.sh',encoding='utf-8').read()); p12,_=fs(git('show','2b681cd4:setup.sh'))
inv={r['symbol']:r for r in tsv('inventory.tsv') if r['kind']=='FUNC'}; name={r['id']:r['symbol'] for r in tsv('inventory.tsv')}
pn={r['name']:r for r in tsv('evidence/raw/p12/inventar-neu.tsv')}; heute={r['symbol']:r for r in tsv('nachher/inventory-nachher.tsv')}
weg={r['baseline']:r for r in tsv('evidence/raw/p12/verlustfreiheit.tsv')}
gelesen={r['Funktion']:r for r in tsv('nachher/lesenachweis.tsv')}
ein={}
for c in git('log','--reverse','--format=%h','65a77979..HEAD').split():
    jetzt=fs(git('show',c+':setup.sh'))[0]
    for f in jetzt:
        if f not in alt: ein.setdefault(f,c[:8])
HEAD=git('rev-parse','--short=8','HEAD').strip()+' ('+git('log','-1','--format=%cs').strip()+')'
schritt=collections.defaultdict(dict)
for r in tsv('nachher/schritte.tsv'): schritt[r['Funktion']][r['Schritt']]=r
FOLGE=['überlegt','gesucht','entschieden','geändert','gegengesucht','ausgeführt']
urt={r['Funktion']:r for r in tsv('nachher/urteile.tsv')}
assert not set(urt)-set(neu),set(urt)-set(neu)
out=[]
for f in sorted(set(alt)|set(neu),key=lambda f:neu.get(f,(10**6+alt.get(f,(0,))[0],))[0]):
    a,n=alt.get(f),neu.get(f); i=inv.get(f,{})
    herk='neu' if not a else 'entfallen' if not n else 'gleich' if norm(a[2])==norm(n[2]) else 'geändert'
    if n and f in pn and f in p12 and norm(p12[f][2])==norm(n[2]): tut,q=pn[f]['verhalten'],'gelesen, Körper seither gleich'
    elif herk in('gleich','entfallen') and i: tut,q=i['behavior'],'alte Matrix, Körper gleich' if n else 'alte Matrix'
    elif n: tut,q=heute.get(f,{}).get('what',''),'nur Kommentar, am Code zu prüfen'
    else: tut,q='',''
    own=[name.get(x,x) for x in re.split(r'[;, ]+',i.get('owner_candidate','')) if x and x!='-']; own=list(dict.fromkeys(own))
    d=set(re.split(r';',i.get('disposition',''))); urteil='zusammenlegen' if 'consolidate' in d else 'behalten' if d=={'retain'} else ''
    if urteil=='zusammenlegen' and f in own: urteil+=' (ist selbst Owner-Kandidat)'
    h=hashlib.sha256(n[2].encode()).hexdigest()[:10] if n else 'entfallen'
    st='offen'; bel=[]
    for s in FOLGE:
        r=schritt[f].get(s)
        if not r or r['Körper']!=h: break
        st=s; bel.append(f"{s}: {r['Beleg']}")
    e=schritt[f].get('endabnahme'); kopf=HEAD.split(' ')[0]
    ok=st=='ausgeführt' and e and e['Körper']==h and e['Beleg'].startswith(kopf+' ')
    if ok: st='really done'; bel.append('endabnahme: '+e['Beleg'])
    da=[s for s in FOLGE if f"{s}: " in ' | '.join(bel)]; fehlt=[s for s in FOLGE if s not in da]
    alt_=[s for s in FOLGE if s in schritt[f] and s not in da]
    genau=('erledigt: '+', '.join(da)+'. ' if da else '')+('fehlt: '+', '.join(fehlt) if fehlt else 'alle Schritte belegt, Endabnahme an '+kopf+' bestanden' if ok else 'fehlt: Endabnahme an '+kopf)
    if alt_: genau+='. verfallen, weil der Code sich geändert hat oder ein Schritt davor fehlt: '+', '.join(alt_)
    if herk=='neu' and 'entschieden' not in da: genau+='. Offen ist, ob sie nötig war'
    elif urteil.startswith('zusammenlegen') and 'entschieden' not in da: genau+='. Urteil „zusammenlegen“ am heutigen Code nicht geprüft'
    g=gelesen.get(f); fr=[]
    if g: fr.append(f"gelesen {g['gelesen'][:10]}"+('' if n and g['Blob']==h else ' (Körper seither anders oder nicht vergleichbar)'))
    if f in weg and weg[f]['urteil']: fr.append('Verlustprüfung: '+weg[f]['urteil'])
    ruf=[x for x in re.split(r'[;, ]+',heute.get(f,{}).get('callers','')) if x]
    out.append({'Funktion':f,'Zeile':n[0] if n else '','Zeilen':n[1]-n[0]+1 if n else 0,'Zeilen vorher':a[1]-a[0]+1 if a else 0,'Herkunft':herk,
      'Fähigkeit':heute.get(f,{}).get('capability') or i.get('capability',''),'Was sie tut':tut,'Quelle':q,'Aufrufer':'; '.join(ruf),'Anzahl Aufrufer':len(ruf),
      'Verdacht':' '.join(x for x in (i.get('suspicion',''),i.get('finding','')) if x and x!='-'),'Urteil der Matrix':urteil,'Owner laut Matrix':'; '.join(own),'Vorschlag':urt.get(f,{}).get('Vorschlag','ungeprüft' if herk=='neu' else ''),'Ersparnis geschätzt':urt.get(f,{}).get('Ersparnis',''),'Begründung':urt.get(f,{}).get('Begründung',''),'Eingeführt mit':ein.get(f,'' if a else '?'),'Frühere Prüfung':'; '.join(fr),
      'Status':st,'Genauer Stand':genau,'Geprüft an':HEAD,'Belege':' | '.join(bel),'Körper':h})
leer={k:'' for k in out[0]}
for r in tsv('nachher/inventory-nachher.tsv'):
    if r['kind']!='TOP': continue
    x,y=int(r['line_from']),int(r['line_to']); out.append({**leer,'Funktion':f'(Hauptteil {x}–{y})','Zeile':x,'Zeilen':y-x+1,'Zeilen vorher':'','Herkunft':'Hauptteil','Was sie tut':r['what'],'Quelle':'nur Kommentar, am Code zu prüfen','Vorschlag':'ungeprüft','Status':'offen','Genauer Stand':'fehlt: '+', '.join(FOLGE),'Geprüft an':HEAD,'Körper':hashlib.sha256('\n'.join(L[x-1:y]).encode()).hexdigest()[:10]})
for r in tsv('inventory.tsv'):
    if r['kind'] in('TOP','NFUNC') and r['suspicion'].strip() not in('','-'):
        out.append({**leer,'Funktion':r['id']+' '+r['symbol'],'Zeilen':0,'Zeilen vorher':0,'Herkunft':'alter Hauptteil','Fähigkeit':r['capability'],'Was sie tut':r['behavior'],'Quelle':'alte Matrix, Zeilen '+r['line_from']+'–'+r['line_to']+' der PR-Basis','Verdacht':r['suspicion'],'Status':'offen','Genauer Stand':'Verdacht am heutigen Code nicht geprüft','Geprüft an':HEAD})
    if r['kind']=='K': out.append({**leer,'Funktion':r['id']+' '+r['symbol'],'Zeilen':0,'Zeilen vorher':0,'Herkunft':'Befund','Fähigkeit':r['capability'],'Was sie tut':r['behavior'],'Verdacht':(r['suspicion']+' '+r['notes']).strip(),'Status':'offen','Genauer Stand':'am heutigen Code nicht nachgeprüft','Geprüft an':HEAD})
NEU=['Paket','Ursache','Wirkung beim Kunden','Zeilen geschätzt','Freigabe','Vorlage in PR 2044','Aufrufer und Verträge','Prüfung und Rückweg','Andere Dateien','Abhängigkeit']
aen=tsv('nachher/aenderungen.tsv'); wo=collections.defaultdict(list)
for r in aen:
    for f in r['Vorhanden in'].split('; '): wo[f].append(r['ID'])
VP={'C008':'V1','C024':'V2','C029':'V2','C030':'V2','C034':'V2','C017':'V3','C004':'V4','C005':'V4','C032':'V4','C019':'V5','C018':'V5'}
for r in out:
    ids=wo.get(r['Funktion']) or [i for f,v in wo.items() if f.startswith('(') and r['Funktion'].endswith(f) for i in v]
    r.update({k:'' for k in NEU}); r['Paket']='; '.join(dict.fromkeys(ids)) or VP.get(r['Fähigkeit'].split(';')[0],'K2')
for r in aen:
    out.append({**{k:'' for k in out[0]},'Funktion':r['ID']+' '+r['Änderung'],'Zeilen':0,'Zeilen vorher':0,'Herkunft':'Änderung','Fähigkeit':r['Fähigkeit'],'Was sie tut':r['Änderung'],'Aufrufer':r['Vorhanden in'],'Owner laut Matrix':r['Owner'],'Status':'offen','Genauer Stand':'wartet auf Freigabe des Umbauplans','Geprüft an':HEAD,**{k:r[k] for k in NEU}})
assert all(r['Paket'] for r in out)
ver={r['Funktion']:r['Ergebnis'] for r in tsv('nachher/verdacht.tsv')}
assert not set(ver)-{r['Funktion'] for r in out}
KAT=lambda e: '' if not e else 'besteht: Fehler' if 'FEHLER' in e else 'besteht: noch zu erproben' if e.startswith('besteht') and ('erproben' in e or 'Verdacht' in e or 'zu prüfen' in e or 'zu bestätigen' in e) else 'besteht: Doppelung' if e.startswith('besteht: Doppelung') else re.match(r'ohne Ergebnis|besteht|behoben|kein Mangel|entfallen|teils behoben|offen',e)[0]
for n,r in enumerate(out):
    e=ver.get(r['Funktion'],'ohne Ergebnis') if r['Verdacht'] else ''
    out[n]={k:v for q,w in r.items() for k,v in ([(q,w),('Ergebnis zum Verdacht',KAT(e)),('Begründung zum Verdacht',e)] if q=='Verdacht' else [(q,w)])}
zus={r['Funktion']:r['Ergebnis'] for r in tsv('nachher/zusammenlegung.tsv')}
for r in out:
    f=r['Funktion']; r['Zusammenlegung']=zus.get(f) or next((v for k,v in zus.items() if k.startswith('(') and f.endswith(k)),'')
print('Verdacht',dict(collections.Counter(r['Ergebnis zum Verdacht'] for r in out if r['Verdacht'])))
for r in out:
    for k in r: r[k]=str(r[k]).replace('\t',' ').replace('\n',' ')
with open(R+'matrix.tsv','w',encoding='utf-8',newline='') as o:
    w=csv.DictWriter(o,out[0].keys(),delimiter='\t',quoting=csv.QUOTE_NONE,escapechar=None,quotechar=None,lineterminator='\n'); w.writeheader(); w.writerows(out)
c=collections.Counter
print(len(out),'Zeilen;',dict(c(r['Herkunft'] for r in out))); print('Status',dict(c(r['Status'] for r in out)))
print('Quelle',dict(c(r['Quelle'] for r in out)))
print('Urteil x Herkunft',dict(c((r['Urteil der Matrix'],r['Herkunft']) for r in out)))
v=[r for r in out if r['Herkunft']=='neu']; print('Vorschlag',dict(c(r['Vorschlag'] for r in v)),'Ersparnis',sum(int(r['Ersparnis geschätzt'] or 0) for r in v))
print('neu je Commit',c(r['Eingeführt mit'] for r in out if r['Herkunft']=='neu').most_common(14))
