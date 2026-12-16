# Nachbildung von config::read_raw/read_file (lng-cur.rs 3620-3649): split_once('='), trim, später gewinnt, .local ergänzt, "$"-Werte fallen weg.
import sys
def read_raw(p):
    out={}
    try: t=open(p).read()
    except FileNotFoundError: return out
    for line in t.splitlines():
        if '=' not in line: continue
        k,v=line.split('=',1); k=k.strip()
        if k and not k.startswith('#'): out[k]=v.strip()
    return out
a=read_raw(sys.argv[1]); a.update(read_raw(sys.argv[1]+'.local'))
a={k:v for k,v in a.items() if '$' not in v}
for k in "ABCDEFGHIJKLMNOPQRS":
    print(k+"\t"+(repr("["+a[k]+"]") if k in a else "'<fehlt>'"))
