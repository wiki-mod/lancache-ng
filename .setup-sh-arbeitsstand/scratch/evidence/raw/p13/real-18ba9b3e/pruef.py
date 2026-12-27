# pruef.py: Geheimnisse beider Hosts in den Protokollen suchen, ersetzen, Fundstellen melden (Werte nie ausgeben)
import subprocess,re,glob,os
v={}
F="find /opt/lancache-ng /srv /root /env.gut /etc/lancache -name '.env*' -type f -exec cat {} + 2>/dev/null; true"
def nimm(h,t):
    for m in re.finditer(r'^([A-Z_]*(?:TOKEN|KEY|SECRET|PASSWORD|HASH|COMMUNITY)[A-Z_]*)=["\']?([^"\'\n]{8,})',t,re.M): v[m[2]]=h+':'+m[1]
for h in('primary','secondary','alt','alpine','neu'):
    subprocess.run(['docker','start','setupsh-'+h],capture_output=True)
    r=subprocess.run(['docker','exec','setupsh-'+h,'sh','-c',F],capture_output=True); t=r.stdout.decode(errors='replace')
    n=len(v); nimm(h,t); print(h,'rc',r.returncode,'neue Werte',len(v)-n)
import tarfile
for a in('v032.tar.gz','prod.tar.gz','sec.tar.gz'):
    with tarfile.open(a) as z:
        for m in z:
            if m.isfile() and m.name.rsplit('/',1)[-1].startswith('.env'): nimm(a,z.extractfile(m).read().decode(errors='replace'))
v['Probe+Wort/2026=x']='Testpasswort'
print(len(v),'Werte geprüft')
for f in sorted(glob.glob('*.log')+glob.glob('*.txt')):
    d=open(f,errors='replace').read()
    for s,n in v.items():
        if s in d: print(f,n,d.count(s)); d=d.replace(s,'<geheim>')
    d=re.sub(r'(token: )[0-9a-f]{32,}',r'\1<geheim>',d); d=re.sub(r'("-c" ")[0-9a-f]{32,}',r'\1<geheim>',d)
    for r in(r'[0-9a-f]{64}(?!:)',r'192\.168\.1\.\d+',r'gh[ps]_\w+',r'github_pat_\w+',r'PRIVATE KEY',r'password: \S+'):
        for m in re.findall(r,d): print(f,'Muster',r); break
    d=re.sub(r'\x1b\[[0-9;?]*[a-zA-Z]','',d).replace('\r','\n'); d=re.sub(r'\n\s*\n+','\n',d)
    open('rein/'+f,'w').write(d)
