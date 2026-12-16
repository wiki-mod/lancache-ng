CLD-1796370460

> **Transparency notice:** This contribution was developed with AI assistance. I reviewed and tested the result, but the implementation may be partly or largely AI-generated.

## Summary
Serves several LAN domains from the primary (one zone, records and DDNS domain per domain, DNSSEC for own endings) and, since PR #2020 was merged into this branch on 2026-12-03 (15481a6d), carries the Rust monolith: one package and one executable `lancache-ng` for the roles ui, watchdog, dns and cachehamster, with every capability under one owner and REST and CLI for each. **State:** everything is built; the two secondary cases of the release checklist that were open (11.4) are fixed at their root causes (23596f75), passed from the CI images of that commit and left 11.4 (25108929).

## Linked Issues
Refs #1683
Contains PR #2020 (`cld/monolith`, merged into this branch); its body keeps the commit-by-commit record and validation of the monolith.
Contains PR #2023 (Alpine edge with Kea 3.2 and unversioned clang), merged into this branch on 2026-12-04.

## What This Actually Changes
Before (`current_dev` 46b822cf): the primary served one LAN domain (`DHCP_DOMAIN`) plus an empty `local.<domain>` zone; five Rust crates (ui, watchdog, dns, cachehamster and a shared library) held duplicated helpers; a secondary ran from its own compose file `deploy/secondary`.

After: any number of LAN domains (`DNS_EXTRA_LAN_DOMAINS`), each its own zone, picked per DHCP subnet for DDNS; `local.<domain>` is merged into `<domain>` once and deleted. Own endings the Public Suffix List does not know (.lan, .local) get a signed top zone with DS in the parent, and the recursors check them by trust anchor instead of switching validation off. All Rust code is one file `services/lancache-ng/src/lancache-ng.rs`; the role comes from the first argument (old program names stay valid as links); the CLI is a client of the owner's REST route. Primary and secondary both run from `deploy/prod`.

## What This PR Fixes / Adds
LAN domains and DNS (this branch's own commits):
- Domain list on the DNS page (add, remove, make main), domain dropdown for records, domain per DHCP subnet, Kea DDNS forward domain and `ddns-qualifying-suffix` per subnet, wizard question in `setup.sh`; the upstream conflict check covers every LAN domain; names under `localhost` or `invalid` are refused (RFC 6761).
- DNSSEC for own endings: signing once (no new key per apply), own top zone, NS and current DS in each parent; the recursors of primary and secondary get `addTA` from the keys their node serves (DNSKEY and DS through dnsdist, DS computed per RFC 4034) and keep the NTA on any read error or broken link, for that zone only (a new zone not yet in its parent leaves the others validated); a top zone goes with its last LAN domain.
- PTR kept in step with its A record (refused when no reverse zone serves the address or another name holds it; removed with the A record); PTR tab like the LAN tab; "PTR anlegen" per address and "Alle anlegen" for missing PTR.
- NOTIFY at once after a change (a new record reached the secondary after 4 to 5 s instead of up to 60 s).
- Secondaries follow the primary's zone list: the primary sets each secondary's zones over its pdns API right after a change and in every check; a new secondary gets the whole list at registration (own endings included), and the watchdog matches a secondary that missed a change (restart, outage) in the first round it answers; services reads the Public Suffix List, so its list keeps the own endings, and an unreadable list is an alarm, never a delete; the dns role makes the secondary's recursor follow. The secondary `sync` service that was never approved is removed.
- The watchdog checks every secondary (named alarms, goes on when one is down, reports missing and extra zones); the root zone copy is back (`ROOT_ZONE_MIRROR_URL`).
- The capability matrix in `docs/architecture-ng.md` names every REST route and CLI command with a measured result; four routes (watchdog apply, converge, exec; dns REST health) and about twenty commands were missing.
- The `validate` DNS probe now requires that both DNS ports answer a CDN name with a cache address of the stack (`IP_HTTP` or `IP_HTTPS`), retried for `CI_VALIDATE_DNS_WAIT` tries; before, any answer passed, also the public CDN address. Which port answers which address stays the manual split-routing test (checklist 11.2). The compare and retry helpers moved from `ci.bats` to `ci.sh`, so the probe and the live `ci.bats` tests share them.
- [AG-SETUP-001] asks for a second LAN address `IP_HTTPS` only when HTTPS mode is on (maintainer decision 2026-12-04); without HTTPS it may be empty and must not be required, as `setup.sh` and the compose file already do.
- A LAN domain that is still in use, by records of a person or as `domain-name` of a Kea subnet, cannot leave the list on any save path: the DNS page, a settings save over REST, `config set` and `config validate` all pass one check (`keep_used_domains`). Before, only the remove button checked records, and nothing checked subnets.
- SOA, NS and DS are the stack's own record types in every zone (`STACK_TYPES`; a person cannot add them even if `DNS_LAN_RECORD_TYPES` lists them), and the address and PTR rows of ns1, ns2 and each secondary are the stack's rows (`stack_rows`, the list the writer uses). With that, a removed child zone leaves no NS or DS in its parent LAN zone (before only top zones were cleaned, and names below answered with a referral to a gone zone); a renamed main zone is deleted instead of kept forever; the DNS page no longer lists ns1 as a record. A LAN zone gets a snapshot before delegation rows go.

Monolith (PR #2020, details there):
- One executable, roles chosen by `daemon` words; programs start in SOT order; full REST and CLI per capability (104 CLI commands, 153 REST routes, none missing); every reading CLI command asks the owner over REST; HTTP status of errors follows their cause.
- Inventory of every line of `lancache-ng.rs` (1833 entries, all VERIFIED; 0 code lines outside an entry at 2d69b88f) with AG-CODE-011 evidence per commit; findings fixed in their own commits.
- `setup.sh`: update starts the Admin UI first, secondary register/rotate/move, backup and restore of the full state (settings, Kea, zones), healing; acceptance on fresh Debian 13 hosts on 2026-12-01.
- `deploy/secondary` removed; a secondary runs `deploy/prod` with `COMPOSE_PROFILES=secondary`, which starts only dns.

## What Changed In Code
- `services/lancache-ng/` (new): `Cargo.toml` and the one source file; replaces `services/common`, `services/ui/src/main.rs`, `services/watchdog/src/main.rs`, `services/cachehamster/src/main.rs` and their `Cargo.toml` files; the root `Cargo.toml` names the one package.
- `services/ui/src/templates/*.html`, `services/ui/src/lang/*.json`: domain list and dropdowns, PTR tab, pages read limits and waits from the SOT.
- `services/*/Dockerfile`, `services/ui/nginx/*`: build and run the one binary; `services/dhcp/Dockerfile` new, `services/dns/filter-aaaa.lua` removed.
- `.github/yaml/build-manifest.yml`: new keys and routes, rows without a reader removed; `.github/scripts/ci.sh`, `ci.bats`: one package, role profiles.
- `deploy/prod/docker-compose.yml`: role profiles, secondary included; `deploy/secondary/docker-compose.yml` removed.
- `setup.sh`: LAN domains, secondary, update, backup/restore, healing.
- Docs: README, `docs/architecture-ng.md`, capability inventory, release checklist, threat model, naming policy.

## Why This Matters For Users / Operators
Operators with several networks (home, lab, guests) get a domain per network with names and DDNS in the right place, and .lan names that validate instead of switching DNSSEC off. A secondary follows domains added or removed on the primary. Every function of the Admin UI is also reachable by REST and CLI with the same code, so diagnosis does not depend on the web page.

## Scope Boundaries
- Not in this PR: the remaining duplicates in `setup.sh` (work list P-028; maintainer decision 2026-12-03: own setup.sh audit after this PR); mDNS (separate project).
- PR #2017 (dnsdist, secondary setup, one settings file) is in `current_dev` and merged into this branch (06e1a849); where it gave a job one owner, this branch calls that owner.

## Risk / Rollback / Follow-up
- Release checklist 11.4, 10.5 zone set and secondary down: run from the CI images of 99d13f98 on a real primary and secondary, zone set passed and three root causes showed (setup list without own endings, no match after a missed change, no Public Suffix List in services); fixed in 23596f75; set up, zone set and secondary down passed from the CI images of 23596f75 (run 47306581659), the entry left 11.4 (25108929). A fourth cause, an unreadable Public Suffix List giving a zone list without own endings that removed `lan` from the secondary, fixed in 98aa2f0c at its owner `dns::own_tops`; the watchdog then alarms locally and never counts it against a secondary. The CI images of 98aa2f0c showed one more gap: adding a domain took the AD flag from every own zone on the secondary for about 10 s, because one unread parent DS failed the whole chain; fixed in ebefd1d9 (`dns::ds_or_none` for both DS sides). The CI images of ebefd1d9 (run 47318537017) passed zone set, the short outage and the missing PSL on the same setup; the test setup is removed. Two known gaps of 10.5 stay listed in 11.4 with their owner (e265117c): a removed LAN domain answers SERVFAIL for 3 to 12 s on the secondary before NXDOMAIN (monolith management contract: a secondary route that drops the forward before the zone goes), and `setup.sh secondary` checks the chosen address only with a terminal (`setup.sh` development contract).
- Rollback: revert the merge of this PR; the `local.<domain>` migration is one-way (records stay in `<domain>`); existing volumes are kept, `setup.sh` deletes nothing.
- Behaviour changes: in Kea mode a save that drops a LAN domain needs Kea to answer, else it fails with the Kea error; renaming the main domain while its zone holds records of a person is refused with the record count. A stack restore and a hand edit of the settings file do not pass the in-use check, as a restore must bring back the saved state in full.
- CodeQL #387 (`http://docker` for the local Docker socket) dismissed as won't fix by the maintainer on 2026-12-03.
- This PR was opened without the exact phrase "ACK for PR" (AG-WF-043).

## Local Scope Evidence
```text
 .github/scripts/ci.bats                       |   170 +-
 .github/scripts/ci.sh                         |   482 +-
 .github/yaml/build-manifest.yml               |  1262 ++-
 AGENTS.md                                     |     4 +-
 CONTRIBUTING.md                               |    10 +-
 Cargo.toml                                    |    31 +-
 README.md                                     |   193 +-
 ROADMAP.md                                    |     7 +-
 deploy/prod/docker-compose.yml                |   156 +-
 deploy/secondary/docker-compose.yml           |   151 -
 docs/README.md                                |    88 +-
 docs/architecture-ng.md                       |   269 +-
 docs/ci-2.0-architecture.md                   |     4 +-
 docs/combined-release-and-checklist.md        |   200 +-
 docs/design-plannings/capability-inventory.md |   267 +-
 docs/policy/naming-conventions-policy.md      |    44 +-
 docs/threat-model.md                          |   139 +-
 services/cachehamster/Cargo.toml              |    44 -
 services/cachehamster/src/main.rs             |  2176 ----
 services/common/Cargo.toml                    |    46 -
 services/common/config.rs                     |   767 --
 services/common/shared.rs                     |  5699 ----------
 services/dhcp/Dockerfile                      |    46 +
 services/dns/Dockerfile                       |    48 +-
 services/dns/filter-aaaa.lua                  |    46 -
 services/lancache-ng/Cargo.toml               |    42 +
 services/lancache-ng/src/lancache-ng.rs       | 25042 ++++++++++++++++++++++++++++++++++++++++++++
 services/ui/Cargo.toml                        |    33 -
 services/ui/Dockerfile                        |    13 +-
 services/ui/nginx/conf.d/https.conf           |     2 +-
 services/ui/nginx/nginx.conf                  |    12 +-
 services/ui/nginx/proxy-params.conf           |    16 +-
 services/ui/src/lang/de.json                  |    93 +-
 services/ui/src/lang/en.json                  |    95 +-
 services/ui/src/main.rs                       |  4453 --------
 services/ui/src/templates/base.html           |   224 +-
 services/ui/src/templates/cachehamster.html   |    58 +-
 services/ui/src/templates/dashboard.html      |    63 +-
 services/ui/src/templates/dhcp.html           |    90 +-
 services/ui/src/templates/domains.html        |   535 +-
 services/ui/src/templates/logs.html           |    15 +-
 services/ui/src/templates/setup.html          |    21 +-
 services/watchdog/Cargo.toml                  |    25 -
 services/watchdog/Dockerfile                  |     6 +-
 services/watchdog/src/main.rs                 |   545 -
 setup.sh                                      |  5468 ++++++----
 46 files changed, 31632 insertions(+), 17568 deletions(-)
```

## Validation
```bash
# monolith, last head of PR #2020 (2d69b88f), details in PR #2020:
bash .github/scripts/ci.sh check all          # check-all=clean rc=0
cargo fmt --check; cargo clippy; cargo test; cargo build --release; cargo audit   # rc=0 on 5271bccc (no Rust change after)
# CI 2.0 run 47190589575 on 2d69b88f: success; CodeQL: no open alert
# live against the head binary: every reading route (52 GET) and reading CLI command (50),
# writing paths, watchdog, Kea edits and rollback, secondary register/rotate
# LAN domains with real PowerDNS in the monolith: add/main/remove, records, PTR (45367400, 4fad25f0),
# full-state backup and restore incl. an extra LAN domain (457822e5); DNSSEC for .lan with dig +dnssec, ad flag (09fe3ab0)
# setup.sh on fresh Debian 13 hosts (2026-12-01): install with and without HTTPS, update from v0.3.2/v0.4.0,
# secondary install/rotate/move, backup and restore, healing
# own endings on a secondary (a345f51f): check all clean; cargo fmt --check, clippy, test, release build, audit rc=0;
# old/new with real PowerDNS 5 primary + AXFR secondary: secondary old addNTA for lan and every LAN zone,
# new addTA("lan", ...) equal to pdnsutil export-zone-ds, NTA only for broken links; pdns_recursor with that
# config answers lan, lancache-ng.lan, sub.lancache-ng.lan with AD, broken links NOERROR without AD;
# on a running primary stack the ui and dns containers read the same anchor through dnsdist
# matrix completeness (c3a61d22): check all clean; help of every role and group and every route key in the code
# compared with the matrix, nothing missing; reading commands and the four routes run once on a345f51f in one ui
# container with ui, watchdog, cachehamster and dns (secondary) daemons, without Docker, PowerDNS, nginx, Kea
# validate DNS probe (d9fc85ca): check all clean; in build-tools with set -euo pipefail and set -f:
# public answer for deb.debian.org against allowed 127.0.0.1/127.0.0.2 -> rc 1 (direct and through the poll),
# no answering server -> rc 1, a.root-servers.net against its own address -> rc 0; the live probe runs in this PR's validate job
# AG-SETUP-001 wording (be1f9ded): rule only; setup.sh and deploy/prod/docker-compose.yml already behave so
# Codex review 7402919366 points 2 and 3, root causes (ff6d22d1, f1b603dd, 99d13f98; first fixes 7fb7ecd6, b5fde434):
# check all clean; cargo fmt --check, clippy, test, release build, audit rc=0; old/new with real PowerDNS 5 and a Kea stand-in:
# lan-add of an NS record with NS in DNS_LAN_RECORD_TYPES: old accepted, new 400; removing sub.lancache-ng.lan: old keeps
# NS and DS in lancache-ng.lan (a referral), new removes them (NXDOMAIN with aa), one snapshot and a log line per row;
# config set / config validate without kea.lan (subnet) or rec.lan (record pc1): old passes, new 400; the remove button
# refuses kea.lan; DHCP_DOMAIN rename on a fresh stack: previous build 400 (ns1 counted), new passes, old main zone deleted,
# DNS page without an ns1 row; rename with record pc9 in the main zone: refused
# release checklist 10.5 live from the CI images of 99d13f98 (run 47292161755; real primary and secondary, own network):
# zone set passed (LAN domain and reverse zones in 4 to 12 s, NXDOMAIN after removal on both DNS IPs); a new secondary lacked
# lan; secondary stopped 1 min while a domain was added and one removed: still wrong after 3 min, no AD (stale zone broke
# its DNSSEC chain); a 7 s restart left no watchdog line. Fix 23596f75 (binary in ui and services, PSL mounted): stale
# secondary matched in the first round; 4 s outage matched 17 s after start; 55 s outage 28 s after start, AD on both IPs;
# fresh setup has lan at start; check all clean; cargo fmt --check, clippy, test, release build, audit rc=0
# from the CI images of 23596f75 (run 47306581659): fresh secondary holds lan at first start, every zone with
# AXFR-MASTER-TSIG, AD on both DNS IPs, unsigned AXFR refused; zone add/remove 10 s; reverse off/on; 4 s outage matched
# 21 s after start; 60 s outage (one domain added, one removed) matched 11 s after start
# fix 98aa2f0c on the same setup, services without the PSL mount: CI image of 23596f75 removed lan from the secondary
# ("zones matched"); binary of 98aa2f0c: "Crit dns: own endings unknown", a warning per secondary, no failed check,
# lan stays; PSL back: matched within 5 s; PSL removed and restart: lan stays, both DNS IPs answer; cargo row and
# check all clean
# CI images of 98aa2f0c (run 47314614582) on the same setup: zone add/remove 10 s, short outage matched 21 s after start,
# no own-endings error with the PSL, without it the image behaves as the binary (lan stays); a domain add took AD from
# every own zone on the secondary for 4 to 9 s; binary of ebefd1d9 in primary ui and secondary dns: AD kept on both
# secondary IPs and the primary, the new zone validated after about 40 s; cargo row and check all clean
# CI images of ebefd1d9 (run 47318537017) on the same setup: zones matched 11 s after start, short outage matched 21 s
# after start, AD kept on both secondary IPs while a domain was added, without the PSL "Crit dns" and lan stays
# CI 2.0 on ebefd1d9: success (run 47318537017), CodeQL success (run 47318534604); e265117c changes only 11.4
```

## Type of change
- [x] Bug fix
- [x] New feature
- [x] Refactor
- [x] Documentation
- [ ] Chore

## Changelog
Several LAN domains can be served, each with its own zone, records and DDNS domain; own endings like .lan are signed and validated. All lancache-ng programs are one executable with full REST and CLI per function; a secondary runs from the same compose file as the primary.


