#!/bin/bash
[ -e /.dockerenv ] || { echo "nur im Container starten"; exit 9; }
# curl | bash am Endstand: echtes curl, lokaler Webserver, mit und ohne Terminal
mkdir -p /web/.github/yaml /b && cp /src/setup.sh /web/ && cp /src/.github/yaml/build-manifest.yml /web/.github/yaml/ && cd /web && { python3 -I -m http.server 8099 --bind 127.0.0.1 >/dev/null 2>&1 & } ; sleep 1
for n in apk apt-get docker git ip; do printf '#!/bin/bash\necho "%s $*" >> /aufrufe\n[ %s = ip ] && exec /sbin/ip "$@"\nexit 1\n' $n $n > /b/$n; chmod 755 /b/$n; done; : > /aufrufe
R=$(command -v curl); cat > /b/curl <<C
#!/bin/bash
# lenkt raw.githubusercontent.com auf den lokalen Server; sonst echtes curl
a=(); for x in "\$@"; do [[ "\$x" = https://raw.githubusercontent.com/* ]] && x="http://127.0.0.1:8099/\$(cut -d/ -f7- <<< "\$x")"; a+=("\$x"); done; exec $R "\${a[@]}"
C
chmod 755 /b/curl
export PATH=/b:$PATH U=http://127.0.0.1:8099/setup.sh
f() { echo "== $1"; : > /aufrufe; touch /marke; sleep 1; bash -c "set -o pipefail; $2" > /o 2>&1 < /dev/null; echo "rc $?; Zeilen $(wc -l < /o); Paket-/Docker-/git-Aufrufe: $(cut -d' ' -f1 /aufrufe | sort | uniq -c | tr '\n' ' ')"; head -${3:-4} /o; echo "neue Dateien: $(find / -xdev -newer /marke -type f ! -path '/proc/*' ! -path '/sys/*' ! -name aufrufe ! -path /o | tr '\n' ' ')"; }
f "ohne Befehl" 'curl -fsSL $U | bash' 3
f "Hilfe zu install" 'curl -fsSL $U | bash -s -- install --help' 3
f "install ohne Terminal" 'curl -fsSL $U | setsid bash -s -- install' 12
f "secondary ohne Terminal" 'curl -fsSL $U | setsid bash -s -- secondary' 12
cat > /pty.py <<'P'
import pty,os,sys,time,select
pid,fd=pty.fork()
if pid==0: os.execvp('bash',['bash','-c',sys.argv[1]])
buf=b'';t=time.time();ans=[a.encode()+b'\n' for a in sys.argv[2:]]
while time.time()-t<20:
    r,_,_=select.select([fd],[],[],2)
    if r:
        try: d=os.read(fd,4096)
        except OSError: break
        if not d: break
        buf+=d
    elif ans: os.write(fd,ans.pop(0))
    else: break
os.close(fd)
print(buf.decode(errors='replace')[-1500:])
P
echo "== secondary mit Terminal über curl | bash"; python3 -I /pty.py 'curl -fsSL $U | bash -s -- secondary' latest http://10.0.0.1:8080 | sed 's/\x1b\[[0-9;]*m//g'
echo "== secondary mit Terminal über bash <(curl)"; python3 -I /pty.py 'bash <(curl -fsSL $U) secondary' latest http://10.0.0.1:8080 | sed 's/\x1b\[[0-9;]*m//g'
