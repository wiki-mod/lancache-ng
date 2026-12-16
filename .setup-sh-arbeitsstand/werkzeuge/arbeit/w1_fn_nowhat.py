# Funktionen ohne direkt darüberliegenden What-Block
import subprocess, re, sys
R='/opt/lancache_ng/maincheckout_current_dev_do_NOT_work_here'
fn=re.compile(r'^\s*([A-Za-z_][A-Za-z0-9_]*)\s*\(\)\s*\{')
for rev in sys.argv[1:]:
    L=subprocess.run(['git','-C',R,'show',f'{rev}:setup.sh'],capture_output=True,text=True).stdout.split('\n')
    out=[]
    for i,l in enumerate(L):
        m=fn.match(l)
        if not m: continue
        j=i-1; ok=False
        while j>=0 and L[j].lstrip().startswith('#'):
            if L[j].lstrip().startswith('# What:'): ok=True; break
            j-=1
        if not ok: out.append(f'{i+1}:{m.group(1)}:indent={len(l)-len(l.lstrip())}')
    print(rev,len(out)); print('  '+'\n  '.join(out))
