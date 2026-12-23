#!/bin/bash
# Schnellpruefung: Befunde nur der genannten Funktionen, alt gegen neu (Zahl je Code)
cd "$(dirname "$0")" || exit; . ./fx.sh; Q=h/scq; mkdir -p $Q
for v in alt neu; do f=/opt/lancache_ng/worktree/setup_sh_u11_u12/setup.sh; [[ $v = alt ]] && f=setup-alt.sh; { echo '#!/bin/bash'; fx $f "$@"; } > $Q/$v.sh; done
flock /opt/lancache_ng/tmp/docker.lock docker run --rm --network none -v "$PWD/$Q":/s:ro -w /s a062a6c48a07 timeout -k 5 100 bash -c 'for v in alt neu; do shellcheck --norc -x --enable=all --severity=style -f gcc $v.sh > /tmp/$v; echo "$v $(wc -l < /tmp/$v)"; done; diff <(sed -E "s/^[^ ]+ //" /tmp/alt | sort) <(sed -E "s/^[^ ]+ //" /tmp/neu | sort)'
