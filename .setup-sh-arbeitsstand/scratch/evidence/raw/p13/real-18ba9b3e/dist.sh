# dist.sh <name> <image> <vorbereitung>: install-requirements per curl | bash auf einer Distribution
N=setupsh-$1; B=cld/1683-setup-sh-owners
docker run -d --name $N --privileged --cgroupns=private --memory 2000m --network setupsh-net -v /var/lib/docker --tmpfs /run "$2" sh -c "$3" >/dev/null || exit 1
for i in $(seq 60); do docker exec $N sh -c 'test -e /bereit' 2>/dev/null && break; sleep 3; done
docker exec $N mkdir -p /cov; docker cp -q cov.env $N:/cov/env; docker cp -q cov.sh $N:/cov/cov.sh; docker exec -d $N sh /cov/cov.sh; sleep 1
timeout 500 python3 -I fahrer.py $N dist-$1.log "curl -fsSL https://raw.githubusercontent.com/wiki-mod/lancache-ng/$B/setup.sh | BASH_ENV=/cov/env LANCACHE_SETUP_GIT_REF=$B bash -s -- install-requirements"
sed 's/\x1b\[[0-9;?]*[a-zA-Z]//g' dist-$1.log | tr '\r' '\n' | grep -aE '✓|✗|⚠|▶|FAHRER|rror' | cut -c1-230 | uniq | tail -14
docker exec $N sh -c 'docker --version; docker compose version; docker buildx version; docker info --format "Server {{.ServerVersion}}"' 2>&1 | cut -c1-120
