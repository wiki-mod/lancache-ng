# Rules for the setup.sh error-handling edit (U-13/U-14)

`set -e` will be removed from setup.sh later (not by you). Every command in your list relies on it today.
Give each one its own explicit error handling. Behaviour must stay the same: today a failure ends the script or
function with the command's exit code; afterwards it must do exactly that, only written out.

## Hard limits

- Edit ONLY `setup.sh` in the worktree you were given. No other file, no other directory.
- NEVER run setup.sh. The only allowed checks are `bash -n setup.sh`, `git diff`, `grep`, `sed -n`, reading.
- No git commit, push, stash, checkout or branch command. No docker. No network. Do not start other agents.
- Touch only the statements in your list. No renames, no reordering, no comment changes, no "improvements" nearby.
- Never add `# shellcheck disable`, `|| true`, `2>/dev/null`, `set -e`, `set +e` or `trap`.
- Do not invent messages or new `die` calls.
- Line numbers in the list are those of the unedited file. Work from the LAST line to the first, or find the
  statement by its text and function, so that inserted lines do not shift the rest.

## Kind A: a bare statement

Append the ending from the list column "Endung" (`|| exit $?` or `|| return $?`) to the whole statement.

```bash
# before                                   # after
umask 022                                  umask 022 || exit $?
x=$(f "${a}")                              x=$(f "${a}") || exit $?
[[ -z "${a}" ]] || x=$(f)                  [[ -z "${a}" ]] || x=$(f) || exit $?
rm -f -- "${a}"                            rm -f -- "${a}" || return $?
read -r x <<< "${y}"                       read -r x <<< "${y}" || exit $?
```

`a && b` in the list: `a && b || exit $?` is WRONG (it also ends when a is false). Write:

```bash
if a; then
    b || exit $?
fi
```

Heredoc: the ending goes on the line with `<<EOF`, not after the closing word: `cat <<EOF || exit $?`.
A statement over several lines with `\`: the ending goes to its real end.
A pipeline: the ending goes to the end of the pipeline.
If the statement ALREADY has `|| exit`, `|| return`, `|| die` or `|| rc=$?` for the failing command, leave it and report it.

## Kind B: SC2312, a `$(...)` inside an argument, a test, a string or a heredoc

Its exit code is lost today. Put it into a variable first, then use the variable.

```bash
# before
[[ "$(f "${a}")" = x ]] || die "text"
# after
local got
got=$(f "${a}") || exit $?
[[ "${got}" = x ]] || die "text"
```

- Declare the variable with `local` inside a function: extend an existing `local` line of that function if there is one near
  its start, else add one. Outside functions no `local`. NEVER write `local x=$(...)`: it hides the exit code.
- Choose a short plain name that is not used elsewhere in that function (check with grep), and that no called function reads.
- Several `$(...)` on one line, or nested ones: one assignment each, inner one first.
- Keep evaluation conditional. If the `$(...)` ran only when an earlier condition was true (after `&&`, `||`, inside `if`),
  it must still run only then. Turn the line into an `if` block when needed.
- `|| die "... $(f) ... (exit $?)"`: `$?` must still be the code of the failed command. Save it first:

```bash
cmd || {
    rc=$?
    hint=$(f) || exit $?
    die "... ${hint} ... (exit ${rc})"
}
```

- Inside `elif` or `while` conditions the assignment cannot simply go before the whole `if`. Restructure so that it still runs
  at the same point, or report the line as open.
- `done < <(f)`: `text=$(f) || exit $?` before the loop, then `done <<< "${text}"`. An empty text gives one empty line; if the loop
  body does not skip empty lines, wrap the loop in `if [[ -n "${text}" ]]`.
- `$(cmd 2>&1 || printf ...)` already handles its failure; move it to a variable all the same, with the ending.

## Kind C: SC2249, a `case` without a default

Add as last branch `*) ;;` in the indentation of the other branches. That is what happens today for unknown values.

## At the end

1. `bash -n setup.sh` must be silent.
2. `git diff --stat` must show only setup.sh.
3. Go through your list once more, row by row, and check that every row is done or reported.
