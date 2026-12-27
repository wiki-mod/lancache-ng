import socket,threading
def tcp():
    s=socket.create_server(('0.0.0.0',53))
    while 1:
        c,_=s.accept(); u=socket.create_connection(('1.1.1.1',53),5); d=c.recv(65535); u.sendall(d); c.sendall(u.recv(65535)); c.close(); u.close()
threading.Thread(target=tcp,daemon=True).start()
s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); s.bind(('0.0.0.0',53))
while 1:
    d,a=s.recvfrom(4096)
    def f(d=d,a=a):
        u=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); u.settimeout(4)
        try: u.sendto(d,('1.1.1.1',53)); s.sendto(u.recv(4096),a)
        except OSError: pass
    threading.Thread(target=f,daemon=True).start()
