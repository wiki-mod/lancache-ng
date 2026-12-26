for x in $LISTE; do for V in alt neu; do export V; rm -rf /w /p; ln -s /r/$V /p
 timeout -k 5 150 bash /q/$x.sh > /out/$x-$V.txt 2>&1; echo "$x $V exit $?"; done; done
