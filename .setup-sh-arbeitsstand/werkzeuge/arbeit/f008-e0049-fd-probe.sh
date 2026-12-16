#!/usr/bin/env bash
# Probe zu E-0049 Gate R14 (A): Quelle von fd 0 und Lebensdauer von fd-Umleitungen, Optionen wie setup.sh Zeile 18.
# setup.sh setzt sonst nur lokal `shopt -s execfail` mit `set +e` (7737-7741); varredir_close setzt es nicht.
# Jeder Fall gibt aus, was er liest. Erwartung laut Handbuch steht in E-0049 neben dem Fall.
# Aufruf: printf 'S\n' | bash e0049-fd-probe.sh
# Faelle, deren Leser die Pipe nicht leert, enden mit `cat >/dev/null`: sonst kann der Erzeuger SIGPIPE (rc 141) bekommen.
set -euo pipefail
bv=$(bash --version)
printf '%s\n' "${bv%%$'\n'*}"
po=$(set -o | grep -E '^pipefail')
# shopt <name> liefert rc 1, wenn die Option aus ist; eine leere Ausgabe ist ein Fehler.
vc=$(shopt varredir_close) || [[ -n ${vc} ]] || exit 2
echo "Optionen: $- ${po} ${vc}"
p(){ printf '%-44s -> %s\n' "$1" "$2"; }

# 3.2.3: linke Seite liest das stdin des Aufrufers, rechte Seite die Pipe
r=$(printf abc | { cat | wc -c; }); p 'L: printf abc | { cat | wc -c; }' "${r}"
r=$(printf L | { cat /dev/stdin | cat; }); p 'L: printf L | { cat /dev/stdin | cat; }' "${r}"
r=$(printf 'x\n' | { read -r v; echo "${v}"; }); p "R: printf x | { read -r v; echo \$v; }" "${r}"
r=$(printf 'w\n' | cat /dev/fd/0); p 'R: printf w | cat /dev/fd/0' "${r}"
r=$(printf 'y\n' | { read -r -u 0 v; echo "${v}"; }); p 'R: printf y | { read -r -u 0 v; }' "${r}"
r=$(printf 'z\n' | { read -r -u 3 v 3<&0; echo "${v}"; }); p 'R: printf z | { read -r -u 3 v 3<&0; }' "${r}"
r=$(printf 'q\n' | cat <&0); p 'R: printf q | cat <&0' "${r}"
# Optionsargument im selben Wort (read/mapfile parsen wie getopt); -d nimmt den Rest des Worts als Trenner
r=$(printf 'a\n' | { read -ru0 v; echo "${v}"; }); p 'R: printf a | { read -ru0 v; }' "${r}"
r=$(printf 'b\n' | { read -r -u3 v 3<&0; echo "${v}"; }); p 'R: printf b | { read -r -u3 v 3<&0; }' "${r}"
r=$(printf 'xuy\n' | { read -rdu v; echo "${v}"; }); p 'R: printf xuy | { read -rdu v; } (Trenner u)' "${r}"
r=$(printf 'c\n' | { mapfile -tu0 a; echo "${a[0]}"; }); p 'R: printf c | { mapfile -tu0 a; }' "${r}"
# 3.1.2: Quoting aendert den Wortinhalt nicht
r=$(printf 'd\n' | cat '/dev/stdin'); p "R: printf d | cat '/dev/stdin'" "${r}"
r=$(printf 'e\n' | cat /dev/"fd"/0); p 'R: printf e | cat /dev/"fd"/0' "${r}"
r=$(echo | { if [[ -t '0' ]]; then echo tty; else echo kein-tty; fi; cat >/dev/null; }); p "echo | [[ -t '0' ]]" "${r}"
r=$({ echo err >&2; } |& cat); p '|&: { echo err >&2; } |& cat' "${r}"
r=$(echo | { if [[ -t 0 ]]; then echo tty; else echo kein-tty; fi; cat >/dev/null; }); p 'echo | [[ -t 0 ]]' "${r}"

# 3.6: {VAR}-Umleitung an einem Befehl ausser exec bleibt offen (ohne varredir_close)
f_var(){ local fd s; : {fd}</dev/null; if [[ -e /dev/fd/${fd} ]]; then s=offen; else s=zu; fi; exec {fd}<&-; echo "${s}"; }
r=$(f_var); p ": {fd}</dev/null; danach /dev/fd/\$fd" "${r}"
# Vergleich: N</datei an einem Befehl gilt nur fuer diesen Befehl
f_num(){ local s; : 7</dev/null; if [[ -e /dev/fd/7 ]]; then s=offen; else s=zu; fi; echo "${s}"; }
r=$(f_num); p ': 7</dev/null; danach /dev/fd/7' "${r}"

# 4.1 exec ohne Befehl: Umleitung gilt fuer die Shell weiter
f_exec(){ local v=""; exec </dev/null; read -r v || echo "EOF (liest /dev/null, nicht die Pipe)"; echo "v=${v}"; }
r=$(printf 'abc\n' | { ( f_exec ); cat >/dev/null; } | paste -sd' '); p 'printf abc | ( exec </dev/null; read )' "${r}"

# 3.7.1: einfacher Befehl expandiert seine Woerter vor den Umleitungen; zusammengesetzter Befehl leitet vor dem Koerper um
r=$(printf 'P\n' | { echo "$(cat)" <<<H; }); p "einfach: echo \"\$(cat)\" <<<H" "${r}"
r=$(printf 'P\n' | { x=$(cat) <<<H; echo "${x}"; }); p "einfach: x=\$(cat) <<<H" "${r}"
r=$(printf 'P\n' | { f_l(){ local -r x=$(cat) <<<H; echo "${x}"; }; f_l; }); p "einfach: local -r x=\$(cat) <<<H" "${r}"
r=$(printf 'P\n' | { f_ps(){ local p; p=$(cat "$1"); echo "${p}"; }; f_ps <(cat) <<<H; }); p 'einfach: echo <(cat) Inhalt <<<H' "${r}"
r=$(printf 'P\n' | { { echo "$(cat)"; } <<<H; cat >/dev/null; }); p "Block: { echo \"\$(cat)\"; } <<<H" "${r}"
r=$(printf 'P\n' | { for x in $(cat); do echo "${x}"; done <<<H; cat >/dev/null; }); p "for: for x in \$(cat); do; done <<<H" "${r}"
r=$(printf 'P\n' | { case $(cat) in H) echo H ;; *) echo P ;; esac <<<H; cat >/dev/null; }); p "case: case \$(cat) in esac <<<H" "${r}"
r=$(printf 'P\n' | { if [[ $(cat) == H ]]; then echo H; else echo P; fi <<<H; cat >/dev/null; }); p "if: if [[ \$(cat) == H ]]; fi <<<H" "${r}"
r=$(printf 'P\n' | { while x=$(cat); do echo "${x}"; break; done <<<H; cat >/dev/null; }); p "while-Kopf: while x=\$(cat); do break; done <<<H" "${r}"

# 3.6/3.5.6: Prozess einer <( ) im Umleitungswort erbt das stdin der Shell, nicht die Umleitung, in deren Wort er steht
r=$(printf 'P\n' | { while read -r a; do echo "${a}"; done < <(cat); }); p 'done < <(cat): <(cat) liest' "${r}"
# Mehrere stdin-Umleitungen an einem Befehl (SC2261) und Pipe plus eigene stdin-Umleitung (SC2259) sind hier nicht erprobt:
# Beide meldet ShellCheck als Fehler; SC2259-Doku: "the redirection takes precedence"; p1check meldet SC2261-Formen fail-closed.
r=$(printf 'P\n' | echo "$(cat)"); p "printf P | echo \"\$(cat)\"" "${r}"
# 3.6.6: $( ) im Heredoc-Koerper wird beim Anlegen der Umleitung expandiert, liest also nicht den Heredoc selbst
f_hdoc(){ cat <<EOF
$(cat)
EOF
}
r=$(printf 'P\n' | f_hdoc); p "cat <<EOF \$(cat) EOF" "${r}"
f_hdoc_block(){ { cat; } <<EOF
H$(cat)
EOF
}
r=$(printf 'P\n' | f_hdoc_block); p "{ cat; } <<EOF H\$(cat) EOF" "${r}"

# 3.2.4: ohne Job-Control liest ein asynchroner Befehl /dev/null, wenn keine Umleitung bzw. Pipe im Skript sein stdin setzt.
# Die Probe wird mit `printf 'S\n' | bash e0049-fd-probe.sh` gerufen: das geerbte stdin des Skripts traegt S.
f_bg_geerbt(){ local o; o=$(cat & wait "$!"); echo "[${o}]"; }
r=$(f_bg_geerbt); p "geerbt: \$(cat & wait)" "${r}"
f_bg_pipe(){ local o; o=$(cat & wait "$!"); echo "[${o}]"; }
r=$(printf 'P\n' | f_bg_pipe); p 'printf P | { cat & wait; }' "${r}"
f_bg_umleitung(){ local o; o=$( { cat & wait "$!"; } <<<H ); echo "[${o}]"; }
r=$(f_bg_umleitung); p '{ cat & wait; } <<<H' "${r}"
r=$(head -n 1); p "Vergleich ohne &: \$(head -n 1)" "[${r}]"

# 3.2.6 coproc: stdin des Coprozesses ist eine Pipe der Shell
f_co(){ local r; coproc CO { read -r l; echo "got ${l}"; }; echo hi >&"${CO[1]}"; read -r r <&"${CO[0]}"; wait "${CO_PID:?}"; echo "${r}"; }
r=$(f_co); p "coproc { read l; echo got \$l; }" "${r}"
