# shellcheck shell=bash
# Gemeinsam fuer alle Pruefskripte: Wort-Text (worttext_jq, unten) und Code-Texte, die zur Laufzeit von einer Shell
# eingelesen werden (codetexte: cmpstate Aufrufe, cmpclosure Lesungen).
# Quellen (gnu-bash-manual-5.3.txt bzw. flock --help, util-linux 2.42.4):
#  4.1 trap [-lpP] [ACTION] [SIGSPEC ...]: ACTION fehlt bei -l/-p/-P; ein einzelnes Argument ist SIGSPEC (Zuruecksetzen);
#      ACTION '-' setzt zurueck, '' ignoriert; '--' beendet die Optionen. Auch nach builtin/command.
#  6.1 bash [long-opt] [-abefhkmnptuvxdBCDHP] [-o OPTION] [-O SHOPT_OPTION] -c STRING: -c liest das erste Nicht-Options-
#      Argument; Optionen duerfen vor und nach -c stehen und gebuendelt sein (-ec); -o/-O/+o/+O und --rcfile/--init-file
#      nehmen ein Argument; '--' bzw. '-' beendet die Optionen. Shell-Name bash oder sh, auch als Pfad (/bin/sh).
#  flock [options] <file>|<directory> -c <command>: Optionen mit Argument -w -E --timeout --wait --conflict-exit-code
#      --start --length (auch --opt=wert); danach der Datei-Operand, dann -c/--command und der Befehlstext.
# Ausgabe je Fundstelle: Zeile des Befehls, Art (trap|-c|flock-c), Text (wort_literal; dynamisch, Tab oder
# Zeilenumbruch -> <dyn>).
# Nutzung: source "$(dirname "${BASH_SOURCE[0]}")/codetexte.sh"; codetexte <ast.json> >datei
#
# Einziger Owner des Wort-Texts fuer alle Pruefskripte (E-0049 Gate R14, R15): worttext_jq.
# Quellen: Handbuch 3.1.2.1-3.1.2.5 Quoting; 3.5 Expansionen: 3.5.1 Brace, 3.5.2 Tilde, 3.5.8 Pfadnamen, 3.5.9 Quote
# Removal; wo Brace/Pfad gelten: 3.7.1 Befehlswoerter, 3.2.5.1 for/select, 3.6 Umleitungswort (nicht <<< 3.6.7, nicht
# Heredoc), 6.7 Array-Elemente; 6.5 Arithmetik. Messung (shfmt-AST, bash 5.3.9, raw/e0049-r15-vorsuche.out):
# shfmt entfernt \<Zeilenende> schon im AST; Brace-, Tilde- und Glob-Zeichen bleiben Zeichen im Lit-Teil, extglob ist
# ein eigener Teil (ExtGlob); im Arithmetik-Kontext ist "x" der Name x, 'x' ein Syntaxfehler.
#  einfach_param      $name bzw. ${name} ohne Operator, Index oder Laenge
#  ansi_c_text        $'...' nach 3.1.2.4; null bei Escapes mit Ergebnis NUL oder ausserhalb ASCII (Byte bzw. Locale)
#  wort_zeichen       das Wort nach Quote Removal als Folge: {z, frei} je Textstueck (frei = ungequotet, nur dort
#                     wirken Brace, Tilde und Glob): Lit ohne Escape-Backslash (3.1.2.1, das Escape-Zeichen gequotet),
#                     '...' woertlich (3.1.2.2), $'...' ueber ansi_c_text, "..." aus Lit mit Backslash nur vor
#                     $ ` " \ Zeilenende entfernt (3.1.2.3); {teil} fuer jeden anderen Teil ($name, ${..}, $( ),
#                     $"..." mit Locale-Uebersetzung (3.1.2.5), Arithmetik, Prozesssubstitution, extglob, nicht
#                     entschluesselbares $'...')
#  wort_expansion     Expansionen auf ungequoteten Zeichen: "tilde" (~ am Wortanfang oder nach = bzw. :), "brace"
#                     ({ } mit , oder ..), "pfad" (* ? [..] oder extglob); kontextfrei, also auch dort, wo die
#                     Expansion nicht gilt (case, [[ ]], Zuweisung, ~ ohne Zuweisungsform): ueber-approximiert
#  wort_teile(sonst)  Texte aus wort_zeichen, jeder {teil} -> sonst, ausgewertet auf dem Teil
#  wort_literal       Text des Worts, wenn alle Teile literal sind und wort_expansion leer ist, sonst null
#  wort_lit           wort_literal, sonst "<dyn>" (Marker der awk-Verbraucher fuer nicht literal)
#  wort_form          Text des Worts als Form: einfaches $name als "$name", jeder andere nicht literale Teil als "?";
#                     Brace-, Tilde- und Glob-Zeichen bleiben stehen (Anzeige; Gleichheit nur ohne wort_expansion)
#  wort_muster        Regex fuer jedes Feld, das das Wort ergeben kann (ueber-approximiert): {teil}, ~-Praefix und der
#                     Bereich vom ersten bis zum letzten ungequoteten { } bei Brace -> .*, * -> .*, ? und [..] -> .
#  arith_wort         wort_literal fuer einen Namen im Arithmetik-Kontext; null, wenn ein Teil '...' ist
#  ist_wort           Knoten ist ein Wort (Type Word oder ohne Type, mit Parts), nicht ein Teil davon
#  feldwoerter        auf der Wurzel: die Woerter, auf die Brace- und Pfadexpansion wirken (Quellen oben)
# Aufruf: wt_jq=$(worttext_jq); jq -r "${wt_jq}"'<filter>'
worttext_jq(){ cat <<'JQ'

def einfach_param: (.Type=="ParamExp" and ([keys[] | select(IN("Dollar","End","Param","Pos","Short","Type","Rbrace")|not)] | length)==0);
def ansi_c_text: [scan("\\\\(?:[0-7]{1,3}|x[0-9A-Fa-f]{1,2}|u[0-9A-Fa-f]{1,4}|U[0-9A-Fa-f]{1,8}|c.|.)|[^\\\\]+"; "s")
    | if (startswith("\\")|not) then .
      else .[1:] as $e | ({"a":7,"b":8,"e":27,"E":27,"f":12,"n":10,"r":13,"t":9,"v":11}[$e]) as $k
      | if $k != null then ([$k]|implode)
        elif $e=="\\" or $e==([39]|implode) or $e=="\"" or $e=="?" then $e
        elif ($e|test("^[0-7]")) then ($e|explode|reduce .[] as $c (0; .*8 + $c - 48)) | (if . >= 1 and . <= 127 then ([.]|implode) else null end)
        elif ($e|test("^[xuU][0-9A-Fa-f]")) then ($e[1:]|ascii_downcase|explode|reduce .[] as $c (0; .*16 + (if $c >= 97 then $c - 87 else $c - 48 end))) | (if . >= 1 and . <= 127 then ([.]|implode) else null end)
        elif ($e|startswith("c")) then ($e[1:]|ascii_upcase|explode[0]) as $c | (if $c==63 then ([127]|implode) elif $c >= 65 and $c <= 95 then ([$c-64]|implode) else null end)
        else "\\" + $e end end]
  | if all(.!=null) then join("") else null end;
def wort_zeichen: [.Parts[]? | . as $teil
    | if .Type=="Lit" then ((.Value // "") | scan("\\\\.|[^\\\\]+|\\\\"; "s") | if startswith("\\") and length > 1 then {z: .[1:], frei: false} else {z: ., frei: true} end)
      elif .Type=="SglQuoted" then (if .Dollar then (((.Value // "") | ansi_c_text) as $t | if $t==null then {teil: $teil} else {z: $t, frei: false} end) else {z: (.Value // ""), frei: false} end)
      elif .Type=="DblQuoted" and (.Dollar|not) then (.Parts[]? | if .Type=="Lit" then {z: ((.Value // "") | gsub("\\\\(?<c>[$`\"\\\\\n])"; if .c=="\n" then "" else .c end)), frei: false} else {teil: .} end)
      else {teil: $teil} end];
def wort_einzeln: [wort_zeichen[] | if has("teil") then {teil: .teil.Type} elif .frei then (.z | split("")[] | {z: ., frei: true}) else . end];
def maske_von: map(if has("teil") then (if .teil=="ExtGlob" then "*" else "Q" end) elif .frei then .z else "_" end);
def wort_expansion: (wort_einzeln | maske_von | join("")) as $m
  | [ (if ($m|test("^~|[=:]~")) then "tilde" else empty end),
      (if ($m|test("\\{.*(,|\\.\\.).*\\}"; "s")) then "brace" else empty end),
      (if ($m|test("[*?]|\\[.*\\]"; "s")) then "pfad" else empty end) ];
def wort_teile(sonst): [wort_zeichen[] | if has("teil") then (.teil | sonst) else .z end];
def wort_literal: if (.Parts|length)>0 and (wort_expansion|length)==0 then (wort_teile(null) | if all(.!=null) then join("") else null end) else null end;
def wort_lit: wort_literal // "<dyn>";
def wort_form: wort_teile(if einfach_param then "$" + .Param.Value else "?" end) | join("");
def wort_muster:
  def esc: gsub("(?<c>[\\\\.^$|?*+()\\[\\]{}])"; "\\\(.c)");
  wort_einzeln as $t | ($t|length) as $n | ($t | maske_von) as $m
  | ($m | join("") | test("\\{.*(,|\\.\\.).*\\}"; "s")) as $br
  | (if $br then ($m | indices("{") | first) else -1 end) as $b0
  | (if $br then ($m | indices("}") | last) else -1 end) as $b1
  | reduce range(0; $n) as $i ({s: "", bis: -1};
      if $i <= .bis then .
      elif $i == $b0 then .s += ".*" | .bis = $b1
      elif ($t[$i]|has("teil")) then .s += ".*"
      elif ($t[$i].frei|not) then .s += ($t[$i].z|esc)
      else $t[$i].z as $c
        | if $c=="*" then .s += ".*"
          elif $c=="?" then .s += "."
          elif $c=="[" then ([range($i+1; $n) as $j | select($m[$j]=="]") | $j] | first) as $j | (if $j != null then (.s += "." | .bis = $j) else .s += "\\[" end)
          elif $c=="~" and ($i==0 or $m[$i-1]=="=" or $m[$i-1]==":") then .s += ".*"
          else .s += ($c|esc) end end)
  | "^" + .s + "$";
def arith_wort: if any(.Parts[]?; .Type=="SglQuoted") then null else wort_literal end;
def ist_wort: (has("Parts") and (.Type==null or .Type=="Word"));
def feldwoerter: (.. | objects | select(.Type=="CallExpr") | .Args[]?),
  (.. | objects | select(.Type=="WordIter") | .Items[]?),
  (.. | objects | select(has("Redirs")) | .Redirs[]? | select(.Op != "<<" and .Op != "<<-" and .Op != "<<<") | .Word | select(. != null)),
  (.. | objects | select(has("Array") and .Array != null) | .Array.Elems[]? | .Value | select(. != null));
JQ
}
codetexte(){
  local wt_jq; wt_jq=$(worttext_jq)
  jq -r "${wt_jq}"'
   def txt: wort_lit | if test("[\t\n]") then "<dyn>" else . end;
   def w($i): (.[$i] | wort_literal // "");
   def t($a; $j): if $j < ($a|length) then ($a[$j] | txt) else "" end;
   # 6.1: Index des Befehlstexts ab Position $j, $c = -c schon gesehen
   def shc($a; $j; $c):
     if $j >= ($a|length) then empty
     else t($a; $j) as $x
       | if $x == "--" or $x == "-" then (if $c and $j+1 < ($a|length) then $j+1 else empty end)
         elif ($x|test("^--[A-Za-z]")) then shc($a; (if $x=="--rcfile" or $x=="--init-file" then $j+2 else $j+1 end); $c)
         elif ($x|test("^[-+][A-Za-z]+$")) then shc($a; $j + 1 + ($x|[scan("[oO]")]|length); ($c or ($x|test("^-[A-Za-z]*c"))))
         elif $c then $j else empty end
     end;
   # flock: Index des Befehlstexts nach <file> -c
   def flc($a; $j):
     if $j >= ($a|length) then empty
     else t($a; $j) as $x
       | if ($x|test("^-(w|E)$|^--(timeout|wait|conflict-exit-code|start|length)$")) then flc($a; $j+2)
         elif ($x|test("^-")) then flc($a; $j+1)
         elif (t($a; $j+1) == "-c" or t($a; $j+1) == "--command") and $j+2 < ($a|length) then $j+2
         else empty end
     end;
   # trap: Index der ACTION ab Position $j
   def trp($a; $j):
     if $j >= ($a|length) then empty
     else t($a; $j) as $x
       | if $x == "--" then trp($a; $j+1)
         elif ($x|test("^-[lpP]+$")) then empty
         elif ($a|length) - $j < 2 then empty
         else $j end
     end;
   .. | objects | select(.Type=="CallExpr" and (.Args|length)>1) | .Args as $a | ($a[0].Pos.Line|tostring) as $ln
   | ( (range(0; $a|length) as $i | select(($a | w($i))=="trap" and all(range(0; $i) as $m | ($a | w($m)); .=="builtin" or .=="command"))
        | trp($a; $i+1) as $k | [$ln, "trap", t($a; $k)]),
       (range(0; $a|length) as $i | select(($a | w($i))|test("(^|/)(bash|sh)$")) | shc($a; $i+1; false) as $k | [$ln, "-c", t($a; $k)]),
       (range(0; $a|length) as $i | select(($a | w($i))|test("(^|/)flock$")) | flc($a; $i+1) as $k | [$ln, "flock-c", t($a; $k)]) )
   | select(.[2] != "-" and .[2] != "") | join("\t")' "$1"
}
