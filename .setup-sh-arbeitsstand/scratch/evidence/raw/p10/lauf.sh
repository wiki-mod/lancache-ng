mkdir /w && cp -a /src/. /w/ && cd /w; C=$(bash -c 'sed -n "/^case \"\${setup_command}\" in/,/^esac/p" /src/setup.sh | grep -oE "^    [a-z][a-z-]*( \| [a-z-]+)*\)" | tr -d " )" | tr "|" "\n" | sort -u'); echo "Befehle: $(echo $C)"; sleep 1; touch /marke
for c in $C; do timeout 60 bash setup.sh $c --help > /out.txt 2>/err.txt </dev/null; rc=$?; [ $rc = 0 ] && [ -s /out.txt ] || echo "HILFE $c rc=$rc $(head -c 150 /err.txt)"; grep -q $'\033' /out.txt /err.txt && echo "FARBE $c"; done
timeout 60 bash setup.sh quatsch > /out.txt 2>/err.txt </dev/null; echo "unbekannt rc=$? stdout=$(wc -c </out.txt) stderr=$(head -2 /err.txt | tr '\n' ' ')"
timeout 60 bash setup.sh install > /out.txt 2>/err.txt </dev/null; echo "install ohne Terminal rc=$?"; tail -2 /err.txt; grep -c $'\033' /out.txt /err.txt
echo "geaendert:"; find / -xdev -newer /marke -type f ! -path '/proc/*' ! -path '/sys/*' ! -name out.txt ! -name err.txt | head
