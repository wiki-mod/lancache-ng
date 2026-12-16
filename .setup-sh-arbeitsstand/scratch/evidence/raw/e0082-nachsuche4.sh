# C008 Nachsuche 4: Compose-Interpolationsnamen gegen übliche Prozessvariablen; set -a/source in setup.sh
M=/opt/lancache_ng/maincheckout_current_dev_do_NOT_work_here
B=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0078-sotprobe/cur/setup.sh
s() { printf '\n$ %s\n' "$1"; bash -c "$1" | sed 's/[[:space:]]*$//'; printf '[rc=%s]\n' "${PIPESTATUS[0]}"; }
export M B
s 'git -C "$M" show origin/current_dev:deploy/prod/docker-compose.yml > /opt/lancache_ng/tmp/e0082-compose.yml && grep -oE "\\\$\\{[A-Za-z_][A-Za-z0-9_]*" /opt/lancache_ng/tmp/e0082-compose.yml | sed "s/^..//" | sort -u | tr "\n" " "; echo'
s 'grep -oE "\\\$\\{[A-Za-z_][A-Za-z0-9_]*" /opt/lancache_ng/tmp/e0082-compose.yml | sed "s/^..//" | sort -u | grep -xE "TZ|HOME|USER|PATH|SHELL|LANG|LC_ALL|PWD|TERM|LOGNAME|HOSTNAME|SUDO_USER|MAIL|DISPLAY|EDITOR|http_proxy|https_proxy|HTTP_PROXY|HTTPS_PROXY|NO_PROXY|no_proxy|DOCKER_HOST|COMPOSE_PROJECT_NAME|COMPOSE_FILE|COMPOSE_PROFILES"'
s 'grep -nE "set -a|set -o allexport|^[[:space:]]*(source|\\.) [^/]*env" "$B" | cut -c1-160'
s 'grep -n "env -i\|env -u" "$B" | cut -c1-200'
