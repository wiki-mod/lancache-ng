#!/usr/bin/env bash
# Formtabelle E-0049 Gate R14 (C): Zaehlung aller dokumentierten fd-0-/fd-N-Formen auf dem AST von baseline/setup.sh.
# Quellen (gnu-bash-manual-5.3.txt): 3.2.3 Pipelines, 3.2.6 Coprozesse, 3.6 Umleitungen und Sonderdateien,
# 3.7.1 Reihenfolge Expansion/Umleitung bei einfachen Befehlen, 4.1 exec, 4.2 read/mapfile -u, test -t.
# Die stdin-Praedikate kommen aus stdinquelle.sh, der Wort-Text aus codetexte.sh (je einziger Owner); hier wird nur gezaehlt.
# Aufruf: bash e0049-formen.sh <scratch-dir>   (Ausgabe: Form<TAB>Anzahl<TAB>Stellen)
set -euo pipefail
D=$1
# shellcheck source=SCRIPTDIR/stdinquelle.sh
source "$(dirname "${BASH_SOURCE[0]}")/stdinquelle.sh"
sq_jq=$(stdin_quelle_jq)
A=$(mktemp) || exit 2
shfmt -ln bash --to-json <"${D}/baseline/setup.sh" >"${A}" || { echo "FEHLER: shfmt rc $?"; exit 2; }
blob=$(git hash-object "${D}/baseline/setup.sh")
echo "# baseline blob ${blob}"
jq -r "${sq_jq}"'
 def row($f; $xs): "\($f)\t\($xs|length)" + (if ($xs|length)>0 then "\t\($xs|map(tostring)|join(" "))" else "" end);
 def nv: if .N==null then "-" elif (.N.Value|test("^\\{")) then "{VAR}" else .N.Value end;
 [.. | objects | select(.Type=="BinaryCmd")] as $bin
 | [.. | objects | select(has("Redirs")) | .Redirs[]?] as $red
 | [.. | objects | select(has("Cmd") and has("Redirs"))] as $stm
 | [stdin_nicht_abgebildet] as $na
 | row("3.2.3 Pipeline |"; [$bin[] | select(.Op=="|") | .OpPos.Line]),
   row("3.2.3 Pipeline |&"; [$bin[] | select(.Op=="|&") | .OpPos.Line]),
   row("3.2.6 coproc"; [.. | objects | select(.Type=="CoprocClause") | .Pos.Line]),
   ($red | group_by([nv, .Op])[] | row("3.6 Umleitung N=\(.[0]|nv) Op \(.[0].Op)"; [.[] | .OpPos.Line] | unique)),
   row("3.6 Umleitung auf fd 0 mit Eingabe-Op (stdin_umleitung)"; [$red[] | select(stdin_umleitung) | .OpPos.Line] | unique),
   row("3.6 davon <&0 (dup0, keine Quelle)"; [$red[] | select(stdin_umleitung and dup0) | .OpPos.Line]),
   row("3.6 Duplikat von fd 0 auf N (dup_von_stdin)"; [$red[] | select(dup_von_stdin) | .OpPos.Line]),
   row("4.1 exec ohne Befehl, Umleitung auf fd 0 (stdin dauerhaft)"; [$stm[] | select(exec_ohne_befehl) | select([.Redirs[] | select(stdin_umleitung)] | length>0) | .Pos.Line]),
   row("4.1 exec ohne Befehl, alle"; [$stm[] | select(exec_ohne_befehl) | .Pos.Line]),
   row("3.7.1 einfacher Befehl mit stdin-Umleitung und $( )/<( ) im Befehl"; [$stm[] | select(einfacher_befehl) | select([.Redirs[] | select(stdin_umleitung)] | length>0) | select([.Cmd | .. | objects | select(.Type=="CmdSubst" or .Type=="ProcSubst")] | length>0) | .Pos.Line]),
   row("3.6 $( )/<( ) in Umleitungswort oder Heredoc-Koerper"; [$stm[] | .Redirs[] | select([(.Word, .Hdoc) | select(.!=null) | .. | objects | select(.Type=="CmdSubst" or .Type=="ProcSubst")] | length>0) | "\(.OpPos.Line)\(.Op)"]),
   row("SC2261 mehrere stdin-Umleitungen an einem Befehl"; [$na[] | select(test("\tmehrere stdin-Umleitungen")) | split("\t")[0]]),
   row("stdin_nicht_abgebildet gesamt"; [$na[] | split("\t")[0]]),
   row("3.6 Sonderdatei /dev/stdin"; [.. | objects | select(ist_wort and wort_form=="/dev/stdin") | .Pos.Line]),
   row("3.6 Sonderdatei /dev/fd/N"; [.. | objects | select(ist_wort and (wort_form|startswith("/dev/fd/"))) | "\(.Pos.Line)@\(wort_form)"]),
   row("3.6 Sonderdatei /dev/stdout|/dev/stderr"; [.. | objects | select(ist_wort and (wort_form=="/dev/stdout" or wort_form=="/dev/stderr")) | .Pos.Line]),
   row("3.6 Sonderdatei /dev/tcp|/dev/udp"; [.. | objects | select(ist_wort and (wort_form|test("^/dev/(tcp|udp)/"))) | .Pos.Line]),
   row("3.6 /dev/tty"; [.. | objects | select(ist_wort and wort_form=="/dev/tty") | .Pos.Line]),
   "3.1.2 Woerter mit Quoting oder Backslash (Anzahl, ohne Stellenliste)\t\([.. | objects | select(ist_wort and any(.Parts[]?; .Type=="SglQuoted" or .Type=="DblQuoted" or (.Type=="Lit" and (.Value|test("\\\\")))))] | length)",
   row("3.1.2.4 Woerter mit $'"'"'...'"'"' (ansi_c_text)"; [.. | objects | select(ist_wort and any(.Parts[]?; .Type=="SglQuoted" and .Dollar)) | .Pos.Line]),
   row("3.1.2.4 davon nicht entschluesselbar (NUL, nicht ASCII: wort_literal null)"; [.. | objects | select(ist_wort and any(.Parts[]?; .Type=="SglQuoted" and .Dollar and (((.Value // "") | ansi_c_text) == null))) | .Pos.Line]),
   row("3.1.2.5 Woerter mit $\"...\" (Locale, wort_literal null)"; [.. | objects | select(ist_wort and any(.Parts[]?; .Type=="DblQuoted" and .Dollar)) | .Pos.Line]),
   ([feldwoerter] as $fw | ($fw | map("\(.Pos.Line):\(.Pos.Col)")) as $fk
    | "Feldwoerter (3.7.1, 3.2.5.1, 3.6 ohne <<< und Heredoc, 6.7; Anzahl)\t\($fw|length)",
      row("3.5.1 Brace-Expansion in Feldwoertern (wort_expansion brace)"; [$fw[] | select(wort_expansion|index("brace")) | "\(.Pos.Line)@\(wort_form)"]),
      row("3.5.8 Pfadnamen-Expansion in Feldwoertern (wort_expansion pfad)"; [$fw[] | select(wort_expansion|index("pfad")) | "\(.Pos.Line)@\(wort_form)"]),
      "Brace-/Glob-Zeichen ausserhalb von Feldwoertern (wort_literal null, ueber-approximiert; Anzahl, ohne Stellenliste)\t\([.. | objects | select(ist_wort) | select(wort_expansion | index("brace") or index("pfad")) | select(("\(.Pos.Line):\(.Pos.Col)") as $k | ($fk|index($k))|not)] | length)",
      row("Feldwoerter mit Expansion, deren wort_muster /dev/stdin oder /dev/fd/N ergeben kann"; [$fw[] | select((wort_expansion|length)>0) | wort_muster as $mu | select(any("/dev/stdin", ("/dev/fd/" + (range(0; 10)|tostring)); test($mu))) | .Pos.Line])),
   row("3.5.2 Tilde-Expansion in allen Woertern (wort_expansion tilde)"; [.. | objects | select(ist_wort) | select(wort_expansion|index("tilde")) | "\(.Pos.Line)@\(wort_form)"]),
   row("3.5.8 extglob-Teile (ExtGlob)"; [.. | objects | select(.Type=="ExtGlob") | .Pos.Line]),
   row("read/mapfile mit Optionsargument im selben Wort (opt_args, z. B. -u0, -ru0)"; [.. | objects | select(.Type=="CallExpr" and ((.Args[0]|wort_form)|test("^(read|mapfile|readarray)$"))) | (.Args|map(wort_form)) as $w | select(any(opt_args($w; $w[0]|lese_mit_arg); .[2])) | .Pos.Line]),
   row("3.5.6 Prozesssubstitution <( ) / >( )"; [.. | objects | select(.Type=="ProcSubst") | .Pos.Line]),
   row("3.2.4 asynchrone Befehle (&)"; [.. | objects | select(.Background==true) | .Pos.Line]),
   row("4.2 read/mapfile/readarray mit -u (opt_args)"; [.. | objects | select(.Type=="CallExpr" and ((.Args[0]|wort_form) | test("^(read|mapfile|readarray)$"))) | (.Args|map(wort_form)) as $w | select(any(opt_args($w; $w[0]|lese_mit_arg); .[0]=="u")) | .Pos.Line]),
   row("4.2 read/mapfile/readarray gesamt"; [.. | objects | select(.Type=="CallExpr" and ((.Args[0]|wort_form) | test("^(read|mapfile|readarray)$"))) | .Pos.Line]),
   row("fd0_stellen (Owner)"; [fd0_stellen | "\(.[1])@\(.[2])"]),
   row("test -t W ([[ ]], [ ], test)"; ([.. | objects | select(.Type=="UnaryTest" and .Op=="-t") | "\(.OpPos.Line)@\(.X|wort_form)"] + [.. | objects | select(.Type=="CallExpr" and ((.Args[0]|wort_form) | test("^(\\[|test)$"))) | .Args as $a | range(1; $a|length) as $i | select(($a[$i]|wort_form)=="-t") | "\($a[0].Pos.Line)@\($a[$i+1]|wort_form)"]))
' "${A}" || { echo "FEHLER: jq rc $?"; exit 2; }
rm -f "${A}"
