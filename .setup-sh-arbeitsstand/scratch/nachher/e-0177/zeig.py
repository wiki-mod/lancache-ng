import re,sys
L=open('/opt/lancache_ng/worktree/1683_setup_sh_owners/setup.sh',encoding='utf-8').read().split('\n')
for n in sys.argv[1:]:
    a=next((i for i,l in enumerate(L) if re.match(re.escape(n)+r'\(\)\s*[{(]',l)),None)
    if a is None: print('## FEHLT',n); continue
    b=next(i for i in range(a,len(L)) if re.match(r'^[})]',L[i]) or (i==a and re.search(r'[})]$',L[i]) and not L[i].endswith(('{','('))))
    print(f'## {n} {a+1}'); print('\n'.join(re.sub(r'\$\{(\w+)\}',r'$\1',x.replace('    ',' '))[:210] for x in L[a+1:b] if x.strip() and not x.strip().startswith('#')))
