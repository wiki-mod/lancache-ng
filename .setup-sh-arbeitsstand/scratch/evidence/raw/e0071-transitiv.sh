#!/usr/bin/env bash
# E-0071: effect_transitive (Spalte 18) aus callers (Spalte 17) und effects_direct (Spalte 14) ableiten.
# Aufruf im Repo-Wurzelverzeichnis: bash evidence/raw/e0071-transitiv.sh inventory.tsv > evidence/raw/e0071-transitiv.tsv
# Regeln (Grammatik in 01-work-status.md, Konventionen, Spalte 18; Begründung in E-0071):
#   K1 Kanten Y->X aus Spalte 17 von X: I-Y@l und &I-Y@l.
#   K2 ?I-Y@l (Y ruft eine übergebene Funktion auf) ergibt keine Kante; die Effekte zählen über die &-Kante beim Übergeber.
#      Y erhält den Marker ?:callback.
#   K3 Kanten in den Dispatcher: proz:I-Y@l:<sub> und ?I-0372@8118/8120 gehen auf die Startelemente vor dem Dispatcher und
#      auf cmd_<sub>; ?I-0362 (exec eines anderen setup.sh mit beliebigen Argumenten) geht auf den ganzen Dispatcher.
#   K4 unit:, ext:, start, cli, - ergeben keine Kante.
#   K5 stack_compose: Klasse hängt von "$@" ab. Hat der Aufrufer via:stack_compose:-Einträge (seine Aufrufe sind dort konkret
#      erfasst), entfallen P:compose und die Kante auf cmd_compose (Weiterreichen derselben Argumente an ein anderes
#      setup.sh). Ein Aufrufer ohne via:stack_compose: behält P:compose (Pass-1-Lücke; seit E-0072 hat jeder Aufrufer via:).
#   E  Effekt eines Eintrags: via:<f>: abschneiden; ?:exec … -> ?:exec, sonst ?:… -> ?:proz; sonst <Klasse>:<Art>, Art ohne (...).
set -euo pipefail
inv="${1:?inventory.tsv fehlt}"
awk -F'\t' '
function cls_rank(c) { return index("ROTBPD?", c) }
function norm(e,   f, b) {
    f = e
    sub(/^via:[^:]*:/, "", f)
    if (f == "-" || f == "") return ""
    if (f ~ /^\?:exec /) return "?:exec"
    if (f ~ /^\?:/) return "?:proz"
    split(f, b, ":")
    sub(/\(.*/, "", b[2])
    if (b[1] !~ /^[ROTBPD]$/ || b[2] == "") { printf "FEHLER Effekt %s\n", e > "/dev/stderr"; bad = 1 }
    return b[1] ":" b[2]
}
function sub_to(y, s,   t, z) {
    t = "cmd_" s; gsub(/-/, "_", t)
    if (!(t in cmdid)) { printf "FEHLER kein %s fuer %s\n", t, y > "/dev/stderr"; bad = 1; return }
    adj[y, cmdid[t]] = 1
    for (z in pre) adj[y, z] = 1
}
NR == 1 { next }
$2 == "K" { next }
{
    id = $1; ids[++nid] = id; sym[id] = $5; from[id] = $3 + 0
    n = split($14, a, ";")
    for (i = 1; i <= n; i++) { x = norm(a[i]); if (x != "") eff[id, x] = 1 }
    if ($14 ~ /(^|;)via:stack_compose:/) viasc[id] = 1
    callers[id] = $17
    if ($5 ~ /^cmd_/) cmdid[$5] = id
    if ($5 == "(Dispatcher)") disp = id
    if ($5 == "stack_compose") sc = id
    if ($17 ~ /(^|;)start(;|$)/) startel[id] = 1
}
END {
    if (disp == "" || sc == "") { print "FEHLER Dispatcher oder stack_compose fehlt" > "/dev/stderr"; exit 1 }
    for (i = 1; i <= nid; i++) { y = ids[i]; if ((y in startel) && from[y] < from[disp]) pre[y] = 1 }
    for (i = 1; i <= nid; i++) {
        x = ids[i]; n = split(callers[x], c, ";")
        for (j = 1; j <= n; j++) {
            e = c[j]
            if (e ~ /^&?I-[0-9]+@/) {
                y = e; sub(/^&/, "", y); sub(/@.*/, "", y); adj[y, x] = 1
            } else if (e ~ /^\?I-[0-9]+@/) {
                y = e; sub(/^\?/, "", y); sub(/@.*/, "", y)
                l = e; sub(/^[^@]*@/, "", l)
                if (x != disp) { eff[y, "?:callback"] = 1; continue }
                if (y == "I-0372" && l == "8118") { sub_to(y, "converge-tick"); continue }
                if (y == "I-0372" && l == "8120") { sub_to(y, "auto-update"); continue }
                if (y == "I-0362") { adj[y, x] = 1; continue }
                printf "FEHLER unbekannte dynamische Kante %s in %s\n", e, x > "/dev/stderr"; bad = 1
            } else if (e ~ /^proz:I-[0-9]+@[0-9]+:/) {
                y = e; sub(/^proz:/, "", y); sub(/@.*/, "", y)
                s = e; sub(/^proz:I-[0-9]+@[0-9]+:/, "", s)
                sub_to(y, s)
                if (y == sc) sccmd = cmdid["cmd_" s]
            } else if (e ~ /^(unit:|ext:)/ || e == "start" || e == "cli" || e == "-") {
                continue
            } else { printf "FEHLER unbekannte Aufruferform %s in %s\n", e, x > "/dev/stderr"; bad = 1 }
        }
    }
    if (sccmd == "") { print "FEHLER proz-Kante von stack_compose fehlt" > "/dev/stderr"; exit 1 }
    for (k in adj) { split(k, p, SUBSEP); succ[p[1]] = succ[p[1]] " " p[2] }
    for (k in eff) { split(k, p, SUBSEP); effl[p[1]] = effl[p[1]] " " p[2] }
    # virtueller Knoten SC~ = stack_compose ohne P:compose und ohne Kante auf cmd_compose (K5)
    tl = sc "~"
    m = split(effl[sc], q, " "); for (j = 1; j <= m; j++) if (q[j] != "P:compose") effl[tl] = effl[tl] " " q[j]
    m = split(succ[sc], q, " "); for (j = 1; j <= m; j++) if (q[j] != sccmd) succ[tl] = succ[tl] " " q[j]
    for (i = 1; i <= nid; i++) {
        x = ids[i]
        delete seen; delete res
        stack[1] = x; sp = 1; seen[x] = 1
        while (sp > 0) {
            v = stack[sp--]
            m = split(effl[v], q, " "); for (j = 1; j <= m; j++) res[q[j]] = 1
            m = split(succ[v], sv, " ")
            for (j = 1; j <= m; j++) {
                w = sv[j]
                if (w == sc && (v in viasc)) w = tl
                if (!(w in seen)) { seen[w] = 1; stack[++sp] = w }
            }
        }
        cnt = 0
        for (r in res) list[++cnt] = r
        for (a1 = 1; a1 <= cnt; a1++) for (b1 = a1 + 1; b1 <= cnt; b1++) {
            ka = sprintf("%d%s", cls_rank(substr(list[a1], 1, 1)), list[a1])
            kb = sprintf("%d%s", cls_rank(substr(list[b1], 1, 1)), list[b1])
            if (kb < ka) { t = list[a1]; list[a1] = list[b1]; list[b1] = t }
        }
        out = ""
        for (a1 = 1; a1 <= cnt; a1++) out = out (a1 > 1 ? ";" : "") list[a1]
        delete list
        printf "%s\t%s\n", x, (out == "" ? "-" : out)
    }
    if (bad) exit 1
}
' "$inv"
