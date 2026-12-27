CLD-1798350607
> **Transparency notice:** This contribution was developed with AI assistance. The maintainer approved the main change list; further defects were found and fixed under the repository rules. The implementation is largely AI-generated.

## Summary
setup.sh gets one owner per capability, explicit error handling without `set -e`, and fixes for the defects found on the way. `curl | bash` and all commands stay.

## Linked Issues
Refs #1683. The maintainer decided that this work gets no tracking issue of its own.

## What This Actually Changes
Before, the same rule often stood in several places of setup.sh, and the copies had drifted. Example: install, update and secondary each read `.env` their own way, so a value in `.env.local` could count in one command and not in the next. Now one reader follows the grammar and order of compose, and every command uses it.

Before, `set -e` decided what a failure meant, and it does not apply inside conditions. Now each failure is handled where it happens.

## What This PR Fixes / Adds
- The stack starts on Debian 13 and Ubuntu 26.04 again: their kernels refuse a bind mount of single files below `/proc/1/net`, so compose now mounts the directory. `ci.sh` had removed these mounts from its own copy, so CI stayed green while installs failed; that workaround is gone.
- An update tries the new code beside the running one and rolls back on every failure or signal until the new start.
- Restore checks the backup before it stops the stack.
- An old `config/prod/<service>.local.env` that cannot be read, or holds a value the `.env` cannot keep, stops the update with exit 1 and names the key and the file; before, the raw line was copied into `.env`.
- When a new secondary does not start and the `current` link cannot be set back, setup.sh warns and still puts the old secondary back into its earlier state.
- A secondary keeps its settings outside the channel checkout.
- One lock keeps update, restore, converge and other runs apart.
- An unhealthy start is an error, and host services start only after a healthy one.
- A host that already runs the other role is refused before any change.
- All published ports and addresses are checked before a change.
- A backup includes a repo path that compose names through `${SOT_<KEY>}`.
- `update-ip`, `configure-upstream-dns` and `reset-sign-in` stop when `.env.local` sets the key they change. Install and update write the value and warn: README promises that this file may override single values, and a refusal would break every update on such a host. The approved list said "all writers refuse"; this is the one place that differs from it.
- The bundle of `create-logs-for-issue` holds no secret of an `.env` that compose cannot read.
- A signal during the cleanup keeps the last copy of the settings and names it.
- The migration from 0.3 pulls the new images before it stops the old stack; a missing image used to cost the network its DNS until the rollback was done. The message also names a pinned v0.3 tag as a cause, with a command that leaves the old `.env` as it is.
- The migration from 0.3 takes over the domains added in the old Admin UI.
- A 0.3 migration that fails or gets a signal after it stopped the old stack starts that stack again, and the next attempt works, also after a killed run.
- On OpenRC an update from 0.4.0 no longer waits for the converge loop that waits for the update.
- git is installed when a checkout has to be read on a host without it.

## What Changed In Code
- `setup.sh`: one commit adds braces to every variable (syntax tree unchanged); every other commit holds one group of capabilities and names in its message the owner, the search, what was merged and what stays apart.
- `deploy/prod/docker-compose.yml`: `DHCP_PROXY_CUSTOM_OPTIONS`, which no service read, is removed; one mount of `/proc/1/net` replaces two single ones.
- `.github/yaml/build-manifest.yml`: `HOST_NET_SOURCE` and `HOST_NET_DIR` replace the two single source paths.
- `.github/scripts/ci.sh`: the telemetry mount workaround is removed. The kept SOT default rows are now kept per SOT file: the impact check compared this branch with itself, so the images that take the changed defaults were not built and `validate` found none.
- `docs/policy/setup-sh-audit.md`: new, how to audit setup.sh.
- README and docs: follow the new behaviour; also what the one-line install needs on a bare Alpine, and that a secondary follows only the domains of the Admin UI.

## Why This Matters For Users / Operators
A failed update or restore used to be able to leave the network without DNS or with half-written settings. Both now stop before the first change or go back.

## Scope Boundaries
- No change to the Rust services. The images `services`, `dns`, `dhcp` and `ui` are built again, because the changed `HOST_NET_*` defaults are part of them. In CI only the two points named above change.
- No new Bats tests; the maintainer declined them.
- AG-CODE-011: five commits carry a confirmation that was not true when it was written. 1389b5ff, f99279c6, b558a5c4 and b987e0ad confirm a wider search of the repository than the one done; 62ac88fe was changed before its search results were read. The searches were repeated over the whole repository; the corrections are in b3951a95, dd0c73b0 and 148d5d7c. For the way back of a secondary in 148d5d7c the search after the change ran only after that commit; it found no second place.

## Risk / Rollback / Follow-up
- setup.sh is the entry point of every installation. Risk: a path that the container probes below do not cover.
- Rollback: revert the PR. An older setup.sh does not know `<state root>/secondary`: copy the settings of a moved secondary back to `deploy/prod` of its channel first. Not tested on a real host.
- The nightly images carry the old telemetry paths until this branch is merged and a nightly is built; until then the Admin UI shows no host network counters with the compose file of this branch.
- After a full disk Docker can report a stopped container as running; setup.sh then does not start it, as before. `docker start <name>` helps.

### Stateful behavior (AG-OP-013)
- Owned state: `.env`, `.env.local` (read, renamed only when it stands alone), compose override files, the channel checkouts, the `current` link, `<state root>/secondary`, backups, host services for updates and DHCP convergence, one lock.
- Target state: one checkout per channel, `current` names the running one, settings complete for the compose template, host services installed and running.
- Same command again: settings, secrets and own values stay; nothing is written when nothing differs.
- Failure in the middle: checks run before the first change. After that a failure or a signal restores the settings, the link and the old code, or prints the command that finishes the job.
- Proof: container probes for update, rollback, signals, restore, secondary and repeated runs.

### Automation (AG-VAL-028, AG-VAL-029)
Comments, shell guards, ShellCheck, SOT identity and naming are already checked by `ci.sh`. A check for "one owner per capability" is not added: equal behavior under another name cannot be found by a cheap pattern. How to audit by hand is in `docs/policy/setup-sh-audit.md`. Failure classes without a CI check are listed with a manual check in section 11.2 of `docs/combined-release-and-checklist.md`.

## Local Scope Evidence
```text
 .github/scripts/ci.sh                         |    80 +-
 .github/yaml/build-manifest.yml               |    31 +-
 .gitignore                                    |     7 +-
 README.md                                     |    97 +-
 deploy/prod/docker-compose.yml                |    11 +-
 docs/README.md                                |    34 +-
 docs/architecture-ng.md                       |     7 +-
 docs/combined-release-and-checklist.md        |    12 +-
 docs/design-plannings/capability-inventory.md |    12 +-
 docs/policy/setup-sh-audit.md                 |   226 +
 docs/threat-model.md                          |     9 +-
 setup.sh                                      | 11594 ++++++++++++++----------
 12 files changed, 7412 insertions(+), 4708 deletions(-)
```

## Validation
```bash
shellcheck --norc -x --enable=all --severity=style setup.sh   # 0 findings, no disable directive
bash .github/scripts/ci.sh check all          # 20 of 20 clean, with the 27 default Bats tests
bash .github/scripts/ci.sh check cargo-audit  # clean
bash .github/scripts/ci.sh check action-majors # clean
```
`ci.sh validate` started the stack from the nightly images with the compose file of this branch: `STACK_ACCEPTED`, DNS and proxy probes pass. With `check ci-bats enable-all`, 18 tests pass and 9 fail, the same 9 as on `current_dev`; they need a running stack or a built image.

The real `setup.sh` ran in containers; Docker, the registry and the service manager are stand-ins:
- 15 probe scripts for update, rollback, signals, parallel runs, install, repeated install, backup, restore, secondary and settings, run again at 148d5d7c; the commit after it changes only one message and one comment
- the whole 0.3.2 migration with the compose file of v0.3.2, 20 runs, also at 148d5d7c: fixed, short and channel pin, unhealthy new stack, failed copy, Ctrl-C during the copy, the health check and the way back, a killed run, second attempts; zone data, a cache file and an own domain are kept
- a channel switch of a secondary whose start fails and whose `current` link cannot be set back
- channel and tag: 14641 combinations give the same result before and after the merge of two resolvers

The CI of this pull request is green at aea54f6d (run 52069895446): it built `services`, `dns`, `dhcp` and `ui` for both platforms, and `validate` started the stack with these images: `STACK_ACCEPTED`, DNS and proxy probes pass.

Not run: real hosts, a start with systemd or OpenRC as the real init, the 0.3 migration with real images, all DHCP modes, a second IP that belongs to another device. An earlier draft ran on virtual machines; those runs do not count for this code.

## Type of change
- [x] Bug fix
- [ ] New feature
- [x] Refactor
- [x] Documentation
- [ ] Chore

## Changelog
setup.sh now checks more before it changes anything, rolls a failed update back by itself, and reports failures it used to pass over. A secondary keeps its settings when the channel changes. On a secondary, the next `setup.sh secondary --name <name> --rotate` (asks for a new token) moves the settings to `<state root>/secondary`.
