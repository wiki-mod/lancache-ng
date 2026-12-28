import re,sys,collections
L=open(sys.argv[1],encoding='utf-8').read().split('\n'); fn='(Hauptteil)'; S=[]
for i,l in enumerate(L,1):
    m=re.match(r'([A-Za-z_]\w*)\(\) *[({]',l)
    if m: fn=m[1]; continue
    if l in('}',')'): fn='(Hauptteil)'; continue
    t=l.strip()
    if not t or t[0]=='#' or t in('fi','done','else','esac',';;','then','do','}',')'): continue
    t=re.sub(r"\$'[^']*'|'[^']*'",'S',t)
    t=re.sub(r'\$\{[^}]*\}|\$\w+|\$[@#?*!]','V',t)
    t=re.sub(r'"[^"$]*"','T',t); t=re.sub(r'\b\d+\b','N',t)
    t=re.sub(r'\b[a-z_]\w*(\+?=)',r'v\1',t); t=re.sub(r'^local .*','local',t)
    if t=='local': continue
    S.append((fn,i,t))
k=int(sys.argv[2]); G=collections.defaultdict(list)
for a in range(len(S)-k+1):
    w=S[a:a+k]
    if len({x[0] for x in w})==1: G[tuple(x[2] for x in w)].append(a)
seen=set();n=0
for key,v in sorted(G.items(),key=lambda x:x[1][0]):
    if len({S[a][0] for a in v})<2 or all(a-1 in seen for a in v):
        if len({S[a][0] for a in v})>1: seen.update(v)
        continue
    seen.update(v); n+=1
    print(f'## {n} | '+', '.join(f'{S[a][0]}:{S[a][1]}' for a in v[:8]))
    a=v[0]; print('\n'.join('   '+L[S[a+j][1]-1].strip()[:150] for j in range(k)))
