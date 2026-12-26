# Probe J-38: .bak und .merged entstehen im echten Ablauf, mit Rechten, Besitzer und Zeit
. /funktionen.sh /w/setup.sh
z() { stat -c '%n %a %u:%g %Y' "$@"; }
F=/q/daemon.json; mkdir -p /q; echo '{"a":1}' > $F; chmod 640 $F; chown 12:34 $F; touch -d @1700000000 $F
copy_with_attributes --content $F $F.bak; echo "rc $?"; z $F $F.bak; cmp $F $F.bak && echo gleich
ln -s daemon.json /q/link; copy_with_attributes --content /q/link /q/link.bak; [[ ! -L /q/link.bak ]] && echo "Link: Inhalt kopiert"
D=/q/v; mkdir $D; echo x=1 > $D/settings; chmod 600 $D/settings; touch -d @1700000001 $D/settings
cmp -s $D/settings $D/settings.merged || copy_with_attributes --content $D/settings $D/settings.merged; z $D/settings $D/settings.merged
copy_with_attributes --content /fehlt /q/x; echo "Quelle fehlt: rc $?"
mkdir -p /q/s/u; echo b > /q/s/u/b; ln /q/s/u/b /q/s/u/c; copy_with_attributes /q/s /q/t; echo "Ordner rc $?"; stat -c '%n Links=%h' /q/t/u/b
copy_with_attributes $F /q/neu/daemon.json; echo "Datei rc $?"; z /q/neu/daemon.json
