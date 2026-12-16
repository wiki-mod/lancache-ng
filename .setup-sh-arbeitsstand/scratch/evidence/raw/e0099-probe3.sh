#!/bin/sh
# E-0099 Probe 3 (H6): names of UID 100/101 and GID 101/10001 in host base images
for u in 100 101; do printf 'uid%s=%s ' "$u" "$(awk -F: -v u=$u '$3==u{print $1}' /etc/passwd)"; done
for g in 101 10001; do printf 'gid%s=%s ' "$g" "$(awk -F: -v g=$g '$3==g{print $1}' /etc/group)"; done
printf 'nginx=%s\n' "$(awk -F: '$1=="nginx"{print $3}' /etc/passwd)"
