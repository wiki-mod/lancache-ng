# python3 -I fahrer.py <container> <protokoll> <befehl> [muster=antwort ...]: Terminal für setup.sh im Testcontainer
import os,pty,re,select,sys,time
c,log,cmd=sys.argv[1:4]; ans=[a.split('=',1) for a in sys.argv[4:]]
pid,fd=pty.fork()
if pid==0: os.execvp('docker',['docker','exec','-it','-e','TERM=xterm',c,'bash','-c',cmd])
out=open(log,'wb',0); buf=b''; last=time.time(); end=time.time()+2400; n={}
while time.time()<end:
    r,_,_=select.select([fd],[],[],1)
    if r:
        try: d=os.read(fd,65536)
        except OSError: break
        if not d: break
        out.write(d); buf=(buf+d)[-4000:]; last=time.time(); continue
    line=re.sub(r'\x1b\[[0-9;?]*[a-zA-Z]','',buf.decode('utf-8','replace')).split('\n')[-1].split('\r')[-1].strip()
    if time.time()-last>4 and line and re.search(r'[:?\]>]$',line):
        n[line]=n.get(line,0)+1
        if n[line]>3: out.write(b'\n[FAHRER: Frage kommt immer wieder, Abbruch]\n'); os.write(fd,b'\x03'); time.sleep(5); break
        a=next((v for k,v in ans if re.search(k,line)),'')
        out.write(('\n[FAHRER antwortet: %s]\n'%('ENTER' if a=='' else a)).encode()); os.write(fd,a.encode()+b'\r'); buf=b''; last=time.time()
_,st=os.waitpid(pid,0); out.write(b'\n[FAHRER: Exitcode %d]\n'%os.waitstatus_to_exitcode(st))
