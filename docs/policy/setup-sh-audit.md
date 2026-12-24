# How to Audit setup.sh

This policy defines how the style, the ownership and the error handling of
`setup.sh` are audited. A reader who has only this file and the repository can
decide for each check whether a deviation exists.

## Contents

1. [Scope](#1-scope)
2. [Binding rules](#2-binding-rules)
3. [Procedure](#3-procedure)
4. [Checks](#4-checks)
5. [Runtime probes](#5-runtime-probes)
6. [Exceptions](#6-exceptions)
7. [Audit record](#7-audit-record)

## 1. Scope

| Item | Value |
| --- | --- |
| Audited | The complete `setup.sh` of one commit, unchanged sections included |
| Candidate | The blob, not the working tree: `git show <commit>:setup.sh > cand.sh` |
| Result | Every check of section 4 is met, or the deviation is a recorded finding |

`setup.sh` is one customer file. It runs from a checkout and from
`curl | bash`, and it depends on nothing in `.github/`.

## 2. Binding rules

The rules are read in their complete text in `AGENTS.md`. This file names them
by identifier only.

| Topic | Rules |
| --- | --- |
| Single owner per capability | `AG-CODE-011` |
| Comments | `AG-CODE-012` |
| Change evidence | `AG-CODE-013` |
| Names | `AG-CODE-014`, `docs/policy/naming-conventions-policy.md` |
| ShellCheck | `AG-VAL-007` |
| Failures, exit codes and pipes | `AG-VAL-004`, `AG-VAL-030`, `AG-VAL-032` |
| Repeated runs and failed validation | `AG-OP-006` to `AG-OP-011` |
| No suppression | `AG-INT-002` |
| Exceptions | `AG-DOC-011` |

## 3. Procedure

1. Record the full commit hash and `git rev-parse <commit>:setup.sh`.
2. Run the command of each check and store the command with its output.
3. Assess every hit. A command is a search aid; its hit count is no result.
4. Record each deviation with line, check and evidence.
5. Run the probes of section 5 for each command whose code changed.

Commands run in the `build-tools` container. `setup.sh` itself runs only in a
disposable container or virtual machine, never on the host of the auditor.

## 4. Checks

### S1 File layout

The sections stand in this order: header, bash guard, shell options, locale and
umask, central values, output functions, dialogs, helper functions, command
functions, dispatcher, installation flow.

```bash
grep -nE '^(set |umask |export |[A-Z_]+=|case |if |while |for )' cand.sh
grep -nE '^[a-z_][a-z0-9_]*\(\)' cand.sh
```

Deviation: a function is defined after the installation flow starts, or a
central value is set between functions without a stated reason.

### S2 Variables and scope

- A global value has an upper-case name and one place that sets it.
- Every other variable in a function is `local`, namerefs included.
- `local x=$(...)` is not used; it hides the exit code of the command.

```bash
grep -nE '^\s*(local|declare|export|readonly) [^#]*=("?)\$\(' cand.sh
```

Deviation: a lower-case variable is written in a function without `local`.

### S3 Values with an owner in the SOT

A value from `.github/yaml/build-manifest.yml` or from the shipped Compose file
is read with `lancache_sot_value` or `prod_env_default`.

```bash
grep -oE '(lancache_sot_value|prod_env_default) [A-Za-z_]+' cand.sh | sort | uniq -c
```

Deviation: a port, path, container name or profile with an SOT key stands in
`setup.sh` as a literal.

### S4 Names

Functions and local variables are snake_case, constants and environment
variables SCREAMING_SNAKE_CASE. Command functions are named `cmd_<command>`.

```bash
grep -nE '^\s*[A-Za-z_][A-Za-z0-9_]*\(\)' cand.sh | sed -E 's/\(\).*//' | grep '[A-Z]'
```

Expected: no output. Deviation: a name states something the function does not
do, or two names exist for one capability.

### S5 Syntax

```bash
bash -n cand.sh
shellcheck --norc -x --enable=all --severity=style cand.sh
bash .github/scripts/ci.sh check shell-guards
```

Expected: exit status 0 and no finding. `# shellcheck disable`,
`source=/dev/null` and a `.shellcheckrc` are deviations.

### S6 Error handling

`setup.sh` runs with `set -uo pipefail` and without `set -e`. `set -e` has no
effect in a function that is called in a condition or before `||`; a command
that depends on it fails silently there.

- Every command that can fail handles its failure in the same statement:
  `|| die "... (exit $?)"`, `|| return $?`, `|| exit $?`, or `if ! ...`.
- A command substitution whose result is used stands in an assignment of its
  own, with its own handling.
- `a && b` as a complete statement is allowed only as the last statement of a
  function that answers yes or no.
- `|| true` and a discarded error message need a comment that names the reason.
- After a failure the message names what failed. "Nothing was changed" is
  printed only when that is true.

```bash
grep -nE 'set [-+][a-z]*e|\|\| true|2>/dev/null' cand.sh
```

### S7 Comments

Each function and each top-level block carries `# What:`, `# Why:` and, where
an origin exists, `# From:`. The text matches the code.

```bash
bash .github/scripts/ci.sh check comments
```

Deviation: What describes something else than the code, or Why repeats What.

### S8 Output and dialogs

| Capability | Owner |
| --- | --- |
| Messages | `print_step`, `print_ok`, `print_warn`, `print_error`, `print_skip`, `die` |
| Frames | `print_title_box`, `print_result_banner` |
| Terminal detection | `terminal_available` |
| Questions | `ask`, `ask_checked`, `ask_list`, `confirm`, `confirm_flag` |

```bash
grep -nE '\bread\b[^|]*tty_fd' cand.sh           # exactly one line, in ask
grep -nE '\bread\b[^|]* -p |^\s*select ' cand.sh  # no output
grep -nE '/dev/tty' cand.sh                       # terminal_available and ask
grep -nE '\\033' cand.sh                          # one line, the colour owner
```

Colour codes reach a channel only when that channel is a terminal.

### S9 Dispatcher

One `case` maps former spellings to command names; one `case` runs the
command. Before the dispatcher nothing changes the host. Every command has a
help text, and every help text has a command.

```bash
grep -nE '^case "\$\{setup_command\}"' cand.sh
```

### S10 One owner per capability

1. Name the capability and its synonyms.
2. Search for all of them.
3. Compare the behavior of the hits: inputs, results, error paths, effects.
4. Equal behavior has one owner. Separate code needs a stated difference in
   behavior; a different name or place is none.

A consolidation is complete only with a search before and after the change.

### S11 Check, secure, act

Every command checks first, secures the state second and changes it last. A
check that is possible before the first change does not stand after it. Status,
help and preview paths change nothing. A failed change restores the secured
state or states exactly what is left.

### S12 Completeness

Each line of `cand.sh` belongs to one audited function or top-level block. An
audit of the diff alone is incomplete.

## 5. Runtime probes

| Probe | Expected |
| --- | --- |
| Every command with `--help`, then a search for changed files | No change |
| Unknown command | Usage on stderr, exit status not 0 |
| Every command with a failure forced at its last check | State equal to the state before |
| Second run with the same answers | No restart, no changed file |
| Interrupt between securing and acting | State restored |
| Output redirected to a file | No colour codes in the file |
| `curl \| bash` with a terminal and without one | Questions from the terminal; without one a clear error |

## 6. Exceptions

An exception to a check is valid only with the approval of the maintainer. It
is listed here with the fields of `AG-DOC-011`: Scope, Reason, Tracking,
Validation and Non-Expansion. The list is empty.

## 7. Audit record

The record contains the commit and blob hash, each command with its output,
every finding with its assessment, and the result of each probe. It is stored
in the pull request that changes `setup.sh`.

## Howto audit this file

The audit procedure of this file is `docs/policy/howto-audit-documentation.md`.
