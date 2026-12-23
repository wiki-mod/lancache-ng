
# LanCache-NG (https://github.com/wiki-mod/lancache-ng)
# SPDX-License-Identifier: AGPL-3.0-or-later

# What: Build the four Rust service images.
# Why: Their roles differ at runtime, not in Cargo.
# From: Issue #1683

# What: base image pin, supplied by ci.sh from the SOT.
# Why: SOT base_images.alpine is the sole owner.
# From: Issue #1683
ARG ALPINE_IMAGE

# What: build-tools image pin, supplied by ci.sh.
# Why: one toolchain image builds every Rust crate.
# From: Issue #1683 | PR #1980
ARG BUILD_TOOLS_IMAGE

# What: Rust build stage; ci.sh rust-build does the work.
# Why: ci.sh owns caches, target and crate list.
# From: Issue #1683 | PR #1980
FROM ${BUILD_TOOLS_IMAGE:-scratch} AS compiler
ARG MUSL_TARGET
ARG RUST_CRATES
ARG CARGO_BUILD_JOBS=
ARG PROJECT_CARGO_LTO=
ARG PROJECT_CARGO_CODEGENUNIT=
ARG BUILD_TOOLS_IMAGE
ARG CI_TOOLCHAIN_COMPILERS
ARG CI_CACHE_PREFIX
ARG CI_CARGO_HOME
ARG CI_RUST_SOURCE_DIR
ARG CI_CARGO_LOCK
ARG CI_RUST_LOCK_SHA
# What: Key compiler layers by the planned binary.
# Why: BuildKit must distinguish changed Cargo inputs.
# From: Issue #1683
ARG CI_RUST_BUILD_ID
ARG CI_RETRY_MAX_ATTEMPTS
ARG CI_RETRY_BACKOFF_BASE_SECONDS
ARG CI_DOWNLOAD_CONNECT_TIMEOUT
ARG CI_DOWNLOAD_STALL_SECONDS
WORKDIR /build
# What: source tree bind, build secrets, cargo caches.
# Why: rust-build reads the tree there; no COPY list.
# From: Issue #1683 | PR #1980
RUN --mount=type=bind,from=ci-scripts,source=ci.sh,target=/usr/local/bin/ci.sh \
    --mount=type=bind,target=${CI_RUST_SOURCE_DIR},rw \
    --mount=type=secret,id=sccache_redis_url \
    --mount=type=secret,id=sccache_policy,required=true \
    --mount=type=secret,id=sccache_gha \
    --mount=type=secret,id=sccache_dist_config \
    --mount=type=secret,id=distcc_potential_hosts \
    --mount=type=secret,id=ccache_redis_url \
    --mount=type=secret,id=project_selfhosted_proxy_ca \
    --mount=type=cache,target=${CI_CARGO_HOME}/registry,sharing=locked \
    --mount=type=cache,target=${CI_CARGO_HOME}/git,sharing=locked \
    bash /usr/local/bin/ci.sh rust-build "${RUST_CRATES}"

# What: Export just the resulting executables.
# Why: Packages cannot inherit compiler state.
# From: Issue #1683
FROM scratch AS builder
COPY --from=compiler /build/*-out /build/

# What: Base each role on the planned Alpine digest.
# Why: The compiler and runtime have different inputs.
# From: Issue #1683
FROM ${ALPINE_IMAGE:-scratch} AS runtime

# What: build identity keys the cache of later layers.
# Why: a new package set must not reuse a stale layer.
# From: Issue #1683 | PR #1980
ARG BUILD_IDENTITY
ARG APK_PACKAGES
ARG APK_BOOTSTRAP
# What: bash first; every later RUN uses it.
# Why: ci.sh is bash; ash is not allowed.
# From: Issue #1683 | PR #1980
RUN apk add --no-cache ${APK_BOOTSTRAP}
SHELL ["/bin/bash", "-o", "pipefail", "-c"]
ARG CI_RETRY_MAX_ATTEMPTS
ARG CI_RETRY_BACKOFF_BASE_SECONDS
ARG CI_DOWNLOAD_CONNECT_TIMEOUT
ARG CI_DOWNLOAD_STALL_SECONDS
# What: packages and accounts through ci.sh.
# Why: ci.sh owns repos, users and dirs.
# From: Issue #1683 | PR #2017
RUN --mount=type=bind,from=ci-scripts,source=ci.sh,target=/usr/local/bin/ci.sh \
    bash /usr/local/bin/ci.sh apk-setup ${APK_PACKAGES}
ARG IMAGE_SETUP
RUN --mount=type=bind,from=ci-scripts,source=ci.sh,target=/usr/local/bin/ci.sh \
    bash /usr/local/bin/ci.sh image-setup

# What: shared gid, SOT defaults and SOT schema.
# Why: the programs read them as env; compose names none.
# From: Issue #1683 | PR #1980
ARG LANCACHE_RUNTIME_GID
ARG LANCACHE_RUNTIME_DEFAULTS
ARG LANCACHE_RUNTIME_SCHEMA
ENV LANCACHE_RUNTIME_GID=${LANCACHE_RUNTIME_GID} \
    LANCACHE_RUNTIME_DEFAULTS=${LANCACHE_RUNTIME_DEFAULTS} \
    LANCACHE_RUNTIME_SCHEMA=${LANCACHE_RUNTIME_SCHEMA}

# What: Install the planned binary in each role.
# Why: Only the launch arguments select its behavior.
# From: Issue #1683
ARG CI_RUST_BINARY_PATH
COPY --from=builder /build/lancache-ng-out ${CI_RUST_BINARY_PATH}

# What: one supervise-daemon script per SOT process.
# Why: OpenRC restarts crashes; @KEY@ e.g. CONFIG_DIR.
# From: Issue #1683 | PR #1980
ARG RUST_CRATES
ARG LANCACHE_PROCESSES
ARG LANCACHE_PROCESS_PRE
ARG LANCACHE_INIT_PRE
RUN --mount=type=bind,from=ci-scripts,source=ci.sh,target=/usr/local/bin/ci.sh \
    bash /usr/local/bin/ci.sh openrc-setup

# What: OpenRC as PID 1; compose may name a runlevel.
# Why: openrc-init reaps zombies and stops on SIGTERM.
# From: Issue #1683 | PR #1980
ENTRYPOINT ["/usr/local/bin/lancache-init"]

# What: Supply the UI's pages and listening port.
# Why: Only the UI uses these runtime assets.
# From: Issue #1683
FROM runtime AS web
ARG TEMPLATE_DIR
ARG LANG_DIR
ARG STATIC_DIR
COPY --from=ui-assets /templates ${TEMPLATE_DIR}
COPY --from=ui-assets /lang ${LANG_DIR}
COPY --from=ui-assets /static ${STATIC_DIR}
ARG UI_LISTEN_PORT
EXPOSE ${UI_LISTEN_PORT}
