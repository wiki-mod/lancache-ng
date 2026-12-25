<!-- Entwurf. Kein PR ohne „ACK for PR“ (AG-WF-043). Erste Zeile beim Öffnen: CLD-<date +%s>; als Entwurf öffnen; Label, Milestone, Projekt setzen (AG-GH-008). Titel: refactor: one owner per capability in setup.sh. Stand: PR-Zweig 62bfbf46. -->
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
- A secondary keeps its settings outside the channel checkout.
- One lock keeps update, restore, converge and other runs apart.
- An unhealthy start is an error, and host services start only after a healthy one.
- A host that already runs the other role is refused before any change.
- All published ports and addresses are checked before a change.
- A backup includes a repo path that compose names through `${SOT_<KEY>}`.
- `update-ip` and `configure-upstream-dns` stop when `.env.local` sets the key they change; an update warns and goes on.
- The bundle of `create-logs-for-issue` holds no secret of an `.env` that compose cannot read.
- A signal during the cleanup keeps the last copy of the settings and names it.
- The migration from 0.3 pulls the new images before it stops the old stack; a missing image used to cost the network its DNS until the rollback was done. The message also names a pinned v0.3 tag as a cause, with a command that leaves the old `.env` as it is.
- The migration from 0.3 takes over the domains added in the old Admin UI.
- A 0.3 migration that fails or gets a signal after it stopped the old stack starts that stack again, and the next attempt works, also after a killed run.
- On OpenRC an update from 0.4.0 no longer waits for the converge loop that waits for the update.
- git is installed when a checkout has to be read on a host without it.

## What Changed In Code
- `setup.sh`: the first commit only adds braces (syntax tree unchanged); the second holds the change, with the owner of each capability in its message; the fourth fixes what a last full reading of all new and changed functions found; the next four come from the checks after it: two fixes and two consolidations; the later ones come from test runs and are named below. The single steps are on `cld/setup-sh-konsolidierung`.
- `deploy/prod/docker-compose.yml`: `DHCP_PROXY_CUSTOM_OPTIONS`, which no service read, is removed; one mount of `/proc/1/net` replaces two single ones.
- `.github/yaml/build-manifest.yml`: `HOST_NET_SOURCE` and `HOST_NET_DIR` replace the two single source paths.
- `.github/scripts/ci.sh`: the telemetry mount workaround is removed.
- `docs/policy/setup-sh-audit.md`: new, how to audit setup.sh.
- README and docs: follow the new behaviour; also what the one-line install needs on a bare Alpine, and that a secondary follows only the domains of the Admin UI.

## Why This Matters For Users / Operators
A failed update or restore used to be able to leave the network without DNS or with half-written settings. Both now stop before the first change or go back.

## Scope Boundaries
- No change to the Rust services or the images. In CI only the workaround named above is removed.
- AG-CODE-011: for the capabilities listed in the second commit, no search of the whole repository before the first draft is on record. The search was redone by behavior and found no second owner, but it does not repair the order. Needs a maintainer decision.

## Risk / Rollback / Follow-up
- setup.sh is the entry point of every installation. Risk: a path that neither the container probes nor the machine runs below cover.
- Rollback: revert the PR. An older setup.sh does not know `<state root>/secondary`: copy the settings of a moved secondary back to `deploy/prod` of its channel first. Not tested on a real host.
- The nightly images carry the old telemetry paths until CI builds new ones; until then the Admin UI shows no host network counters.
- After a full disk Docker can report a stopped container as running; setup.sh then does not start it, as before. `docker start <name>` helps.

### Stateful behavior (AG-OP-013)
- Owned state: `.env`, `.env.local` (read, renamed only when it stands alone), compose override files, the channel checkouts, the `current` link, `<state root>/secondary`, backups, host services for updates and DHCP convergence, one lock.
- Target state: one checkout per channel, `current` names the running one, settings complete for the compose template, host services installed and running.
- Same command again: settings, secrets and own values stay; nothing is written when nothing differs.
- Failure in the middle: checks run before the first change. After that a failure or a signal restores the settings, the link and the old code, or prints the command that finishes the job.
- Proof: container probes for update, rollback, signals, restore, secondary and repeated runs.

### Automation (AG-VAL-028, AG-VAL-029)
Comments, shell guards, ShellCheck, SOT identity and naming are already checked by `ci.sh`. A check for "one owner per capability" is not added: equal behavior under another name cannot be found by a cheap pattern. New Bats tests for update, restore and secondary would need a maintainer ACK first (AG-CODE-010), so these paths have no automatic regression test yet.

## Local Scope Evidence
```text
 .github/scripts/ci.sh                         |    71 -
 .github/yaml/build-manifest.yml               |    31 +-
 .gitignore                                    |     1 +
 README.md                                     |    88 +-
 deploy/prod/docker-compose.yml                |    11 +-
 docs/README.md                                |    34 +-
 docs/architecture-ng.md                       |     7 +-
 docs/combined-release-and-checklist.md        |     4 +-
 docs/design-plannings/capability-inventory.md |    12 +-
 docs/policy/setup-sh-audit.md                 |   226 +
 docs/threat-model.md                          |     9 +-
 setup.sh                                      | 11541 ++++++++++++++----------
 12 files changed, 7358 insertions(+), 4677 deletions(-)
```

## Validation
```bash
shellcheck --norc -x --enable=all --severity=style setup.sh   # 0 findings, no disable directive
# on every changed file, each exit 0:
bash .github/scripts/ci.sh check <name> <files>
#   comments shellcheck shell-guards language-policy line-endings governance-guards
#   executable-bits bats-and-chain sot-identity-inputs mutable-refs
bats   # the 27 setup.sh tests, all ok
```
Container probes at the last commit, compared with e2f77610: update, rollback, signals, restore, backup (25 of 25 with an archive), locks, secondary, role checks. Differences are wording, times, random values and the order compose lists services in.

The whole 0.3.2 migration ran in containers at the last commit with the real compose file of v0.3.2; registry and services are stand-ins. 20 runs: pinned tag, the command from the message (`latest` and `nightly`), short pin, unhealthy new stack, a failed copy, Ctrl-C during the copy, the health check and the way back, a killed run, a cleanup that was cut off, an old record, and second attempts. Zone data, a cache file and an own domain are kept.

Runs on virtual machines with real Docker and real images, started with `curl | bash` from this branch. "Seen on both" means Debian 13 with systemd and Alpine 3.24 with OpenRC:
- both: fresh install, repeated install, reboot, DNS answers, cache MISS then HIT, backup and restore, rollback of an update whose health check fails, no start without a terminal or without root
- Debian: update to other images, signal during the start, a second command beside a running one, no network, full disk, `update-ip`, `configure-upstream-dns` with a live and a dead server, `reset-sign-in`, `debug`, log bundle without secrets
- secondary on Alpine with a primary on Debian: wrong token, guided setup, DNS answers, new domain from the Admin UI, `--rotate` after `update-ip`, reboot, answers while the primary's DNS is down, role refusal
- update from release 0.4.0 with data on Alpine: settings, cache, own domain, LAN record and CA are kept
- migration from release 0.3.2 on Debian: LAN record, DNS, cache MISS then HIT, reboot; a missing image leaves the old stack running

These runs used several commits between ebb0dbf2 and e2f77610, not all of them the last one.

Not run: the 0.3 migration with real images at the last commit, the CI of this pull request, real hardware, all DHCP modes, a second IP that belongs to another device, a channel switch, moving a secondary from its old directory.

## Type of change
- [x] Bug fix
- [ ] New feature
- [x] Refactor
- [x] Documentation
- [ ] Chore

## Changelog
setup.sh now checks more before it changes anything, rolls a failed update back by itself, and reports failures it used to pass over. A secondary keeps its settings when the channel changes. On a secondary, the next `setup.sh secondary --name <name> --rotate` (asks for a new token) moves the settings to `<state root>/secondary`.
