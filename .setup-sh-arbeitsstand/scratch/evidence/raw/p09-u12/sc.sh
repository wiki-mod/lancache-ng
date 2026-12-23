#!/bin/bash
# ShellCheck wie im Auftrag; $1 = Datei; Frist innen
flock /opt/lancache_ng/tmp/docker.lock docker run --rm --network none -v "$1":/s/setup.sh:ro -w /s a062a6c48a07 timeout -k 5 1500 shellcheck --norc -x --enable=all --severity=style -f gcc setup.sh
