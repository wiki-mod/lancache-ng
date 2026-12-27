rm -f /tmp/treffer
for i in $(seq 1 20000); do
  f=$(find /opt/lancache-ng -name '.env.before.*' 2>/dev/null | head -1)
  if [ -n "$f" ]; then
    ps -eo pid,ppid,stat,args | cut -c1-150 > /tmp/ps
    for p in $(pgrep -x setup.sh); do if tr '\0' ' ' < /proc/$p/cmdline | grep -q '^/bin/bash /opt/lancache-ng/nightly/setup.sh secondary .*--rotate'; then
      pp=$(ps -o ppid= -p $p); tr '\0' ' ' < /proc/$((pp))/cmdline | grep -q '^/bin/bash /opt/lancache-ng/nightly/setup.sh secondary .*--rotate' && continue
      echo "$f $p" > /tmp/treffer; grep -E 'SigIgn|SigCgt|SigBlk' /proc/$p/status >> /tmp/treffer; kill -TERM $p; exit; fi; done
  fi; sleep 0.01
done
