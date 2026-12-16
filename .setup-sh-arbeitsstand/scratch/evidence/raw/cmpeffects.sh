#!/usr/bin/env bash
# Abgleich: externer Befehl mit festgelegter Effektklasse -> passende Klasse in effects_direct des Elements. Nur lesend.
# Aufruf: bash cmpeffects.sh <scratch-dir>
set -u
INV=$1/inventory.tsv
OUT=$(mktemp) || exit 2
ERRLOG=$(mktemp) || exit 2
PRUEF_AUFRAEUMEN="${OUT} ${ERRLOG}"
# shellcheck source=SCRIPTDIR/pruef-stderr.sh
source "$(dirname "${BASH_SOURCE[0]}")/pruef-stderr.sh" "${ERRLOG}"
awk -F'\t' '
 BEGIN{
  # Befehl -> erlaubte Effekt-Präfixe (regulärer Ausdruck auf ein effects-Token)
  M["rm"]="^(via:[^:]+:)?(D:file|D:fs)"; M["rmdir"]="^(via:[^:]+:)?(D:fs)"; M["mkdir"]="^(via:[^:]+:)?(P:fs)"
  M["mv"]="^(via:[^:]+:)?(P:file|P:fs|D:file)"; M["cp"]="^(via:[^:]+:)?(P:file|P:fs)"; M["chmod"]="^(via:[^:]+:)?(P:file|P:fs)"
  M["chown"]="^(via:[^:]+:)?(P:file|P:fs)"; M["install"]="^(via:[^:]+:)?(P:file|P:fs|B:file)"; M["touch"]="^(via:[^:]+:)?(P:file)"; M["ln"]="^(via:[^:]+:)?(P:file|P:fs)"
  M["docker"]="^(via:[^:]+:)?(R:docker|P:docker|D:docker|P:compose)"; M["curl"]="^(via:[^:]+:)?(O:net)"; M["dig"]="^(via:[^:]+:)?(O:net)"
  M["systemctl"]="^(via:[^:]+:)?(P:unit|R:unit)"; M["rc-service"]="^(via:[^:]+:)?(P:unit|R:unit)"; M["rc-update"]="^(via:[^:]+:)?(P:unit|R:unit)"
  M["apk"]="^(via:[^:]+:)?(B:pkg|R:pkg)"; M["apt-get"]="^(via:[^:]+:)?(B:pkg)"; M["dnf"]="^(via:[^:]+:)?(B:pkg|R:pkg)"; M["yum"]="^(via:[^:]+:)?(B:pkg|R:pkg)"
  M["pacman"]="^(via:[^:]+:)?(B:pkg|R:pkg)"; M["yum-config-manager"]="^(via:[^:]+:)?(B:pkg|B:file)"; M["rpm"]="^(via:[^:]+:)?(R:pkg|B:pkg)"; M["dpkg"]="^(via:[^:]+:)?(R:pkg|B:pkg)"; M["apt-cache"]="^(via:[^:]+:)?(R:pkg|B:pkg)"
  M["git"]="^(via:[^:]+:)?(R:git|P:git)"; M["ip"]="^(via:[^:]+:)?(R:sys|P:net)"; M["ss"]="^(via:[^:]+:)?(R:sys)"
  M["mktemp"]="^(via:[^:]+:)?(T:tmp)"; M["id"]="^(via:[^:]+:)?(R:proc)"; M["ps"]="^(via:[^:]+:)?(R:sys|R:proc)"; M["lsof"]="^(via:[^:]+:)?(R:sys|R:proc)"; M["fuser"]="^(via:[^:]+:)?(R:sys|R:proc)"
  M["uname"]="^(via:[^:]+:)?(R:sys)"; M["free"]="^(via:[^:]+:)?(R:sys)"; M["uptime"]="^(via:[^:]+:)?(R:sys)"; M["df"]="^(via:[^:]+:)?(R:sys|R:fs)"; M["lsb_release"]="^(via:[^:]+:)?(R:sys|R:file)"
  M["date"]="^(via:[^:]+:)?(R:clock)"; M["gpg"]="^(via:[^:]+:)?(B:file|P:file)"; M["tar"]="^(via:[^:]+:)?(R:file|R:fs|P:file|P:fs)"; M["rsync"]="^(via:[^:]+:)?(R:fs|P:fs|P:file)"
 }
 NR>1 && $10!=""{
  ne=split($14,E,";"); n=split($10,a,";")
  for(i=1;i<=n;i++){ e=a[i]; if(e ~ /^[&?]/) continue; p=match(e,/@[0-9]+$/); nm=substr(e,1,p-1); if(!(nm in M)) continue
    ok=0; for(j=1;j<=ne;j++) if(E[j] ~ M[nm]) ok=1
    if(!ok) print $1"\t"$5"\t"e"\teffects="$14 }
 }' "${INV}" >"${OUT}" || exit 2
cat "${OUT}"
echo "== Summe (Exitcode 1, wenn die Treffer vom belegten Stand abweichen)"
# Handfaelle: 16 Treffer, einzeln eingeordnet in E-0044; jede Abweichung ist offen.
hand_soll=$(printf '%s\t%s\n' I-0027 rm@288 I-0091 apt-cache@1367 I-0102 rpm@1572 I-0182 systemctl@3320 I-0225 docker@4186 I-0225 docker@4192 I-0228 systemctl@4241 I-0229 rc-service@4266 I-0229 systemctl@4262 I-0230 rc-update@4286 I-0230 systemctl@4282 I-0273 git@4933 I-0275 docker@4959 I-0281 docker@5114 I-0281 docker@5152 I-0408 date@9072 | LC_ALL=C sort)
hand_ist=$(awk -F'\t' '{print $1"\t"$3}' "${OUT}" | LC_ALL=C sort)
n_tr=$(wc -l <"${OUT}")
echo "Treffer: ${n_tr}"
[[ "${hand_ist}" == "${hand_soll}" ]] || { echo "ABWEICHUNG Treffer, ist:"; printf '%s\n' "${hand_ist}"; exit 1; }
