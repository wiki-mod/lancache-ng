. /funktionen.sh /w/setup.sh; set +e
CHANNEL_LINK_NAME=current; DEFAULT_INSTALL_DIR=/tmp/r; PROD_STACK_REL=deploy/prod
t() { echo "$1: $(readlink /tmp/r/setup.sh || cat /tmp/r/setup.sh 2>/dev/null || echo fehlt)"; }
mkdir -p /tmp/r/nightly; echo code > /tmp/r/nightly/setup.sh
link_top_setup_sh; t "ohne current"
ln -s nightly /tmp/r/current; link_top_setup_sh; t "mit current"
link_top_setup_sh; t "zweites Mal"
rm /tmp/r/setup.sh; echo eigen > /tmp/r/setup.sh; link_top_setup_sh; t "echte Datei"
