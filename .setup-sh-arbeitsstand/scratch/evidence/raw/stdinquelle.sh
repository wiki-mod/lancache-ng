# shellcheck shell=bash
# Einziger Owner der stdin-Bestimmung (fd 0) fuer cmpclosure (Z3b externe Befehle), p1check (fd-0-Lesestellen,
# nicht abgebildete Formen) und e0049-formen.sh (Zaehlung); E-0049 R13-2, Gate R14.
# Quellen (gnu-bash-manual-5.3.txt) und Messung (raw/e0049-fd-probe.out, Host und build-tools gleich):
#  3.6   Umleitung ohne fd-Nummer mit Operator < <<< << <<- <& <> oder mit Nummer 0 setzt fd 0.
#  3.6   <&0 auf fd 0 dupliziert fd 0 auf sich selbst: keine Quelle, das geerbte stdin bleibt.
#  3.2.3 Rechte Seite (Y) von | bzw. |& liest die Pipe; die Pipe wird vor den eigenen Umleitungen verbunden,
#        eine eigene stdin-Umleitung des Befehls gewinnt (SC2259-Doku: "the redirection takes precedence").
#  3.7.1 Ein einfacher Befehl (CallExpr, DeclClause, LetClause) expandiert seine Woerter vor seinen Umleitungen:
#        $( ) und <( ) darin lesen nicht die Umleitung desselben Befehls; bei zusammengesetzten Befehlen schon.
#  3.6   Eine Umleitung gilt nicht fuer Befehle in ihrem eigenen Wort (<( ) im Ziel, Wort /dev/stdin als Ziel).
#  3.2.4 Asynchroner Befehl (&) ohne Job-Control: /dev/null, wenn keine Umleitung bzw. Pipe fd 0 setzt; gemessen
#        zaehlt auch eine Pipe/Umleitung beim Aufrufer der Funktion. Ohne statische Quelle haengt es also vom
#        Aufrufer ab: Ergebnis "async", die Verbraucher melden es fail-closed.
# Es gilt die innerste wirksame Quelle (Pfad vom Knoten nach aussen).
# Definitionen (jq, alle aus stdin_quelle_jq; Wort-Text wort_form, ist_wort usw. aus worttext_jq in codetexte.sh):
#  opt_args($w; $mit_arg)  getopt wie read/mapfile (Probe: -ru0, -u3, -tu0, -rdu = Trenner u): je Option mit
#                          Argument [Buchstabe, Argument, Argument im selben Wort]; endet bei "--" oder dem
#                          ersten Wort ohne "-"
#  opt_ende($w; $mit_arg)  Index des ersten Operanden (nach den Optionen bzw. nach "--")
#  opt_dynamisch($w)       erstes Wort an Optionsposition ist dynamisch (enthaelt "?" oder "$"): fail-closed
#  stdin_umleitung         Umleitung auf fd 0 mit Eingabe-Operator (3.6), <&0 eingeschlossen
#  dup0                    Umleitung <&0
#  einfacher_befehl        Anweisung, deren Befehl CallExpr, DeclClause oder LetClause ist (3.7.1)
#  exec_ohne_befehl        Anweisung exec nur mit Umleitungen (4.1: Umleitung gilt dauerhaft fuer die Shell)
#  dup_von_stdin           Umleitung N<&0 oder N>&0 mit N ungleich 0 (3.6)
#  stdin_quelle($root; $p) "pipe" | Operatoren der Umleitung, mit Komma | "async" | "GEERBT"
#  fd_lesestellen          auf der Wurzel: {p, ln, w, f0, f} je Stelle, die fd W liest oder prueft (4.2, 3.6, test):
#                          read/mapfile/readarray (ohne -u: W=0), Wort /dev/stdin (W=0) oder /dev/fd/W,
#                          [[ -t W ]], [ -t W ], test -t W, Umleitung <&W (W ungleich -); f0 = Form fuer W=0
#                          (null bei <&, das ist dup0 oder dup_von_stdin), f = Form fuer W ungleich 0
#  fd0_stellen             auf der Wurzel: [Pfad, Zeile, Form] aus fd_lesestellen mit W=0
#  stdin_nicht_abgebildet  auf der Wurzel: "Zeile<TAB>Form" je Form, die stdin_quelle nicht abbildet:
#                          exec ohne Befehl auf fd 0 (4.1), coproc (3.2.6), N<&0/N>&0 mit N ungleich 0,
#                          mehrere stdin-Umleitungen an einem Befehl (SC2261), read/mapfile mit dynamischem
#                          Wort an Optionsposition, Feldwort mit Expansion (3.5.1, 3.5.2, 3.5.8), dessen
#                          wort_muster /dev/stdin oder /dev/fd/0..9 ergeben kann
# Aufruf: sq_jq=$(stdin_quelle_jq); jq -r "${sq_jq}"'<filter>'
# shellcheck source=SCRIPTDIR/codetexte.sh
source "$(dirname "${BASH_SOURCE[0]}")/codetexte.sh"
stdin_quelle_jq(){ worttext_jq; cat <<'JQ'

def opt_schritte($w; $mit_arg):
  def scan($i): if $i >= ($w|length) or ($w[$i]|test("^-.")|not) then {ende: $i}
    elif $w[$i]=="--" then {ende: ($i+1)}
    else ($w[$i][1:]) as $o
      | ([range(0; $o|length) as $j | select(($mit_arg|index($o[$j:$j+1])) != null) | $j] | first) as $k
      | if $k == null then scan($i+1)
        else ($o[$k+1:]) as $rest | {opt: [$o[$k:$k+1], (if $rest != "" then $rest else $w[$i+1] end), ($rest != "")]},
             scan($i + (if $rest != "" then 1 else 2 end)) end end;
  scan(1);
def opt_args($w; $mit_arg): opt_schritte($w; $mit_arg) | .opt // empty;
def opt_ende($w; $mit_arg): opt_schritte($w; $mit_arg) | .ende // empty;
def lese_mit_arg: if .=="read" then "adinNptu" else "dnOsuCc" end;
def opt_dynamisch($w):
  def scan($i): if $i >= ($w|length) or $w[$i]=="--" then false
    elif ($w[$i]|test("[?$]")) then true
    elif ($w[$i]|test("^-.")|not) then false
    else ($w[$i][1:]) as $o
      | ([range(0; $o|length) as $j | select((($w[0]|lese_mit_arg)|index($o[$j:$j+1])) != null) | $j] | first) as $k
      | if $k == null then scan($i+1) elif $o[$k+1:] != "" then scan($i+1) else scan($i+2) end end;
  scan(1);
def stdin_umleitung: ((.N==null or .N.Value=="0") and (.Op=="<" or .Op=="<<<" or .Op=="<<" or .Op=="<<-" or .Op=="<&" or .Op=="<>"));
def dup0: (.Op=="<&" and (.Word|wort_form)=="0");
def einfacher_befehl: (.Cmd != null and (.Cmd.Type=="CallExpr" or .Cmd.Type=="DeclClause" or .Cmd.Type=="LetClause"));
def exec_ohne_befehl: (has("Redirs") and .Cmd.Type?=="CallExpr" and ((.Cmd.Args // [])|length)==1 and (.Cmd.Args[0]|wort_form)=="exec");
def dup_von_stdin: (.N!=null and .N.Value!="0" and (.Op=="<&" or .Op==">&") and ((.Word|wort_form)=="0"));
def stdin_quelle($root; $p):
  [ range($p|length - 1; -1; -1) as $i | ($root|getpath($p[0:$i])) as $n | select($n|type=="object")
    | ($p[$i:]) as $rest
    | if ($n.Type?=="BinaryCmd" and ($n.Op=="|" or $n.Op=="|&") and $rest[0]=="Y") then "pipe"
      elif ($n|has("Cmd")) then
        ( [ range(1; $rest|length) as $j | ($root|getpath($p[0:$i] + $rest[0:$j])) | objects
            | select(.Type=="CmdSubst" or .Type=="ProcSubst") ] | length > 0 ) as $subst
        | (if ($n|einfacher_befehl) and $subst then [] else
            [ $n.Redirs // [] | to_entries[] | select(($rest[0]=="Redirs" and $rest[1]==.key) | not) | .value
              | select(stdin_umleitung and (dup0|not)) | .Op ] end) as $r
        | if ($r|length)>0 then ($r|unique|join(",")) elif $n.Background==true then "BG" else empty end
      else empty end ] as $q
  | ([ $q[] | select(.!="BG") ] | first) as $hit
  | if $hit!=null then $hit elif any($q[]; .=="BG") then "async" else "GEERBT" end;
def fd_lesestellen:
  . as $root
  | (paths(objects | select(.Type=="CallExpr" and ((.Args[0]|wort_form)|test("^(read|mapfile|readarray)$")))) as $p
       | ($root|getpath($p)) as $c | ($c.Args|map(wort_form)) as $w
       | ([opt_args($w; $w[0]|lese_mit_arg) | select(.[0]=="u") | .[1]] | last) as $u
       | {p: $p, ln: $c.Args[0].Pos.Line, w: ($u // "0"), f0: ($w[0] + (if $u=="0" then " -u 0" else "" end)), f: "-u"}),
    (paths(objects | select(ist_wort and (wort_form | .=="/dev/stdin" or startswith("/dev/fd/")))) as $p
       | ($root|getpath($p)) as $x | ($x|wort_form) as $s
       | {p: $p, ln: $x.Pos.Line, w: (if $s=="/dev/stdin" then "0" else ($s|ltrimstr("/dev/fd/")) end), f0: $s, f: "/dev/fd"}),
    (paths(objects | select(.Type=="UnaryTest" and .Op=="-t")) as $p | ($root|getpath($p)) as $t
       | {p: $p, ln: $t.OpPos.Line, w: ($t.X|wort_form), f0: "[[ -t 0 ]]", f: "-t"}),
    (paths(objects | select(.Type=="CallExpr" and ((.Args[0]|wort_form)|test("^(\\[|test)$")))) as $p | ($root|getpath($p)) as $c
       | ($c.Args|map(wort_form)) as $a | range(1; ($a|length)-1) as $i | select($a[$i]=="-t")
       | {p: $p, ln: $c.Args[0].Pos.Line, w: $a[$i+1], f0: ($a[0] + " -t 0"), f: ($a[0] + " -t")}),
    (paths(objects | select(has("Redirs"))) as $sp | ($root|getpath($sp)).Redirs | to_entries[] | select(.value.Op=="<&")
       | (.value.Word|wort_form) as $s | select($s!="-")
       | {p: ($sp + ["Redirs", .key]), ln: .value.OpPos.Line, w: $s, f0: null, f: "<&"});
def fd0_stellen: fd_lesestellen | select(.w=="0" and .f0!=null) | [.p, .ln, .f0];
def stdin_nicht_abgebildet:
  (.. | objects | select(has("Cmd") and exec_ohne_befehl)
     | select([.Redirs[] | select(stdin_umleitung)] | length>0) | "\(.Pos.Line)\texec ohne Befehl auf fd 0 (stdin dauerhaft, Handbuch 4.1)"),
  (.. | objects | select(.Type=="CoprocClause") | "\(.Pos.Line)\tcoproc (Handbuch 3.2.6)"),
  (.. | objects | select(.Type=="CallExpr" and ((.Args[0]|wort_form)|test("^(read|mapfile|readarray)$")))
     | select(opt_dynamisch(.Args|map(wort_form))) | "\(.Args[0].Pos.Line)\t\(.Args[0]|wort_form) mit dynamischem Wort an Optionsposition"),
  (.. | objects | select(has("Redirs")) | .Redirs[]? | select(dup_von_stdin)
     | "\(.OpPos.Line)\t\(.N.Value)\(.Op)0 (Duplikat von stdin)"),
  (.. | objects | select(has("Cmd") and has("Redirs")) | select([.Redirs[] | select(stdin_umleitung)] | length>1)
     | "\(.Pos.Line)\tmehrere stdin-Umleitungen an einem Befehl (SC2261)"),
  (feldwoerter | select((wort_expansion|length)>0) | wort_muster as $mu
     | select(any("/dev/stdin", ("/dev/fd/" + (range(0; 10)|tostring)); test($mu)))
     | "\(.Pos.Line)\tWort mit Expansion (\(wort_expansion|join(","))) kann /dev/stdin bzw. /dev/fd/N ergeben: \(wort_form)");
JQ
}
