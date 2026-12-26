# Probe A-8: Schlusszeile der Installation und das Tor davor, gesund und krank
. /funktionen.sh /w/setup.sh
tail -n 1 /w/setup.sh > /tmp/ende.sh; cat /tmp/ende.sh
for w in 0 1; do
  ( wait_for_whole_stack() { return $w; }; install_healthy=1; started_stack_health_gate /d /d/.env || install_healthy=0; . /tmp/ende.sh ); echo "== Tor rc=$w -> Installation endet mit $?"
done
