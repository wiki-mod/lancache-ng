# W-1: Stilmerkmale von setup.sh je First-Parent-Commit auf origin/current_dev
import subprocess, re, sys
R='/opt/lancache_ng/maincheckout_current_dev_do_NOT_work_here'
def g(*a): return subprocess.run(['git','-C',R,*a],capture_output=True,text=True,errors='replace').stdout
revs=[l.split(' ',2) for l in g('log','origin/current_dev','--first-parent','--format=%h %ad %s','--date=short','--','setup.sh').splitlines()]
fn=re.compile(r'^([a-z_][a-z0-9_]*)\s*\(\)\s*\{')
print('\t'.join('commit date lines funcs what why from fn_with_what w_le60 ind4 ind2 tabs dbr sbr print_ die echo set_e head'.split()))
for h,d,s in reversed(revs):
    t=g('show',f'{h}:setup.sh')
    L=t.split('\n')
    funcs=0; fw=0
    for i,l in enumerate(L):
        if fn.match(l):
            funcs+=1
            j=i-1
            while j>=0 and L[j].lstrip().startswith('#'):
                if L[j].lstrip().startswith('# What:'): fw+=1; break
                j-=1
    what=[l for l in L if l.lstrip().startswith('# What:')]
    w60=sum(1 for l in what if len(l.strip())<=60)
    why=sum(1 for l in L if l.lstrip().startswith('# Why:'))
    frm=sum(1 for l in L if l.lstrip().startswith('# From:'))
    ind4=sum(1 for l in L if re.match(r'^    \S',l)); ind2=sum(1 for l in L if re.match(r'^  \S',l)); tabs=sum(1 for l in L if l.startswith('\t'))
    dbr=t.count('[[ '); sbr=len(re.findall(r'(?<!\[)\[ ',t))
    pr=len(re.findall(r'\bprint_(step|ok|warn|error|skip)\b',t)); die=len(re.findall(r'\bdie\b',t)); echo=len(re.findall(r'\becho\b',t))
    sete='y' if re.search(r'^set -[a-z]*e',t,re.M) else 'n'
    print('\t'.join(map(str,[h,d,len(L),funcs,len(what),why,frm,fw,w60,ind4,ind2,tabs,dbr,sbr,pr,die,echo,sete,s[:50]])))
