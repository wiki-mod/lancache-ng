export LANCACHE_SETUP_GIT_REF=cld/1683-setup-sh-owners LANCACHE_SETUP_REF_RUNS=cld/1683-setup-sh-owners
for f in alt neu; do rm -rf /leer; mkdir /leer; cd /leer; cat /k/$f.sh | timeout 200 bash -s -- list-prompts > /$f.txt 2>&1; echo "$f rc=$? Zeilen=$(wc -l < /$f.txt) Fragen=$(grep -c ^PROMPT /$f.txt) Dateien daneben=$(ls -A /leer | wc -l)"; done
diff /alt.txt /neu.txt && echo GLEICH; tail -6 /neu.txt
