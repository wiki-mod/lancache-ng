import socket,sys,time
# listen.py addr port proto [dev]; "::only" = nur IPv6
a,p,pr=sys.argv[1],int(sys.argv[2]),sys.argv[3]; dev=sys.argv[4] if len(sys.argv)>4 else ""
only=a=="::only"; a="::" if only else a
f=socket.AF_INET6 if ":" in a else socket.AF_INET
s=socket.socket(f,socket.SOCK_STREAM if pr=="tcp" else socket.SOCK_DGRAM)
s.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1)
if f==socket.AF_INET6: s.setsockopt(socket.IPPROTO_IPV6,socket.IPV6_V6ONLY,1 if only else 0)
if dev: s.setsockopt(socket.SOL_SOCKET,25,dev.encode()+b"\0")
s.bind((a,p)); pr=="tcp" and s.listen(1); print("ok",flush=True); time.sleep(600)
