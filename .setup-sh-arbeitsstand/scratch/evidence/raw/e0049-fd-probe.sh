#!/usr/bin/env bash
# Probe zu E-0049 Gate R14 (A): Quelle von fd 0 und Lebensdauer von fd-Umleitungen, Optionen wie setup.sh Zeile 18.
# setup.sh setzt sonst nur lokal `shopt -s execfail` mit `set +e` (7737-7741); varredir_close setzt es nicht.
# Jeder Fall gibt aus, was er liest. Erwartung laut Handbuch steht in E-0049 neben dem Fall.
# Aufruf: printf 'S\n' | bash e0049-fd-probe.sh
set -euo pipefail
bash --version | head -1
echo "Optionen: $- $(set -o | grep -E '^pipefail') $(shopt varredir_close)"
p(){ printf '%-44s -> %s\n' "$1" "$2"; }

# 3.2.3: linke Seite liest das stdin des Aufrufers, rechte Seite die Pipe
p 'L: printf abc | { cat | wc -c; }' "$(printf abc | { cat | wc -c; })"
p 'L: printf L | { cat /dev/stdin | cat; }' "$(printf L | { cat /dev/stdin | cat; })"
p 'R: printf x | { read -r v; echo $v; }' "$(printf 'x\n' | { read -r v; echo "${v}"; })"
p 'R: printf w | cat /dev/fd/0' "$(printf 'w\n' | cat /dev/fd/0)"
p 'R: printf y | { read -r -u 0 v; }' "$(printf 'y\n' | { read -r -u 0 v; echo "${v}"; })"
p 'R: printf z | { read -r -u 3 v 3<&0; }' "$(printf 'z\n' | { read -r -u 3 v 3<&0; echo "${v}"; })"
p 'R: printf q | cat <&0' "$(printf 'q\n' | cat <&0)"
# Optionsargument im selben Wort (read/mapfile parsen wie getopt); -d nimmt den Rest des Worts als Trenner
p 'R: printf a | { read -ru0 v; }' "$(printf 'a\n' | { read -ru0 v; echo "${v}"; })"
p 'R: printf b | { read -r -u3 v 3<&0; }' "$(printf 'b\n' | { read -r -u3 v 3<&0; echo "${v}"; })"
p 'R: printf xuy | { read -rdu v; } (Trenner u)' "$(printf 'xuy\n' | { read -rdu v; echo "${v}"; })"
p 'R: printf c | { mapfile -tu0 a; }' "$(printf 'c\n' | { mapfile -tu0 a; echo "${a[0]}"; })"
# 3.1.2: Quoting aendert den Wortinhalt nicht
p "R: printf d | cat '/dev/stdin'" "$(printf 'd\n' | cat '/dev/stdin')"
p 'R: printf e | cat /dev/"fd"/0' "$(printf 'e\n' | cat /dev/"fd"/0)"
p "echo | [[ -t '0' ]]" "$(echo | { if [[ -t '0' ]]; then echo tty; else echo kein-tty; fi; })"
p '|&: { echo err >&2; } |& cat' "$({ echo err >&2; } |& cat)"
p 'echo | [[ -t 0 ]]' "$(echo | { if [[ -t 0 ]]; then echo tty; else echo kein-tty; fi; })"

# 3.6: {VAR}-Umleitung an einem Befehl ausser exec bleibt offen (ohne varredir_close)
f_var(){ local fd s; : {fd}</dev/null; if [[ -e /dev/fd/${fd} ]]; then s=offen; else s=zu; fi; exec {fd}<&-; echo "${s}"; }
p ': {fd}</dev/null; danach /dev/fd/$fd' "$(f_var)"
# Vergleich: N</datei an einem Befehl gilt nur fuer diesen Befehl
f_num(){ local s; : 7</dev/null; if [[ -e /dev/fd/7 ]]; then s=offen; else s=zu; fi; echo "${s}"; }
p ': 7</dev/null; danach /dev/fd/7' "$(f_num)"

# 4.1 exec ohne Befehl: Umleitung gilt fuer die Shell weiter
f_exec(){ local v=""; exec </dev/null; read -r v || echo "EOF (liest /dev/null, nicht die Pipe)"; echo "v=${v}"; }
p 'printf abc | ( exec </dev/null; read )' "$(printf 'abc\n' | ( f_exec ) | paste -sd' ')"

# 3.7.1: einfacher Befehl expandiert seine Woerter vor den Umleitungen; zusammengesetzter Befehl leitet vor dem Koerper um
p 'einfach: echo "$(cat)" <<<H' "$(printf 'P\n' | { echo "$(cat)" <<<H; })"
p 'einfach: x=$(cat) <<<H' "$(printf 'P\n' | { x=$(cat) <<<H; echo "${x}"; })"
p 'einfach: local -r x=$(cat) <<<H' "$(printf 'P\n' | { f_l(){ local -r x=$(cat) <<<H; echo "${x}"; }; f_l; })"
p 'einfach: echo <(cat) Inhalt <<<H' "$(printf 'P\n' | { f_ps(){ local p; p=$(cat "$1"); echo "${p}"; }; f_ps <(cat) <<<H; })"
p 'Block: { echo "$(cat)"; } <<<H' "$(printf 'P\n' | { { echo "$(cat)"; } <<<H; })"
p 'for: for x in $(cat); do; done <<<H' "$(printf 'P\n' | { for x in $(cat); do echo "${x}"; done <<<H; })"
p 'case: case $(cat) in esac <<<H' "$(printf 'P\n' | { case $(cat) in H) echo H ;; *) echo P ;; esac <<<H; })"
p 'if: if [[ $(cat) == H ]]; fi <<<H' "$(printf 'P\n' | { if [[ $(cat) == H ]]; then echo H; else echo P; fi <<<H; })"
p 'while-Kopf: while x=$(cat); do break; done <<<H' "$(printf 'P\n' | { while x=$(cat); do echo "${x}"; break; done <<<H; })"

# 3.6/3.5.6: Prozess einer <( ) im Umleitungswort erbt das stdin der Shell, nicht die Umleitung, in deren Wort er steht
p 'done < <(cat): <(cat) liest' "$(printf 'P\n' | { while read -r a; do echo "${a}"; done < <(cat); })"
# Mehrere stdin-Umleitungen an einem Befehl (SC2261) und Pipe plus eigene stdin-Umleitung (SC2259) sind hier nicht erprobt:
# Beide meldet ShellCheck als Fehler; SC2259-Doku: "the redirection takes precedence"; p1check meldet SC2261-Formen fail-closed.
p 'printf P | echo "$(cat)"' "$(printf 'P\n' | echo "$(cat)")"
# 3.6.6: $( ) im Heredoc-Koerper wird beim Anlegen der Umleitung expandiert, liest also nicht den Heredoc selbst
f_hdoc(){ cat <<EOF
$(cat)
EOF
}
p 'cat <<EOF $(cat) EOF' "$(printf 'P\n' | f_hdoc)"
f_hdoc_block(){ { cat; } <<EOF
H$(cat)
EOF
}
p '{ cat; } <<EOF H$(cat) EOF' "$(printf 'P\n' | f_hdoc_block)"

# 3.2.4: ohne Job-Control liest ein asynchroner Befehl /dev/null, wenn keine Umleitung bzw. Pipe im Skript sein stdin setzt.
# Die Probe wird mit `printf 'S\n' | bash e0049-fd-probe.sh` gerufen: das geerbte stdin des Skripts traegt S.
f_bg_geerbt(){ local o; o=$(cat & wait "$!"); echo "[${o}]"; }
p 'geerbt: $(cat & wait)' "$(f_bg_geerbt)"
f_bg_pipe(){ local o; o=$(cat & wait "$!"); echo "[${o}]"; }
p 'printf P | { cat & wait; }' "$(printf 'P\n' | f_bg_pipe)"
f_bg_umleitung(){ local o; o=$( { cat & wait "$!"; } <<<H ); echo "[${o}]"; }
p '{ cat & wait; } <<<H' "$(f_bg_umleitung)"
p 'Vergleich ohne &: $(head -n 1)' "[$(head -n 1)]"

# 3.2.6 coproc: stdin des Coprozesses ist eine Pipe der Shell
f_co(){ local r; coproc CO { read -r l; echo "got ${l}"; }; echo hi >&"${CO[1]}"; read -r r <&"${CO[0]}"; wait "${CO_PID}"; echo "${r}"; }
p 'coproc { read l; echo got $l; }' "$(f_co)"
