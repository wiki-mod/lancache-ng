# Antwortdienst: HTTP "ok" auf 80 und 8080, DNS-A 192.0.2.20 auf 53 (UDP) je Adresse
import http.server,socket,struct,threading
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200); self.end_headers(); self.wfile.write(b'ok')
    do_HEAD=do_GET
    def log_message(self,*a): pass
for p in (80,8080): threading.Thread(target=http.server.ThreadingHTTPServer(('0.0.0.0',p),H).serve_forever,daemon=True).start()
def dns(ip):
    u=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); u.bind((ip,53))
    while True:
        d,a=u.recvfrom(1500); e=12
        while d[e]: e+=d[e]+1
        q=d[12:e+5]
        u.sendto(d[:2]+b'\x81\x80\0\1\0\1\0\0\0\0'+q+b'\xc0\x0c\0\1\0\1'+struct.pack('>IH',60,4)+bytes([192,0,2,20]),a)
t=[threading.Thread(target=dns,args=(ip,)) for ip in ('127.0.0.1','127.0.0.2','192.0.2.20')]
for x in t: x.start()
