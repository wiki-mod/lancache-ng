I=ghcr.io/wiki-mod/lancache-ng/services:nightly
t() { n=0; for i in $(seq 15); do docker run --rm --entrypoint true -v $1:/host/x:ro $I >/tmp/o 2>&1 && n=$((n+1)); done; echo "docker $1: $n von 15 ok"; }
b() { n=0; mkdir -p /tmp/z; : > /tmp/zf; for i in $(seq 40); do if [ -d $1 ]; then T=/tmp/z; else T=/tmp/zf; fi; unshare -m mount --bind $1 $T 2>/tmp/e && n=$((n+1)); done; echo "bind $1: $n von 40 ok $(tail -1 /tmp/e)"; }
b /proc/1/net/dev; b /proc/1/net/stat; b /proc/1/net; b /proc/stat; b /proc/1/mounts
t /proc/1/net/dev; t /proc/1/net/stat; t /proc/1/net; t /proc/stat
echo "runc:"; apt-cache policy runc docker.io | grep -E 'Installed|^[a-z]'; echo "Kernel $(uname -r)"
