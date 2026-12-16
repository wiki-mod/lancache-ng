#!/usr/bin/env bash
# E-0071 Gegenprobe: Kantenmenge Y->X aus Spalte 10 (calls: name@l, &name@l; Name = Symbol einer FUNC/NFUNC)
# gegen die Kantenmenge aus Spalte 17 (I-Y@l, &I-Y@l). Ausgabe: Differenzen (leer = gleich); rc 1 bei Differenz.
set -euo pipefail
inv="${1:?inventory.tsv fehlt}"
export TMPDIR="${TMPDIR:?}"
a=$(mktemp "${TMPDIR:?}/e0071a.XXXXXX"); b=$(mktemp "${TMPDIR:?}/e0071b.XXXXXX")
trap 'rm -f -- "${a:?}" "${b:?}"' EXIT
awk -F'\t' 'NR==1 || $2=="K" {next} ($2=="FUNC"||$2=="NFUNC") { if ($5 in id) dup[$5]=1; id[$5]=$1 } { calls[$1]=$10 }
    END { for (d in dup) { print "DOPPELTES SYMBOL " d > "/dev/stderr"; bad=1 }
          for (y in calls) { n=split(calls[y],c,";"); for (i=1;i<=n;i++) { e=c[i]; amp=(e ~ /^&/); sub(/^&/,"",e); nm=e; sub(/@.*/,"",nm); l=e; sub(/^[^@]*@/,"",l)
              if (nm in id) print y "\t" id[nm] "\t" (amp?"&":"") l } }
          if (bad) exit 1 }' "$inv" | sort -u > "${a:?}"
awk -F'\t' 'NR==1 || $2=="K" {next} { n=split($17,c,";"); for (i=1;i<=n;i++) { e=c[i]; if (e !~ /^&?I-[0-9]+@[0-9]+$/) continue
              amp=(e ~ /^&/); sub(/^&/,"",e); y=e; sub(/@.*/,"",y); l=e; sub(/^[^@]*@/,"",l); print y "\t" $1 "\t" (amp?"&":"") l } }' "$inv" | sort -u > "${b:?}"
printf 'calls: %s Kanten, callers: %s Kanten\n' "$(wc -l < "${a:?}")" "$(wc -l < "${b:?}")"
diff "${a:?}" "${b:?}"
