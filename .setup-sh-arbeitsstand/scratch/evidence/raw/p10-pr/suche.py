# Muster aus E-0160 lesen; Treffer am Stand 65a77979 (ganzes Repo) und in der Endfassung (argv[1]), setup.sh je Funktion
import re,subprocess,sys
R=subprocess.run
E=open('/opt/lancache_ng/scratch/setup.sh/evidence/E-0160.md').read()
rows=[]
for l in E.split('\n'):
    m=re.match(r'\| ([A-Z]+-\w+) \| (.*?) \| .*\| `(.*)` \|$',l)
    if m: rows.append(m.groups())
base=R(['git','show','65a77979:setup.sh'],capture_output=True,text=True).stdout; end=open(sys.argv[1]).read()
def fn(t):
    m=[];c='(Ablauf)'
    for l in t.split('\n'):
        x=re.match(r'^(\w+)\(\) *[\{\(]',l); c=x.group(1) if x else c; m.append(c)
        if re.match(r'^[\}\)]$',l): c='(Ablauf)'
    return m
def hits(t,p):
    f=fn(t);h={}
    for i,l in enumerate(t.split('\n')):
        if not l.lstrip().startswith('#') and re.search(p,l): h[f[i]]=h.get(f[i],0)+1
    return h
for n,t,p in rows:
    try: re.compile(p)
    except re.error as e: print(n,'MUSTERFEHLER',e); continue
    a,b=hits(base,p),hits(end,p)
    o=R(['git','grep','-cIP','-e',p,'65a77979','--',':!setup.sh',':!LICENSE',':!*.md',':!*.html',':!*.css',':!*.json'],capture_output=True,text=True)
    if o.returncode>1: print(n,o.stderr)
    s=lambda h:', '.join(k+(f'×{v}' if v>1 else '') for k,v in h.items())
    print(f'## {n} {t}\nMuster: `{p}`\nvorher: {s(a)}\nEnde neu dazu: {s({k:v for k,v in b.items() if k not in a})}\nEnde weiter: {s({k:v for k,v in b.items() if k in a})}\nandere Dateien: '+' '.join(x.replace("65a77979:","") for x in o.stdout.split())+'\n')
print(len(rows),'Faehigkeiten')
