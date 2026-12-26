# Probe J-42: os-release in /etc, nur in /usr/lib, nirgends
. /funktionen.sh /w/setup.sh
f() { echo "$1: ID=[$(os_release_field ID)] CODENAME=[$(os_release_field VERSION_CODENAME)] rc $?"; }
rm -f /etc/os-release /usr/lib/os-release; f "keine Datei"
printf 'ID=arch\n' > /usr/lib/os-release; f "nur /usr/lib"
printf 'ID="debian"\nVERSION_CODENAME=trixie\n' > /etc/os-release; f "/etc gewinnt"
