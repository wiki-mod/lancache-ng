import csv,re,sys,subprocess
R='/opt/lancache_ng/scratch/setup.sh/'; W='/opt/lancache_ng/worktree/1683_setup_sh_owners/setup.sh'
L=open(W,encoding='utf-8').read().split('\n')
for r in csv.DictReader(open(R+'matrix.tsv',encoding='utf-8',newline=''),delimiter='\t',quoting=csv.QUOTE_NONE):
    if r['Herkunft']!='neu' or not any(c in r['Fähigkeit'] for c in sys.argv[1:]): continue
    a=int(r['Zeile']); b=L[a-1:a-1+int(r['Zeilen'])]
    b=[re.sub(r'\$\{(\w+)\}',r'$\1',re.sub(r'^    ',' ',x.replace('        ','  '))) for x in b if x.strip() and not x.strip().startswith('#')]
    print(f"## {r['Funktion']} [{r['Fähigkeit']}] {r['Eingeführt mit']} {r['Anzahl Aufrufer']}x: {r['Aufrufer'][:110]}"); print('\n'.join(b[1:-1] if len(b)>2 else b))
