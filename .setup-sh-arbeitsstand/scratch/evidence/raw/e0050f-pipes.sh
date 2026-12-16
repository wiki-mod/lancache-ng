#!/usr/bin/env bash
# Listet per shfmt-AST jede Pipe (| und |&) in den genannten Skripten, Glied fuer Glied, und ob das Skript pipefail setzt
# (set ... pipefail oder source .../pruef-stderr.sh). Glied 2 bis n ist Verbraucher, Glied 1 bis n-1 Erzeuger.
# Kopf: erstes Wort eines einfachen Befehls (Wort-Text ueber worttext_jq, sonst <dyn>), sonst der Knotentyp.
# stdin: Quelle von fd 0 des Glieds nach stdin_quelle (stdinquelle.sh); "pipe" = das Glied liest die Pipe, sonst die
# Umleitung, die gewinnt; bei Glied 1 "-". Rest: Woerter nach dem Kopf, die ein Datei-Operand sein koennen
# (ueber-approximiert): jedes Wort ohne fuehrendes "-" (ausser "-" selbst und "--"), bei grep/egrep/fgrep/sed/awk/gawk/jq
# ohne das erste (Muster bzw. Programm), sofern keine Option -e/-f bzw. --regexp/--file/--expression/--from-file steht;
# "-", /dev/stdin und /dev/fd/0 zaehlen nicht (stdin); tee (Operanden sind Ziele) und tr (keine Datei-Operanden) haben
# keinen Rest; kein einfacher Befehl: "?".
# Aufruf: bash evidence/raw/e0050f-pipes.sh <skript>...   (Ausgabe nach stdout: Datei, pipefail, je Glied eine Zeile:
#         Datei, PIPE n, Glied i/n, Zeile z, Kopf, stdin, Rest-Anzahl, Rest-Woerter, Text des Glieds ungekuerzt)
# rc 2: shfmt oder jq scheitert; rc >= 1: unausgewerteter rc != 0 eines Befehls oder stderr-Zeile (pruef-stderr.sh).
set -u -o pipefail
PRUEF_AUFRAEUMEN="${TMPDIR:?}/e0050f-pipes-stderr.log"
# shellcheck source=SCRIPTDIR/pruef-stderr.sh
source "$(dirname "${BASH_SOURCE[0]}")/pruef-stderr.sh" "${TMPDIR}/e0050f-pipes-stderr.log" || exit 2
# shellcheck source=SCRIPTDIR/stdinquelle.sh
source "$(dirname "${BASH_SOURCE[0]}")/stdinquelle.sh"
sq_jq=$(stdin_quelle_jq) || exit 2
prog=$(cat <<'JQ'
def pipe: type == "object" and .Type == "BinaryCmd" and (.Op == "|" or .Op == "|&");
def gliedpfade($root; $p): if ($root | getpath($p + ["Cmd"]) | pipe) then gliedpfade($root; $p + ["Cmd", "X"]), gliedpfade($root; $p + ["Cmd", "Y"]) else $p end;
def kopf: if .Cmd == null then "LEER"
  elif .Cmd.Type == "CallExpr" then (if (.Cmd.Args | length) > 0 then (.Cmd.Args[0] | wort_lit) else "ZUWEISUNG" end)
  elif .Cmd.Type == "DeclClause" then .Cmd.Variant.Value
  else .Cmd.Type end;
def rest: if .Cmd.Type? != "CallExpr" or (.Cmd.Args | length) == 0 then null
  else (.Cmd.Args | map(wort_lit | gsub("[\t\n]"; " "))) as $w | $w[0] as $h
    | if $h == "tee" or $h == "tr" then []
      else [$w[1:][] | select(. != "--" and (test("^-.") | not))] as $ops
        | (if ($h | test("^(grep|egrep|fgrep|sed|awk|gawk|jq)$"))
              and ([$w[1:][] | select(test("^-[^-]*[ef]") or test("^--(regexp|file|expression|from-file)"))] | length) == 0
           then $ops[1:] else $ops end)
        | map(select(. != "-" and . != "/dev/stdin" and . != "/dev/fd/0"))
      end end;
. as $root
| ([paths(objects and .Type == "CallExpr") as $p | $root | getpath($p)
    | select((.Args | length) > 0)
    | ((.Args[0] | wort_literal) // "") as $n
    | select(($n == "set" and any(.Args[1:][]; (wort_literal // "") == "pipefail"))
        or (($n == "source" or $n == ".") and (.Args | length) > 1
            and ([.Args[1] | .. | objects | select(.Type == "Lit") | .Value] | last // "" | endswith("pruef-stderr.sh"))))]
   | length) as $pf
| "PIPEFAIL\t" + (if $pf > 0 then "ja" else "nein" end),
  ([paths(pipe)] | map(select(. as $p | ($root | getpath($p[0:-2]) | pipe) | not))
   | to_entries[] | .key as $i | .value as $p
   | [gliedpfade($root; $p[0:-1])] as $g
   | $g | to_entries[] | .key as $k | .value as $gp | ($root | getpath($gp)) as $n
   | (if $k == 0 then "-" else stdin_quelle($root; $gp + ["Cmd"]) end) as $q
   | ($n | rest) as $r
   | ["PIPE", ($i + 1 | tostring), ($k + 1 | tostring), ($g | length | tostring), ($n.Position.Line | tostring),
      ($n.Position.Offset | tostring), ($n.End.Offset | tostring), ($n | kopf), $q,
      (if $r == null then "?" else ($r | length | tostring) end), (if $r == null then "" else ($r | join(" ")) end)] | join("\t"))
JQ
) || exit 2
# shfmt-Offsets sind Byte-Offsets; Teilstrings deshalb byteweise.
export LC_ALL=C
for f in "$@"; do
  shfmt -ln bash --to-json <"${f}" >"${TMPDIR:?}/e0050f-pipes.json" || { echo "FEHLER: shfmt ${f}"; exit 2; }
  jq -r "${sq_jq}${prog}" "${TMPDIR}/e0050f-pipes.json" >"${TMPDIR}/e0050f-pipes.tsv" || { echo "FEHLER: jq ${f}"; exit 2; }
  src=$(<"${f}") || exit 2
  while IFS=$'\t' read -r art a b c z o e k q rn rw; do
    if [[ "${art}" == PIPEFAIL ]]; then printf '%s\tPIPEFAIL\t%s\n' "${f}" "${a}"; continue; fi
    t=${src:o:e-o}; t=${t//$'\n'/ }
    printf '%s\tPIPE %s\tGlied %s/%s\tZeile %s\t%s\tstdin %s\tRest %s\t%s\t%s\n' "${f}" "${a}" "${b}" "${c}" "${z}" "${k}" "${q}" "${rn}" "${rw}" "${t}"
  done <"${TMPDIR}/e0050f-pipes.tsv"
done
rm -- "${TMPDIR}/e0050f-pipes.json" "${TMPDIR}/e0050f-pipes.tsv"
