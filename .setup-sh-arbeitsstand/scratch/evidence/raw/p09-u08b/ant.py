# Startet $@ an einem pty und beantwortet Fragen: ANT='regex=antwort;...', sonst Enter. SIG=text:signal schickt ein Signal.
import os,pty,re,select,sys,time,signal
regeln=[r.rsplit('=',1) for r in os.environ.get('ANT','').split(';') if r]; sig=os.environ.get('SIG','').rsplit(':',1)
pid,fd=pty.fork()
if pid==0: os.execvp(sys.argv[1],sys.argv[1:])
puf='';alles='';letzte=time.time();getan=False
while True:
    r,_,_=select.select([fd],[],[],0.4)
    if r:
        try: d=os.read(fd,65536).decode('utf8','replace')
        except OSError: break
        if not d: break
        puf+=d; alles+=d; letzte=time.time()
        if len(sig)==2 and not getan and sig[0] in alles: os.kill(pid,getattr(signal,'SIG'+sig[1])); getan=True
    elif re.search(r'(\]|:|\?)[^\n]{0,20}\s*$',re.sub(r'\x1b\[[0-9;]*[a-zA-Z]','',puf)[-200:]):
        z=re.sub(r'\x1b\[[0-9;]*[a-zA-Z]','',puf).split('\n')[-1]; a=next((w for m,w in regeln if re.search(m,z)),''); os.write(fd,(a+'\n').encode()); puf=''
_,st=os.waitpid(pid,0); sys.stdout.write(re.sub(r'\x1b\[[0-9;]*[a-zA-Z]|\r','',alles)); sys.exit(os.waitstatus_to_exitcode(st)&255)
