# Probe A-2: Setzer des Links, gut, erneut und nicht schreibbar
. /funktionen.sh /w/setup.sh
channel_active_link() { echo "$L"; }
mkdir -p /q/latest /q/nightly; L=/q/current
for d in /q/latest /q/nightly /q/nightly; do set_active_channel_dir $d; echo "rc $? -> $(readlink $L)"; done
L=/fehlt/current; set_active_channel_dir /q/latest; echo "Ziel fehlt: rc $?, der Aufrufer läuft weiter"
( set_active_channel_dir /q/latest || exit $?; echo "darf nicht erscheinen" ); echo "Checkout-Weg: rc $?"
