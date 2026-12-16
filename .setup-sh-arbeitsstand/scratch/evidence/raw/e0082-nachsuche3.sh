# C008 Nachsuche 3: I-0204 – gleichnamige Shell-Variablen der vier Image-Schlüssel; Exporte; Compose-Vorrang Prozess vor Datei
B=/opt/lancache_ng/scratch/setup.sh/.arbeit/e0078-sotprobe/cur/setup.sh
s() { printf '\n$ %s\n' "$1"; bash -c "$1" | sed 's/[[:space:]]*$//'; printf '[rc=%s]\n' "${PIPESTATUS[0]}"; }
export B
s 'grep -nE "(^|[^A-Za-z0-9_])(export |local |declare [-a-z]* ?)?LANCACHE_IMAGE_(TAG|CHANNEL|REGISTRY|PREFIX)=" "$B" | cut -c1-170'
s 'grep -nE "printf -v|declare -g|read -r[a-z ]*LANCACHE_IMAGE" "$B" | cut -c1-170'
s 'grep -nE "^[[:space:]]*export [A-Z]" "$B" | cut -c1-170'
s 'grep -nE "LANCACHE_IMAGE_(TAG|CHANNEL|REGISTRY|PREFIX)" "$B" | grep -v "shell_or_env_value\|get_env_var\|set_env_key\|^[0-9]*:[[:space:]]*#" | cut -c1-170'
s 'git -C /opt/lancache_ng/maincheckout_current_dev_do_NOT_work_here show origin/current_dev:deploy/prod/docker-compose.yml | grep -n "LANCACHE_IMAGE_" | cut -c1-170'
