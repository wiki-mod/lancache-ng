#!/usr/bin/env bash
# Ordnet grep -n Treffer (stdin) den engsten Inventarzeilen zu; Spalte 20 zeigt die Gruppe, falls die Zeile im Bereich liegt.
set -euo pipefail
awk -F'\t' 'NR==FNR { if (FNR>1) { id[FNR]=$1; a[FNR]=$3; b[FNR]=$4; sym[FNR]=$5; eg[FNR]=$20; cap[FNR]=$19; n=FNR } next }
{ l=$0; sub(/:.*/, "", l); l+=0; best=0; w=1e9
  for (i=2;i<=n;i++) if (a[i]<=l && b[i]>=l && b[i]-a[i]<w) { best=i; w=b[i]-a[i] }
  g="-"; if (best) { g=""; m=split(eg[best], t, ";"); for (k=1;k<=m;k++) { s=t[k]; if (s !~ /@/) { g=g s " "; continue } split(s, p, "@"); r=split(p[2], q, ","); for (j=1;j<=r;j++) { split(q[j], e, "-"); lo=e[1]+0; hi=(e[2]==""?lo:e[2]+0); if (l>=lo && l<=hi) g=g p[1] " " } } if (g=="") g="(keine)" }
  txt=$0; sub(/^[0-9]+:[ \t]*/, "", txt)
  printf "%d [%s %s | %s | %s] %s\n", l, (best?id[best]:"?"), (best?sym[best]:"?"), (best?cap[best]:"?"), g, substr(txt,1,120) }' "$1" -
