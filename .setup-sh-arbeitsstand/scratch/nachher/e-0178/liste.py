import csv,collections,re,subprocess
R='/opt/lancache_ng/scratch/setup.sh/'
B=subprocess.run(['git','-C','/opt/lancache_ng/worktree/1683_setup_sh_owners','show','65a77979:setup.sh'],capture_output=True,text=True).stdout.split('\n')
r=[x for x in csv.DictReader(open(R+'nachher/e-0178/stellen.tsv',encoding='utf-8'),delimiter='\t',quoting=csv.QUOTE_NONE) if x['Vorsortierung'] in('ruft Owner nicht','Owner entfallen oder nativ')]
g=collections.OrderedDict()
for x in sorted(r,key=lambda x:(x['Owner'],x['Gruppe'])): g.setdefault((x['Owner'],x['Gruppe'].split('@')[0]),[]).append(x)
n=0
for (o,e),v in g.items():
    print(f'## {o} [{e}]')
    for x in v:
        n+=1; t=''
        if '@' in x['Gruppe']:
            a=re.findall(r'\d+',x['Gruppe'].split('@')[1])[:2]
            t=' ; '.join(B[int(i)-1].strip()[:90] for i in a)
        print(f"{n} {x['Funktion'][:42]}: {t or '(ganz)'}")
