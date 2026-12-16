#!/usr/bin/env bash
# E-0073: Kopplungskandidaten für P04-offene Elemente (Spalte 20 leer), Kriterien a–e aus E-0072.
# Aufruf im Scratch-Wurzelverzeichnis: bash evidence/raw/e0073-kandidaten.sh inventory.tsv baseline/setup.sh > evidence/raw/e0073-kandidaten.tsv
# Ausgabe je Zeile: X <TAB> Y <TAB> Gründe (a:… b:… c:… d:… e:…), nur Paare mit mindestens einem Grund; X offen, Y beliebig, X != Y.
set -euo pipefail
inv="${1:?inventory.tsv fehlt}"; src="${2:?baseline fehlt}"
export TMPDIR="${TMPDIR:?}"
keys=$(mktemp "${TMPDIR:?}/e0073k.XXXXXX"); trap 'rm -f -- "${keys:?}"' EXIT
# (b) Schlüssel je Element aus dem Quelltext seiner Zeilen (nur Literale)
awk -F'\t' 'NR>1 && ($2=="FUNC"||$2=="TOP") {print $1, $3, $4}' "$inv" | while read -r id from to; do
    sed -n "${from},${to}p" "$src" \
        | grep -oE '(prod_env_default|lancache_sot_value|env_or_sot_default|get_env_var|set_env_key|env_key_fill|prod_state_dir_for_key|remove_env_key|shell_or_env_value) +"?[A-Za-z_][A-Za-z0-9_]*' \
        | awk -v id="$id" '{k=$2; gsub(/"/,"",k); print id "\t" k}' || true
done | sort -u > "${keys:?}"
awk -F'\t' -v keysf="${keys:?}" '
BEGIN { while ((getline l < keysf) > 0) { split(l, p, "\t"); key[p[1]] = key[p[1]] " " p[2]; kc[p[2]]++ } }
NR == 1 || $2 == "K" { next }
($2 == "FUNC" || $2 == "NFUNC") { proj[$5] = 1 }
{
    id = $1; ids[++n] = id; open[id] = ($20 == "")
    m = split($14, a, ";")
    for (i = 1; i <= m; i++) {
        e = a[i]; sub(/^via:[^:]*:/, "", e); if (e == "-" || e ~ /^\?:/) continue
        r = e; sub(/^[ROTBPD]:/, "", r); sub(/\(.*/, "", r)
        if (r ~ /\$[0-9@*]/ || r ~ /:$/) continue
        res[id] = res[id] " " r; rc_[id, r] = 1
    }
    m = split($11 ";" $12, a, ";"); for (i = 1; i <= m; i++) if (a[i] != "") { glob[id] = glob[id] " " a[i]; gseen[id, a[i]] = 1 }
    calls[id] = $10
    m = split($19, a, ";"); for (i = 1; i <= m; i++) if (a[i] != "") { cap[id] = cap[id] " " a[i] }
}
END {
    for (i = 1; i <= n; i++) { id = ids[i]
        m = split(res[id], a, " "); for (j = 1; j <= m; j++) if (!((id, a[j]) in rcnt)) { rcnt[id, a[j]] = 1; rmem[a[j]] = rmem[a[j]] " " id }
        m = split(glob[id], a, " "); for (j = 1; j <= m; j++) if (!((id, a[j]) in gcnt)) { gcnt[id, a[j]] = 1; gmem[a[j]] = gmem[a[j]] " " id; gc[a[j]]++ }
        m = split(calls[id], a, ";"); for (j = 1; j <= m; j++) { c = a[j]; sub(/^[&?]/, "", c); sub(/@.*/, "", c)
            if (c == "" || (c in proj)) continue
            if (!((id, c) in xcnt)) { xcnt[id, c] = 1; xmem[c] = xmem[c] " " id; xc[c]++ } }
        m = split(key[id], a, " "); for (j = 1; j <= m; j++) if (!((id, a[j]) in kcnt)) { kcnt[id, a[j]] = 1; kmem[a[j]] = kmem[a[j]] " " id }
        m = split(cap[id], a, " "); for (j = 1; j <= m; j++) if (!((id, a[j]) in ccnt)) { ccnt[id, a[j]] = 1; cmem[a[j]] = cmem[a[j]] " " id }
    }
    for (r in rmem) { m = split(rmem[r], a, " "); for (j = 1; j <= m; j++) if (open[a[j]]) for (k = 1; k <= m; k++) if (k != j) why[a[j], a[k]] = why[a[j], a[k]] " a:" r }
    for (r in kmem) { m = split(kmem[r], a, " "); for (j = 1; j <= m; j++) if (open[a[j]]) for (k = 1; k <= m; k++) if (k != j) why[a[j], a[k]] = why[a[j], a[k]] " b:" r }
    for (r in gmem) { if (gc[r] > 6) continue; m = split(gmem[r], a, " "); for (j = 1; j <= m; j++) if (open[a[j]]) for (k = 1; k <= m; k++) if (k != j) why[a[j], a[k]] = why[a[j], a[k]] " c:" r }
    for (r in xmem) { if (xc[r] > 6) continue; m = split(xmem[r], a, " "); for (j = 1; j <= m; j++) if (open[a[j]]) for (k = 1; k <= m; k++) if (k != j) why[a[j], a[k]] = why[a[j], a[k]] " d:" r }
    for (r in cmem) { m = split(cmem[r], a, " "); for (j = 1; j <= m; j++) if (open[a[j]]) for (k = 1; k <= m; k++) if (k != j) why[a[j], a[k]] = why[a[j], a[k]] " e:" r }
    for (k in why) { split(k, p, SUBSEP); printf "%s\t%s\t%s\n", p[1], p[2], substr(why[k], 2) }
}' "$inv" | sort -k1,1 -k2,2
