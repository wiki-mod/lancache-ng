# lesen.py <pid von drive.py> <Protokoll>: übernimmt das Terminal, wenn drive.py nicht mehr liest
import ctypes,os,sys
pid=int(sys.argv[1]); libc=ctypes.CDLL(None,use_errno=True)
m=[f for f in os.listdir(f'/proc/{pid}/fd') if 'ptmx' in os.readlink(f'/proc/{pid}/fd/{f}')]
p=os.pidfd_open(pid); fd=libc.syscall(438,p,int(m[0]),0)
assert fd>=0,os.strerror(ctypes.get_errno())
with open(sys.argv[2],'ab') as log:
    while True:
        try: d=os.read(fd,65536)
        except OSError: break
        if not d: break
        log.write(d); log.flush()
