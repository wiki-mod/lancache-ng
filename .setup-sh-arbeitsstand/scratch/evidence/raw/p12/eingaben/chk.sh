cd /opt/lancache_ng/tmp/p10 || exit
docker run --rm --network none --memory 5g -v "$PWD":/w:ro 6457440c39ff sh -c "timeout 280 shellcheck --norc -x --enable=all --severity=style -f gcc /w/$1" 2>&1 | grep -v WARNING | cut -c1-230; echo "sc=${PIPESTATUS[0]}"
docker run --rm -i --network none 6457440c39ff shfmt --to-json < $1 > $1.json; U=$(find /opt/lancache_ng/scratch/setup.sh /opt/lancache_ng/tmp -name unbehandelt.py | head -1); python3 -I "$U" $1.json $1 | grep -i mitte | head
