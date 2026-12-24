#!/bin/bash
[ -e /.dockerenv ] || { echo "nur im Container starten"; exit 9; }
# H17: list-prompts bis zum Ende ohne git; Paketwerkzeuge protokollieren nur. $1 = Fassung
mkdir -p /r /b && cp -a /src/. /r/ && rm -rf /r/.git && cp /w/$1.sh /r/setup.sh && cd /r && git init -q . && git -c user.name=a -c user.email=a@b commit -q --allow-empty -m a
for d in /usr/local/bin /usr/bin /bin /usr/sbin /sbin; do for f in "$d"/*; do n=${f##*/}; case "$n" in git|apk|apt-get|docker) continue;; *) ;; esac; [ -e "/b/$n" ] || ln -s "$f" "/b/$n"; done; done 2>/dev/null
for n in apk apt-get docker; do printf '#!/bin/bash\necho "%s $*" >> /aufrufe\nexit 1\n' $n > /b/$n; chmod 755 /b/$n; done
: > /aufrufe; printf '\n192.168.1.10\n' > /antwort
find / -xdev -newer /antwort -type f ! -path '/proc/*' ! -path '/sys/*' 2>/dev/null | sort > /vor
PATH=/b /b/bash /r/setup.sh list-prompts /antwort > /o 2>/e < /dev/null; echo "rc=$? Fragen=$(grep -c ^PROMPT /o)"; grep ^PROMPT /o | tail -2; tail -3 /e
echo "Paket- und Docker-Aufrufe: $(wc -l < /aufrufe)"; cat /aufrufe; echo "git im PATH: $(PATH=/b /b/bash -c 'type git' 2>&1)"
echo "neue Dateien:"; find / -xdev -newer /antwort -type f ! -path '/proc/*' ! -path '/sys/*' 2>/dev/null | sort | comm -13 /vor - | grep -vE '^/(o|e|vor|aufrufe)$'
