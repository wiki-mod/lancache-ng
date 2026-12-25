#!/bin/bash
# start.sh <Baum> <Ordner mit 0.3.2-Dateien> [eins]: startet lauf.sh im Container
R=/opt/lancache_ng/scratch/setup.sh/evidence/raw
docker run --rm --network none --cap-add NET_ADMIN --memory 900m -v "$1":/src:ro -v "$2":/alt:ro -v $R/p09-u07/shim:/p7:ro -v $R/p09-u12/h/shim:/p12:ro -v $R/p13/umzug:/umzug:ro 6457440c39ff bash /umzug/lauf.sh "${3:-}" 2>&1 | grep -v 'level=warning\|WARNING'
