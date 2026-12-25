# drive.py <Protokoll> <Befehl> [Muster=Antwort ...]: Terminal-Antworten; ohne Treffer nur Enter
import os,pty,re,select,sys,time
log=open(sys.argv[1],'wb'); rules=[a.split('=',1) for a in sys.argv[3:]]
pid,fd=pty.fork()
if pid==0:
    os.environ['TERM']='dumb'; os.execvp('bash',['bash','-c',sys.argv[2]])
tail=b''; t0=time.time(); frist=int(os.environ.get('FRIST','14000'))
while time.time()-t0<frist:
    r,_,_=select.select([fd],[],[],2)
    if r:
        try: d=os.read(fd,65536)
        except OSError: break
        if not d: break
        log.write(d); log.flush(); tail=(tail+d)[-600:]; continue
    l=re.sub(rb'\x1b\[[0-9;?]*[a-zA-Z]',b'',tail).split(b'\n')[-1].decode(errors='replace')
    if l.rstrip(' ').endswith(':') and l.endswith(' '):
        a=next((x[1] for x in rules if re.search(x[0],l)),'')
        log.write(('«%s»'%a).encode()); os.write(fd,a.encode()+b'\n'); tail=b''
_,st=os.waitpid(pid,0)
print('rc',os.waitstatus_to_exitcode(st),'Dauer',int(time.time()-t0),'s')
