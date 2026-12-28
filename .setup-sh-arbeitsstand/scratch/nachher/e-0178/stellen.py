import csv,collections,re
R='/opt/lancache_ng/scratch/setup.sh/'; W='/opt/lancache_ng/worktree/1683_setup_sh_owners/setup.sh'
q=lambda p: list(csv.DictReader(open(R+p,encoding='utf-8',newline=''),delimiter='\t',quoting=csv.QUOTE_NONE))
inv=q('inventory.tsv'); n={r['id']:r['symbol'] for r in inv}; m={r['Funktion']:r for r in q('matrix.tsv')}
L=open(W,encoding='utf-8').read().split('\n'); lebt={k:'\n'.join(x for x in L[int(r['Zeile'])-1:int(r['Zeile'])-1+int(r['Zeilen'])] if not x.strip().startswith('#')) for k,r in m.items() if r['Zeile'] and r['Herkunft'] in('neu','gleich','geändert')}
inn=set()
for k,r in m.items():
    if k in lebt: inn.update(range(int(r['Zeile'])-1,int(r['Zeile'])-1+int(r['Zeilen'])))
haupt='\n'.join(x for i,x in enumerate(L) if i not in inn and not x.strip().startswith('#'))
NF={'port_holders':'port_holders_into','free_bind_ip_suggestion':'free_bind_ip_into','env_keys_snapshot':'env_keys_snapshot_into','_env_keys_restore_locked':'env_keys_write_locked','_compose_parse_env_value':'env_file_parse','append_env_line':'append_env_line_locked'}
z=collections.Counter(); out=[]
for r in inv:
    e=[x for x in r['equiv_group'].split(';') if x not in('','-')]; ow=r['owner_candidate'].split(';'); d=r['disposition'].split(';')
    for i,x in enumerate(e):
        if (d[i] if i<len(d) else '?')!='consolidate': continue
        o=ow[i] if i<len(ow) else '?'; o=n.get(o,o); o2=NF.get(o,o); s=r['symbol']; body=lebt.get(s) if not s.startswith('(') else haupt
        if s==o: k='Owner selbst'
        elif body is None: k='Funktion entfallen'
        elif o2 not in lebt: k='Owner entfallen oder nativ'
        elif re.search(r'(?<![\w-])'+re.escape(o2)+r'(?![\w-])',body): k='ruft Owner'
        else: k='ruft Owner nicht'
        z[k]+=1; out.append((x,s,o2,k))
print(sum(z.values()),dict(z))
with open(R+'nachher/e-0178/stellen.tsv','w',encoding='utf-8') as f: f.write('Gruppe\tFunktion\tOwner\tVorsortierung\n'+''.join('\t'.join(t)+'\n' for t in out))
g=collections.defaultdict(list)
for x,s,o,k in out:
    if k=='ruft Owner nicht': g[o].append(s)
print(len(g),'Owner mit Stellen ohne Aufruf'); print('\n'.join(f"{o} ({len(v)}): {', '.join(dict.fromkeys(v))[:210]}" for o,v in sorted(g.items(),key=lambda t:-len(t[1]))))
c=collections.Counter(o for x,s,o,k in out if k.startswith('Owner entf')); print('Owner entfallen/nativ:',c.most_common(60))
