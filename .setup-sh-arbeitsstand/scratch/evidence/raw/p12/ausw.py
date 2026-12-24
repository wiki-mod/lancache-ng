import json,re
J='/root/.claude/projects/-opt-lancache-ng/5b5168e3-b07c-42c4-a2af-60ab532e8739/subagents/workflows/wf_1103ff3c-3b8/journal.jsonl'
lab={};E={}
for z in open(J):
    d=json.loads(z)
    if d['type']=='started': lab[d['agentId']]=d['label']
    elif d['type']=='result': E[lab[d['agentId']]]=d['result']
for t in sorted(E):
    soll=re.findall(r'(?m)^FUNKTION (\S+)',open(f'gp2/{t}.txt').read())
    if t=='teil8': soll+=re.findall(r'(?m)^FUNKTION (\S+)',open('gp2/entfallen.txt').read())
    ist=[f['name'] for f in E[t]['funktionen']]
    print('#####',t,'soll',len(soll),'ist',len(ist),'fehlt',sorted(set(soll)-set(ist)),'fremd',sorted(set(ist)-set(soll)),'| nicht gelesen:',E[t]['nicht_gelesen'][:200])
    for f in E[t]['funktionen']:
        for k in('verloren','verdacht'):
            v=f[k].strip()
            if v and v not in('-','leer','keins','nichts','keiner'): print(f"{f['name']} [{k}] {v}")
