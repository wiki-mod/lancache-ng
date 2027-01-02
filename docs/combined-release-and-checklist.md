# Combined Release and Checklist

This document is the single reference for releasing lancache-ng: the
release-channel contract, the handling of external images, the provenance
evidence of a release, and the validation hurdles a release candidate has to
pass before it is released.

Valid for PR #2020 (`cld/monolith`) at `95b7ad1b`. Section 11.4 lists what
is not verified.

## Contents

1. [Sources of truth](#1-sources-of-truth)
2. [Release model](#2-release-model)
3. [External images](#3-external-images)
4. [Promotion, tags and releases](#4-promotion-tags-and-releases)
5. [Setup and update selection](#5-setup-and-update-selection)
6. [Provenance, SBOM and VEX](#6-provenance-sbom-and-vex)
7. [Rollback and retention](#7-rollback-and-retention)
8. [Validation layers](#8-validation-layers)
9. [Part A: CI gates](#9-part-a-ci-gates)
10. [Part B: live stack scenarios](#10-part-b-live-stack-scenarios)
11. [Coverage, scope and verification status](#11-coverage-scope-and-verification-status)
12. [Release checklist](#12-release-checklist)

---

## 1. Sources of truth

| What | Owner |
| --- | --- |
| Image inventory, channels, retention, platforms, base images | SOT `.github/yaml/build-manifest.yml` |
| Gates, error codes, promotion, tagging, garbage collection | `.github/scripts/ci.sh` (workflows only call it) |
| Workflows | `ci.yml`, `nightly.yml`, `release.yml`, `gc.yml`, `codeql.yml` |
| Install and update behavior | `setup.sh` |
| Binding rules | `AGENTS.md` (`AG-LAW-001`) |

This document names SOT keys and does not copy their values, except where a
value is part of the operator contract.

---

## 2. Release model

lancache-ng releases are stack releases. Runtime service images are not
promoted independently. A consumable channel tag identifies one coherent stack
built from the same source commit and the same release gate.

### 2.1 Package set

| Package | SOT entry | Content |
| --- | --- | --- |
| `services` | `services` | watchdog, syslog-ng, chrony, cachehamster |
| `proxy` | `services` | nginx cache proxy |
| `dns` | `services` | PowerDNS in HTTP and HTTPS mode |
| `dhcp` | `services` | Kea or dnsmasq (proxy or relay), one mode at a time |
| `ui` | `services` | Admin UI |
| `build-tools` | `build_toolchain` | CI and developer validation toolchain |

There is no metadata or pointer package. A channel is the same tag on every
first-party image, moved together by one promotion.

### 2.2 Tags and channels

| Tag | Meaning | Mutability |
| --- | --- | --- |
| `sha-<full-sha>` | One source commit; always the full 40-hex SHA (SOT `release.tag_commit`) | Immutable |
| `nightly` | `current_dev`, moved by `nightly.yml` after validation; pre-stable, not for production | Mutable |
| `vX.Y.Z-rc.N` | Release candidate | Immutable |
| `vX.Y.Z` | Release | Immutable |
| `latest` | `master`; release tags `vX.Y.Z` move it (SOT `release.install_channel`) | Mutable |

- The mutable channels are exactly `latest` and `nightly`
  (SOT `release.channels`).
- `LANCACHE_IMAGE_CHANNEL=edge` and `=dev` are rejected with an error that
  names the valid channels (SOT `release.retired_channels`).
- A fixed install is not a channel: `LANCACHE_IMAGE_TAG` set to an immutable
  `vX.Y.Z`, `vX.Y.Z-rc.N` or `sha-<40 hex>` tag pins images and code to it.
  The former value `LANCACHE_IMAGE_CHANNEL=pinned` is a former name of `latest`
  (SOT `release.channels.latest.former_names`); `setup.sh update` rewrites it.
- Code and images come from one state. `setup.sh` reads the channel's digests
  once, then checks out the newest commit of the channel's branch that fits
  them: the newest `org.opencontainers.image.revision` of the five images, or
  one of the up to `SETUP_CHANNEL_COMMITS_MAX` newest commits after it whose
  `sha-<commit>` tags point to exactly these digests. It warns when that is not
  the tip of the branch. Images without that label (not built by the CI) keep
  the tip; images from outside the branch stop the run.
  `LANCACHE_SETUP_GIT_REF` still names the code exactly.
- A short `sha-` tag is rejected. A build-identity tag uses the prefix
  `identity-` (SOT `release.tag_identity_prefix`), never `sha-`.

### 2.3 Branches and channels

| Branch | Channel | Rule |
| --- | --- | --- |
| `master` | `latest` | Publishes after the required checks pass. Release tags `vX.Y.Z` move `latest`. |
| `current_dev` | `nightly` | A normal push publishes the per-commit `sha-<full-sha>` tags only. `nightly` moves through `nightly.yml` (section 4.2). |
| archived `vX.Y.Z` branches | none | Frozen; they publish no live channel. |

**Direction of flow.**
`current_dev` always wins over `master`:

- `master` is always stale. `current_dev` runs ahead; `master` catches up
  through a release, never the other way round.
- A change made on `master` is history only. It never flows back into
  `current_dev`: nothing is backported or ported from `master` to
  `current_dev`, and doing so breaks AG-REL-013 (section 4.5).
- At a release, `master` is overwritten with the released state of
  `current_dev`. The state that applied at the time of the release is
  preserved in an immutable `release/*` ref (write-protected when created,
  AG-REL-014).

`schedule:` triggers run only from the workflow file on the default branch
(AG-CI-018). `nightly.yml` therefore refreshes `nightly` on schedule only from
the default branch; the manual dispatch works from any branch.

### 2.4 Platforms

The supported prebuilt platforms are the SOT `build_matrix.platforms`
(`linux/amd64`, `linux/arm64`). A build target may narrow the list and never
widen it. `setup.sh` stops before pulling prebuilt images when:

- the host architecture is not x86_64/amd64 or aarch64/arm64, or
- the resolved tag does not publish a manifest for the host architecture
  (checked with `docker buildx imagetools inspect`).

Adding a platform requires the SOT list, the `setup.sh` platform guard and the
validation to change together.

---

## 3. External images

External images are not part of the first-party stack tag. Their owner is the
SOT `base_images` block:

| SOT key | Role |
| --- | --- |
| `base_images.alpine` | Base of the first-party images and of `build-tools` |
| `base_images.buildkit` | BuildKit daemon of the image builds |
| `base_images.trivy` | Trivy image; `ci.sh` copies the binary out |

- nginx, PowerDNS, syslog-ng, chrony, Kea and dnsmasq are apk packages inside
  the first-party images, not external images. The per-image SBOM lists them.
- A compose image outside the `${LANCACHE_*}` first-party references has to
  equal a SOT `base_images` value. The `ci.bats` test `sot_external_images`
  (off by default) reports every other value with `CI-ERROR-CHECK-0014`.
- No workflow step runs in a foreign container. A job runs in its own
  `build-tools` image, or, on a native host, through exactly one `docker run`
  of that image (`ci.sh build-tools-run`). `ci.sh check all` fails a
  `docker://` step that is not a SOT `base_images` value.
- GitHub Actions are named in the SOT `github_actions` block and are used with
  their major tag `vN` (AG-CI-001). The tag lives in `uses:`.
- Mutable external tags are not authoritative release records. A mirrored or
  repackaged external image carries the project's own provenance and SBOM for
  the mirrored digest.

---

## 4. Promotion, tags and releases

### 4.1 Promotion

Public channel tags move only after the full first-party package set has been
built and checked. GHCR has no transaction across packages, so `ci.sh promote`
works like this:

1. It takes the promote lock, the git ref below
   `release.promote_lock_ref` (`refs/ci/promote-lock`), one per channel.
2. It moves nothing for an incomplete or not validated stack.
3. It moves every image's channel tag.
4. It moves already moved tags back to their earlier digest when a later move
   fails.
5. When that move back fails, or a moved service had no earlier digest, the
   channel stays mixed. Then the run keeps the promote lock and marks its note
   `mixed` (`CI-ERROR-PROMOTE-0043`). `setup.sh` waits while the lock exists,
   `gc-refs` keeps a mixed lock, and the next promote run takes it over and
   moves the whole stack again. A run that finds the channel already complete
   frees a mixed lock.

Order of a release:

1. build and scan the full package set;
2. publish the immutable `sha-<full-sha>` images;
3. verify that every required image exists for the same commit;
4. promote the channel that belongs to the event;
5. create or update the release notes from the same package set.

If one required image is missing, the channel is not promoted. `promote-ref`
promotes every target the current ref maps to and refuses a moved branch tip.

`ci.sh validate` assembles the stack candidate of a pull request from exact
image digests: a changed service uses the digest built for its new identity, an
unchanged service reuses the digest accepted for that identity. Nothing is
retagged or pulled from a mutable channel to complete the stack.

The plan builds a pair whose identity image is missing only on a proven input
change from the base (`_ci_impact_classify`): changed build input content, a
changed SOT identity input list or pin, or a changed `ci.sh`, which derives the
pins and so the identity of every service image. A `ci.sh` change does not
rebuild `build-tools` (AG-CI-010).

On every push, `ci.sh assemble-stack` assembles the built services and every
service the plan did not build. An unchanged service gets the index of its
accepted digests under the new `sha-<full-sha>` tag; nothing is rebuilt. So a
`sha-<full-sha>` pin finds all five images (AG-REL-009).

### 4.2 `nightly`

- `nightly.yml` runs on schedule (`23 3 * * *`, UTC) and on
  `workflow_dispatch`. GitHub Actions cron has no time zone.
- Both paths validate the accepted `current_dev` stack and then run
  `ci.sh promote nightly`. `nightly` is never rebuilt.
- Promotion refuses an incomplete or not validated stack, so `nightly` keeps
  its last good state while `current_dev` is broken.

### 4.3 Release candidates and releases

| Tag | Result |
| --- | --- |
| `vX.Y.Z-rc.N` | GitHub prerelease; promotes only its own tag; never moves `latest` |
| `vX.Y.Z` | GitHub release; also moves the channels marked `release_tags: true` in the SOT (`latest`) after the full package set passed the release gate |

`release.yml` runs on a pushed `v*` tag and on `workflow_dispatch`. Its jobs:

| Job | Runs |
| --- | --- |
| `resolve-build-tools`, `plan`, `validate` | image resolution, plan, stack validation |
| `promote` | `promote-ref` |
| `release` | `release-changelog`, `release-images`, `release-publish`, `release-variable`, `release-vex`, `release-branch` |
| `release-provenance` | one `actions/attest` per image digest named by `release-images` |
| `release-sbom` | `release-sbom-stack` |
| `cut-release-tag` | `cut-release-tag` (dispatch only) |
| `promote-build-tools` | `build-tools promote` (dispatch only) |
| `publish-draft` | `release-draft publish` (dispatch only) |

- Every push to a SOT `release_notes.draft_refs` ref (`current_dev`,
  `master`) runs the `ci.yml` job `release-draft` (`ci.sh release-draft`).
  The last push wins and sets the draft's target branch. It keeps one draft
  GitHub release in the
  release-drafter layout from the SOT `release_notes` and
  `release_notes_categories`: `## Changes`, PRs without a group label, then
  one `## <icon> <title>` group per label group, each PR as
  `- #NUMBER | TITLE`, merged since the last published release. The draft
  name and tag are the proposed version: `minor` when a PR carries a group
  with `increment: minor`, otherwise `patch`.
- The maintainer publishes the draft: in the GitHub release view, or with a
  `release.yml` dispatch on `master` with `action: publish-draft`. The
  dispatch refreshes the draft, publishes it with `RELEASE_DRAFTER_PAT` and
  opens a discussion in the SOT `release_notes.discussion_category`; on any
  other ref it fails (`CI-ERROR-RELEASE-0081`). Publishing creates the tag
  and starts `release.yml`.
- `release-publish` keeps a published release as it is and checks its
  prerelease state (AG-REL-014: CI never edits a published release). For a
  tag without a release it creates one with notes in the same layout.
- `release-changelog` writes the published release text of a stable tag to
  `CHANGELOG.md`.
- `release-variable` sets `PROJECT_RELEASE_VERSION` to a stable tag.
- `release-branch` creates `release/vX.Y.Z` on the tag commit of a stable
  tag (SOT `release.release_branch_prefix`). An existing branch on the same
  commit is accepted; on another commit the step fails
  (`CI-ERROR-RELEASE-0087`, AG-REL-014).

### 4.4 Patch tags

`ci.sh cut-release-tag` cuts the next patch tag. It runs only for an explicit
`workflow_dispatch` of `release.yml` with `action: cut-patch`, because a tag
cut needs its own authorization (AG-REL-013). It refuses (exit 2) when:

- the event is not `workflow_dispatch` (`CI-ERROR-RELEASE-0039`);
- the ref is not the release ref (`CI-ERROR-RELEASE-0040`);
- no previous release tag exists; the first release tag is cut by hand
  (`CI-ERROR-RELEASE-0041`);
- the release ref tip is unreadable (`CI-ERROR-RELEASE-0016`) or moved during
  the run (`CI-ERROR-RELEASE-0042`).

Otherwise it pushes the annotated tag `vX.Y.(Z+1)` with the
`PROJECT_AUTOMATION_PAT` secret and prints `cut-tag=pushed`. A tag pushed with
the default `GITHUB_TOKEN` would not start the `v*` workflows, so the PAT is
required. Minor and major bumps are never automated (AG-REL-013).

### 4.5 Hard sequence for a promotion to `master` (AG-REL-013)

1. `master` is stale; the promotion replaces it with the state of
   `current_dev`. Nothing is backported or ported from `master` to
   `current_dev`; a backport or port is a rule violation.
2. The promotion pull request needs fresh green CI, including `validate`
   (AG-REL-011, section 8). Its invalidation triggers are checked directly;
   an invalidated state needs a fresh validation run first.
3. The promotion merge needs its explicit maintainer authorization.
4. Release-tag creation is a separate post-merge action with its own
   authorization.

---

## 5. Setup and update selection

`LANCACHE_IMAGE_CHANNEL` selects a mutable channel. `LANCACHE_IMAGE_TAG` is the
resolved immutable tag that Docker Compose pulls. Setup and update only pull
prebuilt first-party images; they never build the runtime stack, so build
accelerators are not part of the install contract.

| Situation | Behavior |
| --- | --- |
| fresh install | `latest` (SOT `release.install_channel`); `nightly` is offered with a warning that it is pre-stable, shown again on every update |
| release archive | its own `vX.Y.Z` or `vX.Y.Z-rc.N` tag |
| `setup.sh update` | keeps the selected channel and refreshes the resolved `LANCACHE_IMAGE_TAG` |
| migration | adds missing image selector values |

Registry and namespace selectors and their defaults:

```env
LANCACHE_IMAGE_REGISTRY=ghcr.io
LANCACHE_IMAGE_PREFIX=wiki-mod/lancache-ng
LANCACHE_IMAGE_CHANNEL=latest
LANCACHE_IMAGE_TAG=sha-<full-sha>
```

A mutable channel resolves per image to
`ghcr.io/wiki-mod/lancache-ng/<image>:<channel>`. For every
`LANCACHE_IMAGE_REF_*` image of `deploy/prod/docker-compose.yml`, `setup.sh`:

1. reads the channel digest twice while the channel's promote lock is free;
2. accepts only two equal reads;
3. writes `LANCACHE_IMAGE_REF_<NAME>=<image>@<digest>`.

Docker Compose therefore pulls digests, never a mutable tag, and an install
never mixes two stacks while a promotion runs. A held lock or two different
reads retry after `release.install_lock_poll_seconds` (10), at most
`release.install_lock_tries` (30) times.

---

## 6. Provenance, SBOM and VEX

A release publishes the evidence below and claims no evidence the pipeline does
not produce.

| Evidence | Produced by |
| --- | --- |
| Provenance attestation per first-party image digest | `release-provenance` (`actions/attest`) |
| CycloneDX SBOM per image, asset `<service>.cdx.json` | `release-sbom` (`ci.sh release-sbom-stack`), Trivy against the digest |
| OpenVEX document, asset `vex.openvex.json` | `release-vex` (`ci.sh release-vex`) from the tag's own `.trivyignore.yaml` |

A release re-run never replaces an attached asset: an asset already attached
has to equal the one derived now, otherwise the job fails; a missing asset is
uploaded and read back.

### 6.1 Verifying provenance

The attestation binds the image digest to the workflow run (repository,
workflow file, commit) that built it. Resolve the tag to its digest, then
verify:

```bash
digest=$(docker inspect --format='{{index .RepoDigests 0}}' \
  ghcr.io/wiki-mod/lancache-ng/proxy:sha-<full-sha>)
gh attestation verify "oci://${digest}" --owner wiki-mod
```

Repeat for every first-party image. If verification reports no matching
attestation, or a builder identity outside `wiki-mod/lancache-ng`, treat the
image as unverified and do not deploy it.

### 6.2 Vulnerability disposition (VEX)

Accepted findings live in the repository-root `.trivyignore.yaml`. `ci.sh`
(`_ci_generate_vex`) turns each entry into one OpenVEX v0.2.0 statement:

| Entry | Statement |
| --- | --- |
| no `status` | `affected` with an `action_statement` carrying the acceptance rationale (accepted, tracked risk) |
| `status: not_affected` | `not_affected` with a `justification` (default `vulnerable_code_not_present`) and an `impact_statement` |

The reader parses the file with `yq` and accepts a YAML mapping whose entries
use only the keys `id`, `statement`, `status`, `justification` and `paths`,
with string values and `paths` as a list of strings. Any other key, status or
shape fails closed (`CI-ERROR-RELEASE-0035`).

`vex.openvex.json` is not committed. It is derived entirely from
`.trivyignore.yaml` and generated at release time. The `ci.bats` test
`vex_drift` (off by default) runs the generator on the checked-out file and requires one statement per entry.

---

## 7. Rollback and retention

Roll back with an immutable `sha-<full-sha>` or `vX.Y.Z` tag. Backups record
the image revisions before an update.

Retention is decided by reachability, not by a count budget. `ci.sh gc` decides
it; `gc.yml` runs it on schedule (cron `43 */3 * * *`; GitHub may start a
scheduled run hours later) and on `workflow_dispatch`, with `--apply`. The
scheduled run uses the `ci.sh` of `master`. The policy values are the SOT
`release.retention` keys. `gc.yml` also runs `gc-refs --apply` (green refs of
closed pull requests, ended locks, dead marks), also after a failed `gc` step,
and `check orphaned-branches`. `gc` may delete for `CI_GC_DELETE_MINUTES`,
counted from its start.

### 7.1 Protected roots

| Root | Reason |
| --- | --- |
| every acceptance-ledger record, in any state (git ref `CI_LEDGER_REF`) | a pending record is not garbage |
| every mutable channel of every build target | a channel protects the digest it points at now |
| the release tags of the newest `release.retention.keep_release_lines` release lines, plus `migration_releases` | released digests are not garbage |
| the release candidate tags (`release.tag_prerelease`) of those lines and of any newer line | an active release candidate is pinned for testing |
| every version with a commit tag (`release.tag_commit`, `sha-<full-sha>`) | commit tags are durable rollback points |
| the layer-cache tags of every build target and platform | the cache is live; a superseded cache version gets the grace verdict |
| the pair images named by the mark `CI_GREEN_REF/pr-<n>-images` of a pull request | a pull request writes no ledger record, but its runs use these images |
| the index children of all of these | removing children orphans platform images |

The plan of a pull request run writes `pr-<n>-images` with every pair id
before it probes the registry; a new head replaces it. `gc-refs` deletes the
mark when the pull request is closed. A fork pull request cannot write refs;
its images have the grace window only.

A failed read of any root is UNKNOWN: the run stops and deletes nothing. An
empty root set, an absent ledger ref and a ledger record without service or
digest also stop the run. A package listing answered with 404 while a channel
tag of that package resolves stops the run: the delete token lacks access.
`gc-refs` deletes a mark of the old pair-wide name; a mark name of no known
format stops it.

### 7.2 Verdict and deletion

Candidates are the GHCR versions of the SOT build targets only. Each gets one
verdict:

| Verdict | When |
| --- | --- |
| KEEP | the digest is a protected root |
| KEEP | it is a `sha256-<subject>` referrer (attestation, SBOM) of a protected root |
| KEEP | it is younger than `release.retention.unaggregated_grace_minutes` |
| DELETE | otherwise |

A candidate that cannot be classified stops the run. Without `--apply`, the
run only prints verdicts. With `--apply` it deletes only when
`release.retention.deletion_policy` is `manual-or-approved-automation-only` and
GHCR authentication is present (`gc.yml` passes `GHCR_PACKAGE_DELETE_PAT`).
Right before each delete, after the pause between deletes, GC reads the
`pr-<n>-images` marks again, adds the images of a changed mark to the roots
and classifies the candidate again; a candidate that is referenced now is kept
and logged.

---

## 8. Validation layers

A release candidate is validated on two layers:

| Layer | Content |
| --- | --- |
| **CI** | the automated gates of the five workflows (Part A, section 9). Every workflow job only calls `.github/scripts/ci.sh`; gates, error codes and raw output live there. |
| **Stack** | the running product. `ci.sh validate` starts the `deploy/prod` stack in an isolated /27 network on the runner host and runs the live probes named in section 9. Part B (section 10) covers the scenarios that need a real Linux host on a real LAN. |

Neither layer replaces the other. A green CI run does not prove the live stack,
and a working live stack does not prove that the gates catch a regression. A
check counts only if it can fail: every gate has a case that passes and a case
that fails (AG-INT-002).

Rules that refer to this document: AG-VAL-027 (a runtime service is part of
the running-stack validation), AG-VAL-029 (a confirmed bug, CI failure or
infrastructure incident gets its root cause fixed; existing coverage is reused,
a new check needs a shown gap and its authorization, and a class without
practical automation is listed in section 11 with reason and manual
validation), AG-VAL-033 (a runtime behavior change updates its scenario) and
AG-REL-011 (release readiness never rests on a stale or invalidated record).

Release readiness rests on the CI run of the exact commit: `result-gate`
passed and the `validate` job started the stack and passed its probes. There is
no hand-written validation record; a run on another commit does not count.

---

## 9. Part A: CI gates

### 9.1 Where the gates run

| Workflow | Jobs | Trigger |
| --- | --- | --- |
| `ci.yml` | `plan`, `build`, `cargo-audit`, `test`, `aggregate`, `assemble`, `validate`, `promote`, `close-linked-issues`, `release-draft`, `ci-bats`, `checks`, `pr-admin`, `result` | pull request, push to `current_dev` and `master`, new issue, dispatch |
| `nightly.yml` | `platform`, `plan`, `build`, `aggregate`, `assemble`, `validate`, `cargo-audit`, `nightly`, `channel-check`, `scan`, `report` | schedule, dispatch |
| `release.yml` | `resolve-build-tools`, `plan`, `validate`, `promote`, `release`, `release-provenance`, `release-sbom`, `cut-release-tag`, `publish-draft`, `promote-build-tools` | `v*` tag, dispatch |
| `gc.yml` | `platform`, `gc`, `orphaned-branches` | schedule, dispatch |
| `codeql.yml` | `impact`, `analyze` | pull request, push, schedule, dispatch |

- `ci.sh result-gate` judges the `result` job: every phase of the SOT
  `ci_result_gate.required` list has to have run and succeeded.
- The `checks` job runs `ci.sh checks-plan`, which selects the guards whose
  input globs (SOT `ci_check_inputs`) changed, and then `ci.sh check all`.
  `ci.sh check <name>` runs one guard; the guard list is the `CI_CHECKS` table
  in `ci.sh`. A guard that `check all` does not run prints `<name>=NOT-RUN`
  with its reason.
- `nightly.yml` checks out `release.channels.nightly.source_ref` once in
  `platform`; later jobs pin that commit (`channel-checkout nightly <commit>`).
  Tags, labels, diffs, promotion and release key on the checked-out commit
  (`_ci_head_commit`).
- The `channel-check` job runs once per mutable channel of SOT
  `release.channels`. `channel-check` pulls the channel by its tag and starts
  the stack; a lost channel image fails before a user pulls. Nothing is
  rebuilt. `channel-report` files or closes the issue of that channel alone
  (label `channel-check-<channel>`). A dispatch with `channel` checks only that
  channel; `only-channel-check` skips `plan` and `cargo-audit`.
- The `scan` job of `nightly.yml` runs `scan-stack` and `scan-channel`, so an
  image that no build rebuilds is still scanned again.

### 9.2 Standing checks per subsystem

| Subsystem | Gate | Fails when |
| --- | --- | --- |
| DNS | `ci.sh validate` (`_ci_validate_dns`: a real `dig` for the first `dns_test_domains` entry on the HTTP and the HTTPS port, retried for `CI_VALIDATE_DNS_WAIT` tries) | a port gives no answer or an address that is neither `IP_HTTP` nor `IP_HTTPS` of the stack, for example the public CDN address. Which side answers which address is the manual split-routing test (11.2) |
| Proxy cache | `ci.sh validate` (`_ci_validate_proxy`: a real MISS, then a HIT) | the second request is not a HIT |
| Stack bring-up | `ci.sh validate` waits for every service it starts and ships state and logs of a failing one; `ci.bats` tests `compose_config` and `compose_healthchecks` | a service is unhealthy or restarting, a compose file does not render, or a service has no healthcheck |
| `setup.sh` | `ci.bats` tests `prebuilt_prod` and `image_channel_resolution` | a test reports a finding |
| Images and supply chain | `scan-stack` scans the published digest; `check mutable-refs`; `check cargo-audit` | a reference is mutable, or a dependency is vulnerable or yanked |
| Channels and release | `promote-ref` supersede check | a moved branch tip is promoted |
| Rust services | `test-stack` runs `cargo fmt --check`, `cargo clippy -- -D warnings` and `cargo test` per crate only when enabled; off by default (AG-VAL-008); `cargo check` is a manual developer step | a Rust check fails when enabled |
| Repository guards | `ci.sh check all` (guards of the diff, repo and, with `PR_NUMBER` set, pull request scope) | a guard reports a finding |

`ci.sh validate` starts every `deploy/prod` service that does not use host
networking. `dhcp` runs with `network_mode: host`, cannot be isolated in the
/27 network and is left out of the stack start (`CI-INFO-VALIDATE-0055`).

---

## 10. Part B: live stack scenarios

End-to-end scenarios against the running stack on a real Linux Docker host on a
real LAN. `ci.sh validate` covers the probes of section 9; the scenarios below
cover what it does not reach. Project tooling runs in the matching
`build-tools` environment (AG-VAL-016); product checks run against the stack
itself. `ping`, `ss` or an open port alone never prove DNS or proxy health
(AG-VAL-013, AG-VAL-014).

### 10.1 Bring-up

1. Use a real `setup.sh install`, not a direct `docker compose up`. `setup.sh`
   installs the checkout's `deploy/prod` (AG-KD-008). `docker compose up` exits
   0 even when a container later crash-loops, so check `docker compose ps` and
   `docker inspect --format='{{.State.Health.Status}}' <container>` per
   container.
2. On a Linux host with Docker, Compose v2 and `expect`, derive the current
   prompt sequence with `bash setup.sh list-prompts <answers-file>` (no root or
   Docker required). Without a detected LAN address the server-IP prompt has no
   default, so the answers file names it; `list-prompts` fails instead of
   looping when a prompt rejects its answer.
3. Feed that sequence through `expect` to run `bash setup.sh install`; without a
   command `setup.sh` only prints its usage. A real install needs root. Set
   `LANCACHE_IMAGE_CHANNEL` and `LANCACHE_IMAGE_TAG` only as a per-command
   environment prefix on this one invocation, never exported process-wide.
4. Expect `Stack started`; `Failed to pull the images` is the
   documented failure. The last lines name the token a secondary registers
   with, the one in `.env`, and commands of `current/setup.sh`.
5. Check that all five containers (`services`, `proxy`, `dns`, `dhcp`, `ui`)
   are healthy.

Further requirements:

- `deploy/prod/docker-compose.yml` is the one deployment profile. It references
  images by `image:`, not `build:`. `services`, `proxy`, `dhcp` and `ui` take
  the compose profile `primary`; `dns` takes none. `setup.sh` passes the role
  on every compose run: a primary starts all five services, a secondary only
  `dns`.
- A channel tag can point at an older commit than the one under test. Pin
  `sha-<full-sha>` through `LANCACHE_IMAGE_TAG`. The
  `org.opencontainers.image.revision` label names the commit whose CI run built
  the content; an image reused for unchanged content keeps that commit.
- Tear down after the full pass with
  `docker compose -f deploy/prod/docker-compose.yml down -v`; section 10.9
  checks the result.

### 10.2 DNS resolution in both modes

| Mode | DNS address | Proxy address | Pass |
| --- | --- | --- | --- |
| HTTP | `IP_HTTP` | `IP_HTTP` | the CDN name resolves to the proxy; TLS to port 443 is passthrough: the presented certificate is the real CDN's, not the project CA |
| HTTPS (MITM) | `IP_HTTPS` | `IP_HTTPS` | the CDN name resolves to the proxy; the presented certificate is signed by the project CA |

- Split routing (manual release test; CI has no check, see 11.2). On a stack
  with HTTPS on and an own `IP_HTTPS` (a LAN address, not loopback), ask the
  same cache domain on both ports of the `dns` container, HTTP first, then
  HTTPS, then once more in the other order after `rec_control wipe-cache`:
  `dig +short -p 53 @<dns> <cdn domain>` and
  `dig +short -p <DNS_HTTPS_PORT> @<dns> <cdn domain>`. Pass: port 53 answers
  `IP_HTTP` and the HTTPS port answers `IP_HTTPS` in both orders; with HTTPS
  off both answer `IP_HTTP`.
- Query with `dig @<address> <cdn domain>`. Check TLS with
  `openssl s_client -connect <proxy>:443 -servername <cdn domain>`; in HTTPS
  mode add `-CAfile <ca.crt>`.
- Port 443 is what a client connects to. `deploy/prod` publishes the HTTP-mode
  port 443 to the container passthrough port (SOT `NGINX_PASSTHROUGH_PORT`).
- The CA is in the directory the proxy mounts at `/etc/nginx/ssl/ca`; for
  `deploy/prod` that is `$CA_DIR/ca.crt`. A wrong path fails with a misleading
  error that looks like broken interception.
- Not every domain of `services/dns/cdn-domains.txt` resolves publicly from
  every network. If a domain gives no answer from a public resolver either,
  pick another entry before concluding that DNS or the proxy is broken.
- Wildcard scope (AG-OP-015): the proxy half is in CI. The DNS half is live
  only: pick a wildcard-only entry (`.example.com`) from
  `services/dns/cdn-domains.txt` or a scratch entry and query the wildcard's
  bare root, a subdomain and an unrelated domain. Pass: only the subdomain
  resolves to the proxy, unless the bare root is listed on its own.
- Upstream DNS (`DNS_UPSTREAM_SERVERS`, `DNS_UPSTREAM_ZONES`,
  `DNS_UPSTREAM_UNSIGNED_ZONES`) is set by `setup.sh install` or
  `./setup.sh configure-upstream-dns`:

  | Case | Input | Pass |
  | --- | --- | --- |
  | none | `DNS_UPSTREAM_SERVERS` empty | a public name resolves from the root servers |
  | change | `configure-upstream-dns` with a LAN resolver for zone `.` | the three keys are in the local env file, `dns` is recreated, the liveness check (`dns_upstream_is_live`) succeeds and a private name of that resolver answers; `.env` gets no `DNS_LOCAL_REVERSE_ZONES` line when the answer to that question is the default |
  | DNSSEC kept | as change, private zone unsigned, `DNS_UPSTREAM_UNSIGNED_ZONES` empty | the private name gives `SERVFAIL`; `dnssec-failed.org` gives `SERVFAIL` |
  | unsigned zone | as before, `DNS_UPSTREAM_UNSIGNED_ZONES=<private zone>` | the private name answers; `dnssec-failed.org` still gives `SERVFAIL` |
  | loop | `127.0.0.1` or `IP_HTTP` | the entry is rejected, no upstream resolver is used and public names resolve as in none |
  | no address | `not-an-ip` | the entry is rejected, as in none |
  | bad unsigned zone | `DNS_UPSTREAM_UNSIGNED_ZONES=.` | the entry is rejected, as in none |
  | dead resolver | `configure-upstream-dns` with an address that runs no DNS | `setup.sh` reports the failed check and restores the three earlier values |

- Root zone copy (`ROOT_ZONE_MIRROR`, `ROOT_ZONE_MIRROR_URL`,
  `ROOT_ZONE_MIRROR_REFRESH`, `ROOT_ZONE_MIRROR_RETRY`): every recursor loads
  the root zone into its cache from `ROOT_ZONE_MIRROR_URL` (`zoneToCache`) unless
  `.` goes to an upstream resolver:

  | Case | Input | Pass |
  | --- | --- | --- |
  | loaded | start the stack | the recursor of the primary and of each secondary logs a successful root zone load with valid DNSSEC and ZONEMD |
  | effect | the same name lookups with and without the copy | fewer queries to root servers and the response times for names under uncached TLDs are recorded |
  | LAN names | `dig +adflag` for names under own endings while the copy is active | NOERROR, never NXDOMAIN from the root zone's denial |
  | upstream | upstream resolver for zone `.` | no copy is loaded; names go to the upstream |

- LAN domains (`DHCP_DOMAIN`, `DNS_EXTRA_LAN_DOMAINS`), Admin UI DNS page,
  Primary DNS tab:

  | Case | Input | Pass |
  | --- | --- | --- |
  | add | add `lab.lan`, add record `pve1` A `192.0.2.11` in it | `dig @<address> pve1.lab.lan` answers `192.0.2.11`; the zone `lab.lan.` exists in PowerDNS (`GET /api/v1/servers/localhost/zones`) |
  | upstream refused | `configure-upstream-dns` with zone `lab.lan` | the zone is rejected as answered by LanCache-NG |
  | remove locked | remove `lab.lan` while `pve1` exists, and once more with `config set DNS_EXTRA_LAN_DOMAINS=` without it | both are refused with the record count; the zone stays |
  | remove | remove `pve1`, then `lab.lan` | the zone is gone from PowerDNS; `dig pve1.lab.lan` no longer answers locally |
  | remove in use | give a Kea subnet the domain `lab.lan`, then remove `lab.lan` on the DNS page, and once more with `config set DNS_EXTRA_LAN_DOMAINS=` without it | both are refused and name the subnet; the zone stays |
  | swap | make `lab.lan` the main domain | `DHCP_DOMAIN=lab.lan`, the old main is in `DNS_EXTRA_LAN_DOMAINS`, both zones keep their records |
  | rename | set `DHCP_DOMAIN` to a new name while the main zone holds only the rows the stack writes (ns1), then once more with a record `pc1` in it | the first save passes, the old main zone is deleted and the DNS page lists no ns1 row as a record; Kea subnets of the old main domain move to the new one; the second save is refused with the record count |
  | DDNS | Kea subnet with domain `lab.lan`, DDNS on, a client takes a lease | the client name appears in `lab.lan`, not in the main domain |
  | legacy zone | start the ui on a PowerDNS database that holds `local.<domain>` with one record | the record is in `<domain>` under the same name, `local.<domain>` is deleted, both snapshots exist; a second start changes nothing |
  | PTR | add an A record with "PTR" ticked, then delete the A record | the PTR appears in its reverse zone and disappears with the A record; a PTR that names another host stays; an address outside every reverse zone shows a message; a second name on the same address does not silently replace the PTR |
  | PTR afterwards | add three A records without "PTR", then add one PTR with the button in the LAN record table and the others with "add all" on the PTR tab | `dig -x` answers the name for all three |
  | own ending | add `buero.local` (an ending the Public Suffix List does not know) | the zones `local.` and `buero.local.` exist and are signed; `local.` holds NS and the current DS of `buero.local.`; `dig +dnssec @<address> buero.local SOA` answers with the AD flag; a missing name in it answers NXDOMAIN with the AD flag |
  | Internet ending | add `intern.de` | no zone `de.` is created; the LAN domain list tags `intern.de` as an Internet ending; its names answer without the AD flag |
  | special name | add `x.localhost` or `router.invalid` | the Admin UI refuses with a message; no zone is created |
  | last below an ending | remove the last LAN domain below `.test` | its zone and the zone `test.` are removed; the other top zones and their anchors stay |
  | child below a LAN domain | with `buero.local` and `team.buero.local`, remove `team.buero.local` | `buero.local` no longer holds NS or DS of `team.buero.local`; `dig +dnssec @<address> x.team.buero.local A` answers NXDOMAIN with the AD flag |
  | stack types | put `NS` into `DNS_LAN_RECORD_TYPES`, then add an NS record in a LAN domain | the record type list does not offer NS; the Admin UI, REST and CLI refuse the record |
  | dns down at start | stop the `dns` container, restart the `ui`, then start `dns` | while `dns` is down the recursor config holds an NTA for every own zone and ending; after `dns` is up again the anchors return without a further change and names under own endings answer with the AD flag |

  The secondary side of these cases is in section 10.5.

### 10.3 DHCP in all three modes

The `dhcp` container runs Kea or dnsmasq, one mode at a time (`DHCP_MODE`), on
the host network. The wire-level checks need a real LAN.

| Mode | Pass |
| --- | --- |
| Probe | the Admin UI DHCP page (`POST /dhcp/check`) shows `conflict` (other DHCP servers that offered) and `client` (whether the exchange completed); no answer within the wait time shows `unavailable` |
| Kea | a LAN client completes DISCOVER, OFFER, REQUEST, ACK; the address lies in the pool; the client receives the configured DNS and NTP options (AG-OP-014); a static reservation added through the Admin UI applies to the next lease of that MAC; the Admin UI rollback (`/dhcp/kea-rollback`) restores the earlier snapshot |
| dnsmasq ProxyDHCP | a PXE client receives the boot filename and next-server options; a non-PXE client receives none |
| dnsmasq relay | between two segments, the client's lease comes from the client subnet's pool through the relay's `giaddr`, not from a same-subnet fallback |
| One mode at a time | `DHCP_MODE` selects exactly one rendered dnsmasq or Kea config; inspect the rendered config inside the running container, not only the variable |
| Sub-mode switch | switching `dnsmasq-proxy` and `dnsmasq-relay` on the Admin UI `/dhcp/mode` form makes dnsmasq run with the new sub-mode while the container keeps running |
| Empty anchor | with `DHCP_SUBNET_START` or `DHCP_RELAY_LOCAL_ADDR` empty (a blank answer in `setup.sh`, or a mode switch in the Admin UI), the rendered `dhcp-range=<IP_HTTP>,proxy` or `dhcp-relay=<IP_HTTP>,<UPSTREAM_DHCP_IP>` uses the server address, and the next `setup.sh update` completes |

CI covers the Kea snapshot and rollback against Kea's running config; the
lease effect is live only.

### 10.4 Cache hit and miss

- Request a real CDN file through the proxy twice. The second response is a
  cache HIT (`$upstream_cache_status` in the nginx access log, or an
  `X-Cache-Status` header when configured) with bytes identical to the miss.
- The cache key ignores query-string signatures (AG-OP-001): the same path with
  two different query strings is served from one entry (the second request is a
  HIT).
- In HTTP mode only HTTP is cached. HTTP-mode HTTPS is a blind passthrough
  (`ssl_preread` reads the SNI without terminating TLS), so nginx cannot cache
  it or add `X-Cache-Status`; do not attempt a HIT/MISS proof there.
- In HTTPS (MITM) mode intercepted HTTPS is cached. The cache is shared across
  all three reachable paths (HTTP in HTTP mode, HTTP and HTTPS in MITM mode)
  because the key is `$host$uri`.

Hurdles:

| Hurdle | Pass | Fail |
| --- | --- | --- |
| An HTTP-only origin works (nginx fetches with the client's scheme) | a file from a host without port 443, requested twice through port 80: both `200`, the second a HIT, bytes identical | any `502`, or `proxy_pass` fixed to `https://`; negative probe: set the scheme back to `https://` on a scratch stack and confirm the step fails |
| An origin error is never cached | after a request that fails at the origin, the next request for the same URL reaches the origin again | a HIT on a `5xx` (only `404` may be held, see `proxy_cache_valid`) |
| A changed origin file is fetched again | with `CACHE_FRESH_HOURS=1` on a scratch stack, a file requested again after more than one hour is `REVALIDATED` (`304` at the origin) when unchanged and `EXPIRED` with the new bytes when changed; a Steam chunk from another edge is `REVALIDATED`, not downloaded again | a `HIT` with the old bytes after the fresh hours, or a full download of an unchanged file that has an `ETag` |
| The proxy serves stored files when the Internet is down | on a scratch stack in mode `auto`, cache a file, wait past `CACHE_FRESH_HOURS` (or run `check-cache-header` with its URL), then cut the uplink: after `CACHE_OFFLINE_AFTER` watchdog rounds the dashboard shows the offline alarm, the file comes at once as `STALE` and a never cached file fails at once; restore the uplink: the alarm goes and the next request is `REVALIDATED`; modes `online` and `offline` on the Dashboard override the probe | a request that waits for a timeout while offline, no switch back, or a switch in mode `online` |
| A file cached under a longer freshness is checked again | on a scratch stack, cache a file, raise its stored freshness beyond `CACHE_FRESH_HOURS`, run `lancache-ng watchdog check-cache-header` (or the button on the General page of the Admin UI): the step counts the file, its file time stays, and the next request is `REVALIDATED`; a second run counts 0; with a URL only that URL's files are counted | the next request is a `HIT` without asking the origin, a changed file time, or a counted file outside the given URL |
| The upstream resolver answers | after a download run the proxy log has no resolver failure; the default list is IPv4 only (`NGINX_UPSTREAM_RESOLVER`, `ipv6=off`) | a resolver address the host cannot reach turns every uncached lookup into a timeout |
| The Admin UI shows the cache size | after the cached download the Dashboard cache storage is greater than 0 GB | `0.0 GB` with a non-empty cache |

### 10.5 Secondary DNS

CI covers the Admin UI to PowerDNS API write path and the register answer.
With a real primary and at least one real secondary on another host
(`setup.sh secondary`), on a real LAN:

| Case | Input | Pass |
| --- | --- | --- |
| set up | `setup.sh secondary` against the primary | the secondary registers, holds every zone of the primary as a slave zone with `AXFR-MASTER-TSIG`, and its recursor answers every LAN name. Without a terminal and with `LANCACHE_IMAGE_TAG=nightly` alone it runs the nightly channel |
| transfer | NOTIFY from the primary; an AXFR without TSIG | the TSIG-signed AXFR runs; the unsigned AXFR is refused |
| records | add, change and delete an A, AAAA, CNAME, MX, TXT and PTR record on the primary | the secondary's PowerDNS shows the new state within seconds; its recursor, with and without `IP_HTTPS`, answers it at the latest when the cached answer expires: after the record TTL (`DNS_RECORD_TTL`, raised to at least `RECURSOR_MINIMUM_TTL_OVERRIDE`), for a name that did not exist before after `RECURSOR_MAX_NEGATIVE_TTL` |
| zone set | add and remove a LAN domain and a reverse zone on the primary | the secondary holds exactly the primary's zones; its recursor answers the new names and no longer the removed ones |
| secondary down | stop the secondary, change zones and records on the primary, start it | zones, records and recursor answers match the primary again |
| primary down | stop the primary, restart the secondary | the secondary keeps answering every LAN name and deletes no zone |
| both modes | a secondary with and without `IP_HTTPS` | a zone change does not restart the dns container (`StartedAt`, `RestartCount`); with `IP_HTTPS` both DNS IPs answer new names |
| TSIG rotation | rotate the TSIG key in the Admin UI and run the secondary step that the README section "Secondary DNS" names | transfers to every secondary continue |
| address change | change a secondary's address in the Admin UI | its health is checked at the new address |
| removal | remove a secondary in the Admin UI | it no longer appears on the dashboard; the others keep working |
| monitoring | two secondaries on other hosts; delete one zone on the first, stop the second, keep a zone on the first that the primary removed | the Admin UI secondary health and the watchdog alarm name the first secondary with the missing and the extra zone, report the second as unreachable, and keep checking the first |
| same-host guard | `setup.sh secondary --name lancache-ng` on a primary host, and on a host with a stopped stack of v0.3 in `/opt/lancache-ng`, started in that directory | the command stops and names the install; the primary keeps running unchanged |
| update | `setup.sh secondary --name <name> --rotate` of a secondary installed from the previous release | the zones are kept; a second run changes nothing |
| update from 0.3.x | a secondary of v0.3.x (bound to its primary over NATS) after the primary was updated | `setup.sh` leads the operator through the migration; the secondary ends with every zone of the primary |
| own endings | a LAN domain below an own ending (section 10.2, row "own ending") | both DNS IPs of the secondary answer its names with the AD flag, without an NTA for the ending |

### 10.6 Admin UI

| Check | Pass |
| --- | --- |
| Reachability | `curl -u <user>:<pass> http://<ui host>:<port>/` succeeds. Without `UI_AUTH_USER` and `UI_AUTH_PASSWORD` and without `ALLOW_INSECURE_UI=true` the UI fails closed and restart-loops with `Admin-UI authentication is required` (AG-SEC-001); that is expected |
| Container health on the dashboard | stop a monitored container and wait one watchdog round; its entry turns unhealthy (`GET /api/status`) and healthy again after a restart; a stale or missing status renders as stale or unavailable, never as the last known color |
| Cache resize | change `CACHE_MAX_GB` on the Setup page; the ui writes it into `.env`, and the next `lancache-converge.timer` run recreates the proxy, whose environment changed. Pass: `docker exec <proxy container> nginx -T` shows the new `max_size=` on `proxy_cache_path`; an HTTP `200` or `303` from the form is not the proof |
| Self-restart | `POST /api/restart-ui` (restart button) has the watchdog restart the ui container. Pass: `docker inspect --format '{{.State.StartedAt}}' "$(docker compose -f deploy/prod/docker-compose.yml ps -q ui)"` is later, and the page reloads once the ui answers its health route again (checked every `APPLY_HEALTH_POLL_SECONDS`, at most `APPLY_HEALTH_WAIT_SECONDS`); a refused restart shows its error and frees the button |
| One settings file | a change on the Setup page changes only its own line in `.env`; comments and other keys stay. After `setup.sh install` with "Overwrite? y" the wizard answers apply, also after the next update; an old `config/prod/<service>.local.env` is renamed to `<file>.pre-install-<UTC time>` and git lists no new file. `setup.sh update` of an install that still has `lancache-ui-settings.env` moves its values into `.env` (`UI_USER` and `UI_PASSWORD_HASH` as `UI_AUTH_USER` and `UI_AUTH_PASSWORD_HASH`) and keeps a copy as `.merged`; the file stays for a rollback, and a later update merges only lines it changed since |
| Override file | `CACHE_MEM_MB=123` alone in `deploy/prod/.env.local`: `setup.sh compose deploy/prod config` differs from the run without the file in exactly that value; a Setup page save of `CACHE_MEM_MB` is refused and names `.env.local`; `setup.sh update` names the key. Deleting the file gives the first output again. An install of v0.4.0 (only `.env.local`) has `.env` and no `.env.local` after its first `setup.sh` run, with the same `compose config` apart from `LANCACHE_SETTINGS_FILE` |
| Start and stop of a container | the beam bar posts `{"state": "running"}` or `{"state": "stopped"}` to `POST /api/container/{service}`. Pass: a stopped service is listed as stopped by the user, the others stay healthy, Start brings it back; `docker stop` of any of the five containers returns within a few seconds and `docker inspect --format '{{.State.ExitCode}}' <container>` is `130`; `137` means Docker killed `openrc-init` after the grace time |

### 10.7 Watchdog

The watchdog (`mod watchdog` in `services/lancache-ng/src/lancache-ng.rs`) lists every container of the compose project
and reads its Docker health each round (`CHECK_INTERVAL`).

- A container whose health is failing for `RESTART_AFTER` rounds in a row is
  restarted through the Docker API, unless the restart limit is reached; a
  reached limit is a critical finding.
- A service stopped by the user (`SERVICES_STOPPED`) and `dhcp` while
  `DHCP_MODE=off` are not wanted and are never counted.
- Findings go to the alarm file that the Admin UI shows; the watchdog's own
  healthcheck is the freshness of that file
  (`CHECK_INTERVAL` times `RESTART_AFTER`).
- Hang check: run `docker top <container> -o pid`, then `kill -STOP` every
  listed PID from outside the container (root or `sudo`).
  `docker kill --signal=STOP` signals only PID 1 and the programs keep
  serving. `docker pause` marks the container
  unhealthy without running a probe (`FailingStreak` stays 0) and proves no hang
  detection. Pass: a real `FailingStreak` increase from failed probes (not
  only a `Status` flip) and a restart (new `StartedAt`).

### 10.8 Central logging

- One syslog-ng runs inside the `services` container. Every container logs
  through Docker's `syslog` driver (RFC 5424) to the loopback address and
  `LANCACHE_LOG_PORT` of the SOT; files land in
  `${SYSLOG_NG_LOG_DIR}/LanCache-NG-<service>/YYYYMMDD.log`. There is no
  separate syslog container. Pass: real log lines of `proxy`, `dns`, `dhcp` and
  `ui` arrive there.
- Logging is switched per container on the Admin UI `/logs` page: a
  container switched off goes into `SYSLOG_MUTED` (the page lists
  `SYSLOG_PROGRAMS`; all are on by default), and syslog-ng in `services`
  restarts without it. Switch one container off: only its directory stops
  growing; the others keep growing.
- With the proxy switch off the proxy access log gets no new lines, and the
  Admin UI statistics show no new traffic.
- Silent log loss: when logs arrive but no file is written, the watchdog
  reports a finding (`log_writing`). Live check: make the log root unwritable
  for syslog-ng and confirm the finding. Docker creates the log root at the
  first start; syslog-ng runs as root and creates one directory per service.

### 10.9 Resource release

The classic memory-leak question does not apply to Rust. What has to be
checked every release is whether processes, containers, connections and file
descriptors are released when a service is removed, rotated or restarted, not
only that the triggering call returned success.

| What | How | Fail when |
| --- | --- | --- |
| A watchdog-restarted container leaves no orphaned connection of the pre-restart instance | after a restart (section 10.7) run `ss -tnp` (or `netstat -tnp`) for the service's port | a stale `ESTABLISHED` or `CLOSE-WAIT` connection to the pre-restart process persists |
| `docker compose down -v` removes every container and named volume | `docker ps -a --filter "label=com.docker.compose.project=lancache-ng"` and `docker volume ls --filter "label=com.docker.compose.project=lancache-ng"` right after teardown | either command lists anything |
| A recreated proxy (cache resize) leaves no second container | `docker compose -f deploy/prod/docker-compose.yml ps -a proxy` right after the recreate | more than one `proxy` container, or the old `StartedAt` is unchanged |
| No file-descriptor growth over repeated restarts | `docker exec <container> ls /proc/1/fd \| wc -l` before and after several forced restarts | the count grows monotonically instead of returning to a baseline (flag for investigation) |

### 10.10 NTP

`chronyd` runs inside `services` while `NTP_ENABLED` is true (on in the SOT)
and the service is not stopped by the user; `NTP_UPSTREAM_SERVERS` and
`NTP_ALLOWED_CLIENT_CIDRS` configure it. Clock discipline is live only.

- With `NTP_ENABLED=1` (compose grants `services` the `SYS_TIME` capability),
  force a clock skew. Pass: `chronyc tracking` inside `services` returns to a
  `Leap status` of `Normal` with a stratum above 0. On a host that denies
  setting the clock (a nested or LXC host), record what `chronyd` logs.
- Change the upstream list on the Admin UI Setup page while NTP is enabled.
  Pass: `chronyc sources` lists the new servers.

### 10.11 `setup.sh update`

A `setup.sh` that is not the one beside the stack, fetched alone or from another
checkout, hands the command to that one (`hand_to_stack_code`). Only a stack
without a `setup.sh` of its own that can run compose (v0.3) is moved by the code
of its channel, which is cloned first. Check on a host with the previous
release, once with the same channel and once with another one:

- `curl … | sudo bash -s -- update` names the `setup.sh` of the stack, ends with
  exit 0 and keeps the secrets;
- new code whose start fails: the old release runs again, `current`, code and
  timer are as before, only the settings files from before are there, and the
  next `update` with working code ends with exit 0;
- `curl … | sudo LANCACHE_SETUP_GIT_REF=<ref> bash -s -- update`, once with code
  that starts and once with code that does not: exit 0, or the code, `.env` and
  timer from before with a healthy stack;
- `setup.sh install` over the stack, once for the same and once for another
  channel, ended with "Overwrite?" no: `current`, the code of both channels and
  `.env` are unchanged;
- `update` of a v0.4.0 stack with `LANCACHE_IMAGE_TAG=v0.4.0` in its settings:
  exit 1, the message names that key, and the stack of v0.4.0 is healthy with
  the same settings. With the value that the message names, the next `update`
  ends with exit 0. With the tag of a release that has no images instead: exit
  1, and the stack runs the images of v0.4.0 again;
- `curl … | sudo LANCACHE_IMAGE_TAG=v0.4.0 bash -s -- install` on a new host: it
  ends, and the code and the images are those of v0.4.0.

When a release is merged into `master` and its images are not published yet, run
`curl … | sudo bash -s -- install` on a new host: it installs the previous
release with its code, ends, and leaves the checkout on `master`; after the
images are out, `setup.sh update` brings it to the new release. Stop such an
install once with Ctrl-C at a question: `current` and the checkout are as before.

A stack of v0.3 (compose file and `.env` in the install directory itself) moves
into the channel directory by the same steps as a channel switch
(`switch_channel_dir_and_resume`). On top of them `adopt_v03_settings` fits the
copied `.env`, `take_over_v03_data` copies three volumes into their directories
after the old containers are gone, and `retire_v03_stack` removes the old stack
files once the new stack is healthy. Check it on a host installed with the
release v0.3.x, with a password, a LAN record, an own cache domain and HTTPS:

- `curl … | sudo bash -s -- update` ends with exit 0; the old password signs in,
  the record and the own domain resolve, the CA file has the same checksum;
- a used port 123 on the LAN IP makes the start fail: the old stack runs again
  with all its containers, `.env` and compose file are unchanged, the old timer
  is active;
- the same after a TERM while the data is copied;
- after `kill -9` at that point a second `update` ends with exit 0;
- a `.env.local` or a compose override in the old directory stops the update
  before any change.

`setup.sh update` (`cmd_update`, `perform_stack_update_flow`) captures a health
baseline, takes a config backup, pulls the checkout and continues on the pulled
`setup.sh` (`update_repo_and_resume`), migrates `.env`
(`migrate_env_for_update`), pulls the images and applies the update service by
service with health gates (`apply_stack_update_ordered`); a failure rolls the
stack back (`rollback_stack_update`). The flow never runs
`docker compose down -v`, so named volumes and bind mounts stay.

1. Bring a stack up with `setup.sh install` (section 10.1).
2. Record each service's image ID (`docker inspect <image> --format '{{.Id}}'`)
   and `StartedAt`.
3. Run `bash setup.sh update`.
4. Pass: at least one image ID changed (a real pull), `StartedAt` advanced for
   every recreated container, and the contents of the `proxy-cache`, `ui-data`
   and `watchdog-status` volumes are unchanged.
5. Negative control: force a health-gate failure of one non-UI service (section
   10.12) and confirm that `rollback_stack_update` restores the pre-update
   state.

### 10.12 Update health gate

`capture_stack_health_baseline` samples each service's health three times before
the update and records it as healthy only if every sample agrees.
`wait_for_stack_health` fails the gate only for a service that was healthy
before (or has no baseline) and is unhealthy now.

| What | How | Pass |
| --- | --- | --- |
| A service already unhealthy before the update does not roll the update back | bring a stack up with a `docker-compose.override.yml` that makes one service (not `proxy` or `dns`) fail its healthcheck before and after the update; run `setup.sh update` | the update completes with `Proceeding despite service(s) unhealthy before this update started too` |
| A real regression rolls the update back | on a stack with every non-UI service healthy, add an override that makes one healthy service (not `proxy` or `dns`) fail its healthcheck after recreation; run `setup.sh update` | `Service(s) not healthy after this start: <service>` and `rollback_stack_update` restores the backup |

---

## 11. Coverage, scope and verification status

### 11.1 Covered failure classes (durable check exists)

| Failure class | Durable check |
| --- | --- |
| Cache not serving a HIT | `_ci_validate_proxy` |
| A service crash-looping after `docker compose up` exits 0 | the health and stability wait of `ci.sh validate` for every service it starts |
| Live pipe into an early-exit consumer under `pipefail` (exit 141); `$?` read from an `if` | `check shell-guards` |
| Review chronology, stale line references, or a comment, heredoc or YAML text block breaking the What/Why/From contract | `check comments` |
| A bats `[ ] && [ ]` check that cannot fail | `check bats-and-chain` |
| An exit path losing its code, context or raw output | `check exit-evidence` |
| Mutable image or action reference | `check mutable-refs`; `check action-node-versions` |
| Two jobs of one run computing two identities for one target and platform | `_ci_identity_compute` runs only in a planner scope and fails closed beside a given `CI_RUN_IDENTITIES`; every other reader goes through `_ci_identity_for` |

### 11.2 No durable check

- DNS split routing lost (the HTTPS port answers with `IP_HTTP`). The CI check
  was removed on 2026-11-28 (maintainer decision): its loopback addresses made
  it fail whatever the code did. It is a manual release test: section 10.2
  (split routing) and the release list 12.2.
- `ci.bats` tests that are off by default (`<name>_is_enabled=false`; run
  with `ci.sh check ci-bats enable-all` or `enable-<name>`):
  `proxy_nginx_policy`, `proxy_cert_volume`, `dockerfiles`, `logging_matrix`,
  `prod_state_wiring`, `sot_external_images`, `setup_update_safety`,
  `cargo_profile_tuning`, `vex_drift`, `proxy_cache_env_doc_drift`,
  `naming_consistency`, `version_drift`, and against a running stack
  `proxy_stream_map`, `https_mitm`, `https_dispatch_map`, `ui_dns`,
  `dns_rollback`, `kea_rollback`, `secondary_identity`.
- Kea config render or migration drift; dnsmasq directive or template-key
  drift; a torn shared-config write; a missing stream-level client ACL on a
  listener.
- A `.env` migration that is not idempotent, rotates a secret or duplicates a
  key (`migrate_env_for_update`); an update that continues on the old
  `setup.sh` after a pull (`update_repo_and_resume`).
- An image revision label or index tag naming another commit than the built
  tree (`_ci_head_commit`); a scheduled channel run building the default branch
  instead of its source ref (`channel-checkout`).
- A validation environment binding the SOT state root instead of the per-run
  root (`_ci_validation_env`); a rollback leg handing `setup.sh` no per-run
  state root (`_ci_validate_setup_rollback`).
- A Trivy gate reading an unrecorded or stale database
  (`_ci_trivy_db_ensure_fresh`, `_ci_trivy_db_record`); a Trivy ignore entry
  that matches nothing (`scan-channel` and `_ci_trivyignore_stale`; a subset run
  prints `ignore-stale=NOT-RUN`).
- A LAN-only distribution scheduler or distcc hosts reaching a GitHub-hosted
  build (`_ci_set_runtime`); concurrent BuildKit builds on a shared self-hosted
  daemon (AG-CI-017).
- A build-identity tag starting with `sha-` (`_ci_image_tag`); a short
  `sha-` pin accepted as a commit pin (`release.tag_commit`).
- Two readers of the needs object classifying results differently
  (`_ci_needs_pairs`, `_ci_needs_class`); a zombie sccache server read as a live
  one (`_ci_sccache_reap`); a refresh run reusing an image whose apk packages
  the index has newer (`_ci_package_refresh_all`).
- A scan of another image than the published digest (`scan-stack` scans
  `_ci_published_digest`); a case-sensitive repository-name comparison
  (`_ci_repo`); closing keywords read outside the linked-issues section
  (`_ci_pr_section`).
- A Trivy finding, database outage or scan error that no issue reports; an
  image that no build rebuilds that is never scanned again (`scan-channel`); a
  released digest without a provenance attestation (`release-provenance`); a
  report step that does not start because the judged job failed (`report`
  job); a required-check gate that passes a skipped phase without a reason
  (`result-gate`).
- The `setup.sh` DHCP activation preflight (`run_kea_dhcp_activation_preflight`)
  has no CI check.
- A schema row whose min is above its max (`config::Spec::parse`) and a
  cachehamster order for an unknown or running job (`cachehamster::act`) have
  no CI check: a Rust test is new test code and needs maintainer ACK
  (AG-CODE-010). Manual check: set `LANCACHE_RUNTIME_SCHEMA` with swapped
  bounds for one `uint` and one `uint~` row and run `lancache-ng cachehamster
  status` (exit 1, "bound min ... is above max ..."); run `lancache-ng
  cachehamster start <unknown id>` (exit 1, "no job with id ...").
- An accelerator outage that ends a Rust build instead of dropping that layer
  and building on has no CI check: a ci.bats test is new test code and needs
  maintainer ACK (AG-CODE-010). This covers a ccache or distcc outage in the
  middle of the build (`_ci_rust_cargo_build`), a failed start probe of the
  distcc pump, distcc, ccache or its Redis (`_ci_rb_distcc`,
  `_ci_rb_ccache`), an unreachable sccache dist scheduler (`_ci_rb_sccache`)
  and a ccache Redis error after the build compiled. Manual check: stop the
  distcc hosts during a `rust-build`; the log shows `CI-WARN-RUSTBUILD-0013`
  for `ccache` and `distcc`, then `CI-INFO-RUSTBUILD-0009`, and the image is
  built. Start a `rust-build` with the distcc hosts or the ccache Redis down;
  the log shows `CI-WARN-RUSTBUILD-0070`/`0071` or `0072`/`0073` and the
  image is built. A real compile error still ends the build at once with
  `CI-ERROR-RUSTBUILD-0010`; a missing distcc host list or toolchain identity
  still stops it (`CI-ERROR-RUSTBUILD-0021`, `0067`).
- Two writers of the one settings file (`config::save_edits`, the `setup.sh` env
  writers under `with_lock`) and the merge of the old ui settings file:
  section 10.6, row "One settings file", is live only.
- A `setup.sh` run that fails, gets a signal or meets a second run (`on_exit`,
  `roll_back_if_stopped`, `with_lock`), and a restore from a damaged
  archive have no CI check: a ci.bats test is new test code and needs
  maintainer ACK (AG-CODE-010). Manual check: press Ctrl-C while `setup.sh
  update` pulls the images; the old stack runs, `.env` and `current` are as
  before. Press it once `setup.sh update` starts the new services; the new
  state stays, and the convergence timer finishes it within 5 minutes. Press
  it at the same point of an update from v0.3; the v0.3 stack runs again, its
  `.env` and compose file are as before and there is no `current`. Press
  it while `setup.sh update-ip`, `configure-upstream-dns` or `secondary
  --rotate` starts the services; the state from before runs again. Press it
  while `setup.sh reset-sign-in` starts the Admin UI; the sign-in stays off.
  Press it while `setup.sh backup` copies; the stack starts again and no
  archive is left. Press it while `setup.sh restore` stops the stack or copies;
  the stack and the convergence timer stay off, and the messages name both
  start commands. Run that restore again; it ends with exit status 0, starts
  nothing and names both commands again.
  Move `docker-compose.yml` or `.env` of a running stack away and run
  `setup.sh restore`; its containers are removed before the data is written
  back, then the stack starts. Press Ctrl-C while a first `setup.sh secondary`
  registers; the message names the same command. Press it while its container
  starts; the message names the same command with `--rotate`.
  Press it while a first `setup.sh install` pulls the images; no `.env` is
  left, and the next install does not ask "Overwrite?". Update to code of a
  test origin whose `STACK_TOOLS` names a tool that no package holds, and to
  code whose first line starts no shell; each ends with exit status 1, with
  the commit and the settings from before, a healthy stack and the convergence
  timer on.
  Start `setup.sh backup` while an update runs; it ends with
  `/run/lancache-ng.lock is held by: update` and changes nothing; the
  convergence timer stays on, and its tick skips. Switch the
  channel to one whose `dns` image does not start; the old channel's stack runs
  again. Run `setup.sh restore` with a cut-off archive; the stack keeps running.
  Make a program fail that `setup.sh debug` runs early, for example with a
  `dirname` in `PATH` that ends with 7; the last line names the command, the exit
  status and the function, and the exit status is 7. Stop `proxy` from becoming
  healthy and run `setup.sh backup`; the archive is there and the exit status is 1.
  Kill `dns` after a change of a zone, then restore a backup whose PowerDNS
  database has no `-wal` file; `pragma integrity_check` on `pdns.sqlite3` says
  `ok`, and the files from before are in `<PDNS_DIR>.pre-restore-<time>`.
  Run `setup.sh reset-to-last-known-good-config stack` while an update runs; it
  ends with the message about the lock. Set `UI_AUTH_PASSWORD` in `.env.local`
  and run `setup.sh update` twice; the second run does not change
  `UI_AUTH_PASSWORD_HASH`.
- `setup.sh` refusing an optional DHCP key that the render fills when empty
  (`DHCP_SUBNET_START`, `DHCP_RELAY_LOCAL_ADDR` in `migrate_env_for_update`
  and the wizard): section 10.3, row "Empty anchor", is live only. An update
  with `DHCP_MODE=kea` and `DHCP_SUBNET_START=192.0.2.5` empties the key and
  says that it is no address ending in .0. Every other key that holds an address
  for dnsmasq, for example `DHCP_PROXY_ROUTER=x`, is emptied the same way.
- The `setup.sh update` health baseline and regression gate: section 10.12 is
  live only.
- Dockerfile lint (`docker buildx build --call check`) runs in no job; `FROM
  ${VAR}` without a global `ARG`; a bare `!` inside a bats loop body; GNU-only
  constructs in Alpine or BusyBox images (AG-VAL-034); a proxy `slice` with a
  cached 301 or 302.
- Upstream DNS not reaching the recursor, or a wrong value not falling back:
  section 10.2 is live only.
- `check actionlint` has no per-command kill bound; the job timeout from the
  SOT applies. Comment claims drifting from code (`check comments` checks
  structure only) and third-party reviewer output language (AG-CC-004) are
  manual review. GC reachability (`ci.sh gc`): neither its argument guard nor
  its classification has a check.

### 11.3 Live-only scenarios

Covered only by Part B (section 10):

- wire-level DHCP in all three modes, the lease effect of an Admin UI
  reservation and the dnsmasq sub-mode switch (10.3);
- the DNS half of the wildcard scope rule and the upstream DNS change (10.2);
- the secondary DNS cases (10.5);
- the dashboard health card, cache resize, Admin UI self-restart and container
  start and stop (10.6);
- watchdog hang detection and restart (10.7);
- central logging (10.8);
- resource release on removal, rotation and restart (10.9);
- NTP clock discipline (10.10);
- `setup.sh install` and `setup.sh update` on a running stack (10.1, 10.11,
  10.12).

### 11.4 Open verification

Not verified against the code or a live stack:

- the exact log wording and status files of the supervisor-based scenarios (the
  dnsmasq sub-mode switch, the NTP upstream change, the container start and stop
  effect on the supervised programs) in sections 10.3, 10.6 and 10.10;
- the upstream DNS rejection log lines and the rendered recursor configuration
  in section 10.2;
- the dashboard cache-size source and the `FailingStreak` hang check (10.4,
  10.7);
- the rollback of already moved channel tags and the double digest read of
  `setup.sh` (sections 4.1 and 5);
- that a release re-run never replaces an attached asset, and that the SBOM is
  generated in Trivy CycloneDX mode (section 6);
- the `sha256-<subject>` referrer rule, the delete re-classification and the
  `release.retention` behavior beyond the values named (section 7);
- the proxy behavior of section 10.4 (blind passthrough in HTTP mode, shared
  cache key `$host$uri`, the four hurdles);
- the `setup.sh update` flow of sections 10.11 and 10.12;
- the pass criteria of sections 10.8 and 10.9, and of section 10.5 apart
  from set up, zone set and the zone part of secondary down.

Known not met by `current_dev`, each with its owner after PR #2019:

- 10.5 zone set: after a LAN domain is removed, the secondary answers its
  names with SERVFAIL for 3 to 12 s before NXDOMAIN. The primary deletes the
  zone from the secondary's PowerDNS at once; the secondary's dns daemon
  drops the recursor forward only in its next round (`DNS_FOLLOW_SECONDS`).
  Fixed in the monolith management contract: the secondary needs a route
  that drops the forward before the zone goes;
- 10.5 set up without a terminal: `setup.sh secondary` checks that the
  chosen address belongs to the host only when a terminal is attached, so
  a scripted run stops later at the container start with "cannot assign
  requested address". Fixed in the `setup.sh` development contract.

Every other entry left this list with the
commit that fixes it (tracked in PR #2019); the last one, 10.5 zone set and
the zone part of secondary down, with 23596f75: the registration sends the
whole zone list, the watchdog matches a secondary that missed a change in
the first round it answers, and services reads the Public Suffix List.
Checked on 2026-12-04 from the CI images of that commit with a real primary
and secondary. The commit after it makes an unreadable Public Suffix List an
alarm instead of an empty list: checked the same day, the secondary kept
`lan` and its check did not count as failed. The CI images of that commit
showed one more gap: adding a LAN domain took the AD flag from every own zone
on the secondary for about 10 s; fixed in the commit after it, checked the
same day.

### 11.5 Failure classes from the release run

The scenario (Part B or 12.1) is the recurrence check. One row per
failure class.

| Failure class | Scenario | Fix |
| --- | --- | --- |
| `DHCP_PROXY_INTERFACE` without schema row: Kea opens no socket | 10.3 | `dd8aa722` |
| a container stop waits the full grace time and ends in SIGKILL (`openrc-init` may not halt) | 10.6 | `2c3927f6` |
| secondary TSIG set as API metadata: PowerDNS refuses, no transfer | 10.5 | `9365bd5f` |
| empty `DHCP_DNS_SERVERS`: empty DNS option to clients | 10.3 | `df805036` |
| zone transfer and NOTIFY on port 53 instead of the pdns port | 10.5 | `14948d8d` |
| new `pdns.conf` without pdns restart | 10.5 | `edfdef9f` |
| unanswering upstream DNS server stays active | 10.2 | `805fb763` |
| unrequested container stop shown gray, not red | 10.6 | `27dbfaec` |
| `log_writing` counter without `dst.file` rows is always 0 | 10.8 | `49f15bd7` |
| `DHCP_PROXY_PXE_*` missing in the ui environment: no PXE offer | 10.3 | `3a6be729` |
| dnsmasq sub-mode switch restarts the dhcp container | 10.3 | `4aafe168` |
| file check set without PR labels: changelog rule always fails | 12.1 | `cc5748c8` |
| PR into master reads build-tools `latest`: plan fails | 12.1 | `da958b3d` |
| proxy fails with HTTPS off: unknown `$lancache_client_allowed` variable | 10.1 | `cbe44ace` |
| a PTR is not kept in step with its A record | 10.2 | `ae4c8a75` |
| recursors load no root zone copy | 10.2 | `76beade8` |
| local reverse zones decided by the dead `DNS_SERVE_RFC1918` key | 10.2 | `f179e215` |
| a record reaches a secondary only after the pdns xfr cycle, not within seconds | 10.5 | `b339f172` |
| the zone table and the status line disagree on a secondary ahead | 10.6 | `0c5fed00` |
| the watchdog checks one unset URL, not the registered secondaries | 10.5 | `12e27473` |
| `https.conf` and the dispatch file linger after HTTPS is turned off | 10.4 | `5a4b7397` |
| a reverse name matched a private reverse zone by text end (`110.x` into `10.in-addr.arpa.`) | 10.2 | `61955810` |
| a missing PTR of an existing A record could only be typed in by hand | 10.2 | `a9c195e3` |

---

## 12. Release checklist

Tick every item for the commit under test. An item without evidence is not
ticked.

### 12.1 Before the release

- [ ] The release candidate commit is the tip of the release source branch.
- [ ] CI is green on the commit: `result-gate` passed, `ci.sh check all` has no
  finding, `validate` passed, `scan` reports no unreported finding.
- [ ] Every image of the package set exists for the commit as
  `sha-<full-sha>`, for every platform of `build_matrix.platforms`.
- [ ] Section 4.5 is followed: nothing backported or ported from `master`,
  promotion pull request has fresh green CI, the maintainer authorization of
  the promotion merge is recorded.
- [ ] The documentation matches the resulting behavior (AG-DOC-001), including
  this document and `AGENTS.md` references to it.

### 12.2 Part B pass (live stack on a real LAN)

- [ ] 10.1 Bring-up: `Stack started`, five healthy containers.
- [ ] 10.2 DNS in both modes, split routing (HTTP port answers `IP_HTTP`,
  HTTPS port `IP_HTTPS`, both orders), wildcard scope, upstream DNS cases,
  LAN domains and PTR.
- [ ] 10.3 DHCP in all three modes and the probe.
- [ ] 10.4 Cache: HIT in HTTP and MITM HTTPS, query-string key, the four
  hurdles.
- [ ] 10.5 Secondary DNS: every case, including secondary down, primary down,
  the same-host guard and the update of a secondary.
- [ ] 10.6 Admin UI: reachability, health card, cache resize, self-restart,
  container stop and start.
- [ ] 10.7 Watchdog: restart after `RESTART_AFTER` failing rounds, hang check.
- [ ] 10.8 Central logging: all four services arrive, per-service switch.
- [ ] 10.9 Resource release: no orphan connection, no leftover container or
  volume, one proxy container, stable file descriptors.
- [ ] 10.10 NTP clock discipline.
- [ ] 10.11 and 10.12 `setup.sh update` and the update health gate, including
  the negative control.

### 12.3 Release

- [ ] The release tag is created after the promotion merge, with its own
  maintainer authorization (AG-REL-013), by publishing the draft release
  (section 4.3).
- [ ] The release tag matches `vX.Y.Z` or `vX.Y.Z-rc.N`; a release candidate
  creates a prerelease and does not move `latest`.
- [ ] `promote-ref` moved the channels.
- [ ] The GitHub release exists with the SBOM assets (`<service>.cdx.json` per
  image) and `vex.openvex.json`.
- [ ] `gh attestation verify "oci://<digest>" --owner wiki-mod` succeeds for
  every first-party image digest of the release.
- [ ] The `channel-check` job of `nightly.yml` passed for `latest` and
  `nightly` (section 9.1).

---

## Appendix: commands

| Command | Proves |
| --- | --- |
| `bash .github/scripts/ci.sh validate` | the running-stack validation for the accepted stack candidate, inside the `build-tools` container (AG-VAL-016) |
| `bash .github/scripts/ci.sh check all`, `check <name>` | the guards of the diff, repository and (with `PR_NUMBER`) pull request scope, or one named guard |
| `bats .github/scripts/ci.bats` in the `build-tools` image | the regression suite |
| `gh attestation verify "oci://<digest>" --owner wiki-mod` | provenance of one image digest |
| Admin UI DHCP page (`POST /dhcp/check`) | the DHCP conflict and client probe |

## Howto audit this file

The audit procedure of this file is `docs/policy/howto-audit-documentation.md`.
