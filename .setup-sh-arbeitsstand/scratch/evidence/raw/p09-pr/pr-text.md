<!-- Entwurf. Kein PR ohne „ACK for PR“ (AG-WF-043). Prüfergebnisse vor dem Öffnen am PR-Stand neu eintragen. -->
> **Transparency notice:** This contribution was developed with AI assistance. The maintainer approved the change list; the implementation is largely AI-generated.

## Summary
setup.sh gets one owner per capability, explicit error handling without `set -e`, and fixes for the defects found on the way. `curl | bash` and all commands stay.

## Linked Issues
Refs #1683. The maintainer decided that this work gets no tracking issue of its own.

## What This Actually Changes
Before, the same rule often stood in several places of setup.sh, and the copies had drifted. Example: install, update and secondary each read `.env` their own way, so a value in `.env.local` could count in one command and not in the next. Now one reader follows the grammar and order of compose, and every command uses it.

Before, `set -e` decided what a failure meant, and it does not apply inside conditions. Now each failure is handled where it happens.

## What This PR Fixes / Adds
- An update tries the new code beside the running one and rolls back on every failure or signal until the new start.
- Restore checks the backup before it stops the stack.
- A secondary keeps its settings outside the channel checkout.
- One lock keeps update, restore, converge and other runs apart.
- An unhealthy start is an error, and host services start only after a healthy one.
- A host that already runs the other role is refused before any change.
- All published ports and addresses are checked before a change.
- A backup includes a repo path that compose names through `${SOT_<KEY>}`.

## What Changed In Code
- `setup.sh`: the whole change. The commits follow the sections of the approved plan.
- `docs/policy/setup-sh-audit.md`: new, how to audit setup.sh.
- README and docs: follow the new behaviour.

## Why This Matters For Users / Operators
A failed update or restore used to be able to leave the network without DNS or with half-written settings. Both now stop before the first change or go back.

## Scope Boundaries
- No change to the Rust services, the images, compose files or CI.
- <offene Punkte aus F-018 bis F-021 nach der Antwort eintragen>

## Risk / Rollback / Follow-up
- setup.sh is the entry point of every installation. Risk: a path that the container probes do not cover.
- Rollback: revert the PR. <in der VM prüfen: Rückweg einer Installation und einer Secondary, deren Einstellungen schon in `<state root>/secondary` liegen>
- <Ergebnis der beiden Test-VMs, F-017>

## Local Scope Evidence
```text
<git diff --stat gegen current_dev>
```

## Validation
```bash
shellcheck --norc -x --enable=all --severity=style setup.sh
<ci.sh-Prüfungen, ci-bats, Suite, Einspeisung am PR-Stand>
```
Not run: <CI, VMs, falls offen>

## Type of change
- [x] Bug fix
- [ ] New feature
- [x] Refactor
- [x] Documentation
- [ ] Chore

## Changelog
setup.sh now checks more before it changes anything, rolls a failed update back by itself, and reports failures it used to pass over. A secondary keeps its settings when the channel changes. <nach den VM-Proben: was Betreiber bestehender Installationen tun müssen; Secondary: --rotate verschiebt die Einstellungen>
