# LanCache-NG Capability Inventory

Reviewed against `cld/monolith` (PR #2020) at `3faea81591571740ed4430c4e5505a9917c7c1a2`.

This document lists what LanCache-NG can do. Every capability names the code
that provides it (file, function, SOT key or route). The statements come from
reading that code; no running stack was used. A capability that no check
covers is described from the code only (see "Validation").

Component facts that are not capabilities (container layout, ownership of
decisions, failure handling) are in `docs/architecture-ng.md`. Security
properties are in `docs/threat-model.md`.

## Components

| Component | Provides | Program (container) |
| --- | --- | --- |
| Proxy | HTTP cache, HTTPS-mode TLS termination, SNI passthrough | nginx (`proxy`) |
| DNS | Cache routing (RPZ), authoritative LAN zones, upstream forwarding, replication | PowerDNS auth and one recursor (`dns`) |
| DHCP | DHCPv4 server with DDNS, ProxyDHCP and PXE, DHCP relay | Kea or dnsmasq, by `DHCP_MODE` (`dhcp`) |
| Admin UI | Settings, config rendering, container actions, status and statistics | `lancache-ng ui daemon` (`ui`) |
| Watchdog | Container health and restart, disk, certificate and log duties | `lancache-ng watchdog daemon` (`services`) |
| Logging | Central log store and forwarding | syslog-ng (`services`) |
| NTP | LAN time server | chronyd (`services`) |
| SNMP | Host and container figures | snmpd (`services`, `dns`) |
| CacheHamster | Steam cache prefill | `lancache-ng cachehamster daemon` (`services`) |
| setup.sh | Install, update, backup, restore, secondary setup | Bash (host) |

The program list of each container is the SOT field `processes` in
`.github/yaml/build-manifest.yml`. All own programs are the one binary
`lancache-ng` built from `services/lancache-ng/src/lancache-ng.rs`; the first
argument (or the program name `lancache-<role>`) picks the role (`ui`,
`watchdog`, `dns`, `cachehamster`) or a command group (`dhcp`, `config`,
`system`, `proxy`, `ntp`, `secret`, `cache`, `cdn`, `stats`, `logs`).
`lancache-ng help` lists them, `lancache-ng <name> help` the commands of one.

## Proxy

Provided by `services/ui/nginx/*` templates and the generator `nginx_conf` in
`services/lancache-ng/src/lancache-ng.rs` (`mod shared`).

- **HTTP cache.** `conf.d/http.conf` listens on `PROXY_HTTP_PORT` and sends
  requests through `proxy-params.conf`: cache `lancache`, key
  `$host$uri$slice_range`, slice size `CACHE_SLICE_SIZE`, `proxy_cache_lock on`,
  hit and other validity from `CACHE_VALID_HIT` and `CACHE_VALID_ANY`, stale
  answers on error, timeout and HTTP 500, 502, 503 and 504. `CACHE_VALID_HIT`
  is `CACHE_FRESH_HOURS` (Dashboard, default 24); after it nginx revalidates
  with the stored `ETag`, or with `Last-Modified` only when no `ETag` is
  stored (`proxy_cache_revalidate on`, map `$lancache_revalidate_since`).
- **Upstream.** `proxy_pass $scheme://$host$request_uri` takes the destination
  from the client request; HTTPS origins use `proxy_ssl_verify on` with the
  system CA bundle; names resolve through `NGINX_UPSTREAM_RESOLVER`.
- **HTTPS mode.** With `HTTPS_ENABLED`, `conf.d/https.conf` terminates TLS with
  one generated certificate per host (`$https_cert_name`), using
  `NGINX_SSL_PROTOCOLS`, `NGINX_SSL_CIPHERS` and the session settings from the
  SOT. The stream block dispatches by SNI to the relays that
  `nginx_conf::files` generates (`stream_backend`, `https_dispatch_backend`).
- **SNI passthrough.** Names that are not terminated are forwarded by
  `ssl_preread` without a local certificate.
- **Domain list.** `cdn::effective` merges the shipped list
  (`services/dns/cdn-domains.txt`) with the rows the Admin UI enables or
  disables. A leading dot means the whole subtree (`dns::cdn_entry`). Registrable
  roots come from the Public Suffix List (`shared::net::Psl`).
- **Request policy.** `PROXY_SECURITY_MODE` selects `lazy` or `strict`
  (`$cdn_host_allowed`); `PROXY_ALLOWED_CLIENT_CIDRS` limits clients
  (`$lancache_client_allowed`, and `allow` / `deny all` in the stream block).
- **Certificates.** `cert::create_ca` creates the CA (`CA_KEY_TYPE`, `CA_DAYS`,
  `CA_KEY_MODE`); `cert::create_leaf` signs one leaf per host;
  `render::issue_certs` issues the planned set; `cert::expiry` reads the
  end once and `cert::state` reports the days left and whether to renew.
- **Endpoints.** `PROXY_HEALTH_PATH` serves the health file and
  `PROXY_STATUS_PATH` serves `stub_status`, both only to loopback and the Docker
  network; a request with an IP literal as host is redirected to the Admin UI.
- **Access log.** `log_format cache` writes to stdout; `access::parse` and
  `access::stats` read the stored files for the Admin UI.

## DNS

Provided by `mod dns` with its `pdns_conf`, `recursor_conf` and `pdns`, and by
`snapshot` (`mod shared`), in `services/lancache-ng/src/lancache-ng.rs`.

- **Cache routing.** `recursor_conf::rpz` builds the RPZ zone that answers every
  cache domain; `recursor_conf::lua` loads it and sets no-DNSSEC-check entries
  for local and listed private zones.
- **LAN domains.** `dns::lan_domains` owns the list: `DHCP_DOMAIN` first, then
  `DNS_EXTRA_LAN_DOMAINS`; `dns::managed_zones` makes one zone per LAN domain.
  The Admin UI adds, removes and promotes domains (routes
  `/domains/lan-domain-*`) and edits the records of each.
- **Recursor.** `dns-recursor` runs with the config `recursor_conf::yaml`
  renders; LAN zones go to the authoritative server. It loads one RPZ per
  answer; the DNS script `recursor_conf::dns_script` drops the HTTPS RPZ for
  queries dnsdist took on `DNS_HTTPS_PORT` and the HTTP RPZ for the others.
  With `ROOT_ZONE_MIRROR` on and no upstream for `.`, the recursor keeps a
  copy of the root zone from `ROOT_ZONE_MIRROR_URL` (refresh and retry from
  `ROOT_ZONE_MIRROR_REFRESH`, `ROOT_ZONE_MIRROR_RETRY`).
- **Upstream forwarding.** `DNS_UPSTREAM_SERVERS`, `DNS_UPSTREAM_ZONES` and
  `DNS_UPSTREAM_UNSIGNED_ZONES` render forward entries; a local zone never goes
  out and the stack's own address is refused (`recursor_conf`).
- **AAAA filter.** `recursor_conf::AAAA_FILTER_LUA` returns empty AAAA answers
  when the filter is on (route `/domains/aaaa-filter`).
- **Query log.** The Admin UI switches the recursor query log
  (route `/domains/query-log`).
- **Authoritative server.** `pdns_conf::auth` renders `pdns.conf`: primary or
  secondary role (`DNS_REPLICATION_ROLE`), NOTIFY to registered secondaries
  (`pdns_conf::secondary_ips`), AXFR by TSIG, dynamic updates on the primary,
  and the API settings.
- **DNSSEC of own zones.** `dns::ensure_own_endings` signs the top zone of each
  own ending (one the Public Suffix List lacks) and the LAN zones below it, and
  puts NS and DS of each child zone in its parent. When a child zone goes, its
  NS and DS go from the parent too, in a top zone and in a LAN zone alike.
  SOA, NS and DS are the stack's own types (`dns::STACK_TYPES`): a person
  cannot add them, even when `DNS_LAN_RECORD_TYPES` lists them
  (`dns::lan_record_types`). The address and PTR rows of ns1, ns2 and each
  secondary are the stack's too (`dns::stack_rows`, also the list
  `ensure_soa_nameserver` writes); neither counts as a person's record. Before
  NS or DS go from a LAN zone, the zone gets a snapshot, and the log names each
  removed row. `dns::fetch_chain` builds the
  chain on the primary and on a secondary alike from what the node serves:
  DNSKEY and DS answers of its own authoritative server through dnsdist
  (`DNS_SERVICE`, `DNS_PORT`, no recursion desired); `dns::wire::key_ds`
  computes the SHA-256 DS of each KSK. A top zone with a DS becomes a trust
  anchor (`addTA`); a zone stays unchecked (`addNTA`) until every DS in its
  parent names a served KSK; a read error keeps the NTA of that zone only, so
  a new zone not yet in its parent leaves the other zones validated.
- **Zone management.** `pdns::Api` patches and replaces rrsets, creates primary
  and secondary zones, creates TSIG keys, sets zone metadata, exports a zone as
  BIND text, sends NOTIFY, retrieves a secondary zone and drops cached answers.
  The Admin UI routes cover cache domains, LAN A records and PTR records
  (`/domains/*`).
- **Replication state.** `peer::zone_state` compares serials with
  `dns::serial_cmp` (RFC 1982); the watchdog (`watchdog::secondaries`) and the Admin UI
  (`dns::secondary_health`) report it.
- **Snapshots.** `snapshot::Store` keeps numbered known-good copies per zone;
  `dns::rollback`, route `/domains/zone-rollback` and the CLI `zone-snapshots` and
  `zone-rollback` restore one.
- **Secondaries.** The Admin UI registers, removes, rotates the token of,
  checks and re-addresses secondaries (`ui::register`, `ui::secondary_action`) and
  rotates the TSIG key (`dns::rotate_tsig`).
- **Secondary domain sync.** The primary's Admin UI makes each registered
  secondary hold exactly its zones (`peer::match_zones` via `dns::peer_follows`): right
  after its own zones change, in every secondary check, and in the next
  watchdog round once a secondary answers that missed a change (restart,
  outage; `watchdog::follow_peer` keeps the last matched `dns::follow_input`
  per secondary), over the secondary's
  pdns API, creating zones with TSIG and deleting the ones it no longer serves.
  Without a readable Public Suffix List `dns::own_tops` fails, so no list
  without the own endings reaches a delete: `watchdog::follow_peer` warns per
  secondary, `dns::watch_round` stops before any secondary is counted.
  On the secondary the process `lancache-dns` (`lancache-ng dns daemon`, `mod dns`)
  writes the dns configs from the zones its pdns holds, adds the TSIG key and,
  while its pdns holds no secondary zone yet, the setup zones without deleting
  (after that only the primary adds zones), reloads the recursor and flushes a
  zone whose serial moved. It also takes the primary's own and switched-off
  cache domains from the zone metadata `X-LANCACHE-CDN` the primary sets.

## DHCP

Provided by `mod dhcp` with its `kea_conf`, `kea`, `dhcp_probe` and `dnsmasq_conf` in
`services/lancache-ng/src/lancache-ng.rs`. The Admin UI writes the mode (`off`, `kea`,
`dnsmasq-proxy`, `dnsmasq-relay`) and OpenRC starts only that mode's programs.

### Kea mode

- **Server.** `kea_conf::dhcp4` renders `kea-dhcp4.conf`; Kea keeps operator
  subnets and reservations that exist in the running config.
- **HTTP control.** `kea_conf::dhcp4` renders the HTTP control socket;
  `kea::Api` sends `config-get`, `config-test`, `config-set`, `config-write`,
  `lease4-get-all`, `lease4-del` and `statistic-get-all`.
- **DDNS.** `kea_conf::ddns` renders forward and reverse updates to the local
  PowerDNS, signed with TSIG (`DDNS_TSIG_KEY`, `DDNS_TSIG_ALGORITHM`); one
  forward domain per LAN domain. `kea_conf::subnet_ddns_suffix` gives a subnet
  whose domain is an extra LAN domain its own `ddns-qualifying-suffix`.
- **Admin UI.** Subnets (add, update, remove), options (add, remove, custom
  `CODE:VALUE` lines through `dhcp::custom_options`), static reservations,
  lease list and release, DDNS switch, NTP option (`dhcp::ntp_addrs`) and lease
  limits (`dhcp::lease_limits`), routes `/dhcp/*`.
- **Snapshots.** `kea_store` keeps known-good Kea configs; route
  `/dhcp/kea-rollback` restores one.
- **Probe.** `dhcp_probe::run` sends DISCOVER, REQUEST and RELEASE and reports
  the answering servers and their options (route `/dhcp/check`). It runs in the
  `dhcp` container, which holds the program and the host network. The ui asks
  the watchdog (`/api/watchdog/dhcp-probe`, `watchdog::dhcp_probe`): it starts
  a stopped `dhcp` container for the probe and brings it back to its wish.

### dnsmasq modes

- **ProxyDHCP and relay.** `dnsmasq_conf::render` renders `dnsmasq.conf` for
  `dnsmasq-proxy` and `dnsmasq-relay` (routes `/dhcp/proxy`, `/dhcp/relay`).
  An empty `DHCP_SUBNET_START` makes the proxy range use `IP_HTTP`
  (`proxy_range`); an empty `DHCP_RELAY_LOCAL_ADDR` makes the relay use this
  host's first non-loopback address (`recursor_conf::own_ips`).
- **Options.** Router (3), DNS (6), domain (15), NTP (42) and custom options
  are sent as `dhcp-option-pxe`.
- **PXE.** `dnsmasq_conf::pxe` renders `pxe-service` and `dhcp-boot` for BIOS
  and UEFI clients when `DHCP_PROXY_PXE_BOOT_SERVER` and at least one boot file
  (`DHCP_PROXY_PXE_BOOT_FILENAME_BIOS`, `_UEFI`) are set.

## Admin UI

Provided by `mod ui` in `services/lancache-ng/src/lancache-ng.rs` and `services/ui/src/templates/`.

- **Pages.** `/` dashboard, `/setup`, `/logs`, `/stats`, `/domains`, `/dhcp`,
  `/cachehamster`; texts in German and English (`services/ui/src/lang/`). Every
  page and route path is a SOT key (`UI_PAGE_*`, `UI_ROUTE_*`); `router` reads
  them.
- **Settings.** `/setup/save`, REST `POST /api/settings` and CLI
  `lancache-ng config set` write changed keys into the stack `.env`
  (`STACK_ENV_FILE`) through `config::save_edits`, one change at a time
  (`stack::commit_with`); precedence per key is that file, the container
  environment, the SOT default (`config::Settings::load`). The schema reads
  each value by its kind (`ip`, `net`, `nets`, `addrs`, `hosts`, `peers`
  read and normalize addresses; `window` is read by
  `cachehamster::window`); keys of effect `container` (host paths) and `fixed`
  (commands, internal paths, URLs, service names) are never stored by the ui
  and a value for them in the `.env` is ignored.
- **Stack state.** `stack::state_save` keeps the whole changeable state
  (settings, Kea config, own zones) after every change; REST
  `/api/stack/snapshots[/save|/restore]` and CLI `lancache-ng system snapshot
  list|save|restore <id>` list, keep and give back one state, with a backup
  of the current state first. `setup.sh reset-to-last-known-good-config
  stack` runs the same CLI in the ui container.
- **Config rendering.** `render::all` renders every config from the SOT and the
  settings into the `lancache-config` volume; `apply::owner_effects` plans
  only the owners with changes and the ui sends the plan to the watchdog
  (`UI_ROUTE_WATCHDOG_APPLY`, `watchdog::run_plan`), which reloads or
  restarts them through `docker::Api`, retries a 409 and waits for health.
  A reload runs the commands of `RELOAD_EXEC` in the owner container
  (`watchdog::reload_exec`); an owner without a command, or a failed
  reload, is restarted. A new daemon file runs its SOT exec rows through
  `UI_ROUTE_WATCHDOG_EXEC`.
- **Container actions.** `/api/container/{service}` sets a desired state,
  `/api/restart-ui` restarts the UI,
  `/api/service/{container}/{program}/{action}` restarts or reloads one
  program: the ui passes it to the watchdog REST socket `WATCHDOG_SOCKET`
  (`watchdog::api_program`), which runs `rc-service` in that container, only
  for a service OpenRC lists there (`rc-update show`, from the SOT
  `processes`) and only while it runs; `/api/watchdog/programs` lists them;
  `docker::Api` also reads container state and statistics.
- **Watchdog REST.** The watchdog serves check, processed, programs, tidy
  steps and program actions on `WATCHDOG_SOCKET` (volume `services-api`,
  services and ui only); `lancache-ng watchdog ...` and `lancache-ng system
  service|programs` call it there, so they run only in the watchdog, also
  without a running ui.
- **Access control.** HTTP Basic with an Argon2id hash when `UI_AUTH_PASSWORD_HASH`
  is set (`login_ok`), CSRF tokens bound to the session (`Csrf`), password
  change on `/setup/password` (`UI_PASSWORD_MIN_LENGTH`).
- **Status and statistics.** `/api/status` returns container states read from
  Docker, the dashboard shows the watchdog alarm file (`WATCHDOG_ALARM_FILE`);
  `/healthz` is the UI health route; `/stats` and
  `/stats/graph/{name}` draw RRD graphs fed from SNMP, Docker and program
  figures (`rrd`, `ui::sample_round`; a failing source is reported);
  `access::stats` shows proxy requests, hits and bytes and reads only the
  lines added since the last call. `/api/system/time` and `lancache-ng system
  time` show the services clock in the host time zone (`clock`).
- **Logs.** `/logs` shows the stored logs and `/logs/save` switches logging per
  service.
- **REST and CLI.** Every route is a row of `ui::table` (`lancache-ng ui
  routes` lists path, method and access). The CLI reads and writes through
  the running ui over the socket `UI_CLI_SOCKET` (mode 0600, in
  `SERVICES_API_DIR`, so the watchdog reaches it too) on the same routes and
  functions as the pages; the few commands that run where they are called
  are listed in `docs/architecture-ng.md`, section "Who decides what". The registration of a secondary, an open route with
  its own token, is there too: `lancache-ng dns secondary <name> register
  <address>|preview`. Role commands: `lancache-ng ui healthcheck`,
  `zone-snapshots`, `zone-rollback`, `dhcp-probe`, `lang`, `routes`,
  `templates`, `password`.

## Watchdog

`lancache-ng watchdog daemon` runs `round` every `CHECK_INTERVAL` and writes the
alarm file the Admin UI reads (`publish`, `WATCHDOG_ALARM_FILE`); each own
alarm carries a language key, so the dashboard shows it in the page language.
`lancache-ng watchdog check` runs the checks once, `alarms` prints the last
file, and `purge-cache`, `prune-logs`, `pack-logs [--dry-run]` and
`check-cache-header [URL|HOST] [--dry-run]` run one step (REST
`/api/watchdog/check`, `/api/watchdog/{step}`, `?dry_run=1&url=`):

- `containers`: reads the health of every container and restarts sick ones
  within a restart limit; containers the user stopped (`SERVICES_STOPPED`) are
  marked `stopped_by_user`.
- `cache_light`: cache free space against `DISK_WARN_PCT` and `DISK_ALARM_PCT`;
  `disks`: free space of each other watched path.
- `certs`: certificate expiry.
- `cache_owner_due`: daily (`CACHE_OWNER_STAMP`) the cache gets the nginx
  owner back; nginx alone ages cache files out (`inactive`).
- `purge_cache`: on demand only, removal of cache files older than
  `CACHE_VALID_DAYS`.
- `prune_logs`, `pack_logs`: daily log pruning and log packing.
- `check_cache_header`: daily (`CACHE_CHECK_STAMP`) reads the nginx header of
  each cache file (`shared::nginx_cache`: version, key CRC32, header and body
  start, as nginx checks them) and moves a stored freshness time later than
  now + `CACHE_FRESH_HOURS` back to now, so nginx revalidates the file on the
  next request; file times stay, nothing is deleted, unknown heads are only
  counted. The daily run reads every cache file, so the round starts it on
  its own thread (`cache_check_round`) and collects its result in a later
  round; the alarm file keeps its cadence. With a URL (all its slices) or a
  host it marks just those files stale at once. CLI and the ui route
  `watchdog_tidy` build the request with `watchdog::tidy_route`; the General
  page has the button and URL field.
- `origin_round` (auto mode of `CACHE_OFFLINE_MODE`): runs `origin_probe` on
  its own thread (each host of `CACHE_OFFLINE_PROBE_HOSTS`: A via
  `NGINX_UPSTREAM_RESOLVER`, then TCP connect); after `CACHE_OFFLINE_AFTER`
  misses in a row it posts `down=1` to `UI_ROUTE_PROXY_OFFLINE`, after one
  success `down=0`, each change once. The ui keeps the state in
  `CACHE_OFFLINE_FILE` (`nginx_conf::set_origin_down`) and renders
  `NGINX_ORIGIN_FILE` (`nginx_conf::origin_offline`): `$lancache_origin` is
  `$host` or the upstream `lancache_offline` with one down server, so nginx
  serves stale at once. `origin_alarm` warns while offline.
  `lancache-ng watchdog origin-probe` (REST `GET /api/watchdog/origin-probe`,
  also through the ui) runs the same `origin_probe` once and sets no state:
  `{"reachable": true}`, or 502 with every host's error.
- `log_writing`: checks that syslog-ng still writes.
- `secondaries`: the one watcher of all secondaries (`dns::watch_round`), on
  its own cadence `DNS_SECONDARY_CHECK_SECONDS` (`DNS_SECONDARY_RECHECK_SECONDS`
  while one fails): zone serials, a stale zone, a down secondary; in the loop it
  also gives a secondary the zone list and the cache domain edits (zone
  metadata `X-LANCACHE-CDN`), pulls a lag by AXFR and enters
  or takes out NS names through the ui routes; `watchdog check` only reads.
  Every round it gives a secondary that answers the zone list again when
  `dns::follow_input` changed since its last match or it was failing.
  Every round it also asks each secondary's lancache-dns for its health
  (`DNS_ROUTE_HEALTH` on `DNS_REST_PORT`, key `PDNS_API_KEY`, sources
  `PDNS_API_ALLOW_FROM`; served only in the secondary role). A failing one
  counts like a container (`RESTART_AFTER`, `WATCHDOG_RESTART_LIMIT`), then
  every program it offers is restarted through `UI_ROUTE_SERVICE_ACTION` on
  that port (`watchdog::program_act`, the same rules as for a local
  container, run there by `Runner::Local`). If lancache-dns itself does not
  answer, the watchdog only reports; Docker's restart policy stays.
- `conntrack`: host conntrack entries against `CONNTRACK_MAX_FILE`; warns at
  `WATCHDOG_CONNTRACK_WARN_PCT` percent. It reads `nf_conntrack` under
  `HOST_NET_STAT_DIR` and does nothing when that file is absent.

## Services container programs

- **Logging.** `log::render` renders `syslog-ng.conf`: one store per program
  under `SYSLOG_LOG_ROOT`, optional forward targets, input on
  `LANCACHE_LOG_PORT`; containers log through the Docker `syslog` driver.
- **NTP.** `chrony::render` renders `chrony.conf` from the upstream servers,
  `NTP_ALLOWED_CLIENT_CIDRS`, `NTP_MAKESTEP` and `NTP_PORT`; `ntp::own_answers`
  sends one SNTP query to the own server (`lancache-ng ntp check`).
- **SNMP.** `snmp::render` renders `snmpd.conf` with extend commands and log
  matches for the graphs.

## CacheHamster

`mod cachehamster` in `services/lancache-ng/src/lancache-ng.rs` runs as a daemon in `services` and is controlled by
the Admin UI over its REST socket `CACHEHAMSTER_SOCKET` (`ui::hamster`).

- **Steam login.** QR login (`cachehamster::login_begin`, `cachehamster::login_poll`); the session is stored
  sealed (`secret::seal`); `logout` removes it.
- **Library.** `library` lists the games of the logged-in account.
- **Jobs.** `add` queues a job for a Steam app (`Target::SteamApp`) or for URLs
  (`Target::Urls`); `start`, `cancel` and `remove` change it. A job runs now, later or in a time window
  (`When`, `window`) at a paced rate (`Pace`); every state change is kept in
  `jobs.json`.
- **Resolution.** `app_info` and `depots_of` resolve depots through the Steam
  connection manager, `request_code` and `chunks_of` read the manifest, and
  `app_urls` builds the chunk URLs and the total size. A depot whose request
  code or manifest Steam refuses is skipped and recorded in the job (`skipped`);
  the Admin UI shows the count (`hamster_skipped`).
- **Prefill.** `run_urls` fetches the URLs from the proxy, counts the bytes and
  discards the payload. It reaches the proxy by the container name
  `CONTAINER_NAME_PROXY` on `PROXY_HTTP_PORT` and falls back to the configured
  proxy address.

## setup.sh

Commands of the dispatcher: `install`, `install-requirements` (aliases
`install-requirements-primary`, `install-requirements-secondary`; every command
for operators that needs root installs missing programs at its start; `install`,
`secondary` and `update` also install a missing Docker), `list-prompts`, `update`,
`auto-update`, `update-ip`, `configure-upstream-dns`, `debug`, `compose`,
`create-logs-for-issue`, `secondary`, `backup`, `restore`,
`reset-to-last-known-good-config` and `reset-sign-in`. Internal commands,
not in the usage text: `prepare-update`, `converge-reconcile`,
`converge-tick` and `openrc-loop`.

- `install` runs the wizard and writes the environment file for `deploy/prod`;
  `secondary` takes the registration token of a primary (`--token`), reads the
  primary's kit first (`preview`), registers, and writes the secondary's `.env`
  in `deploy/prod` of its channel checkout (profile `secondary`).
- `update` and `auto-update` resolve the image channel and tag and pin each
  image to its channel digest (`docs/combined-release-and-checklist.md`);
  `auto-update` and `converge-tick` run from host units for `systemd` or OpenRC.
- `install` and `update` call `ensure_docker_userland_proxy`: it sets
  `userland-proxy` in `docker_daemon_json` to `docker_userland_proxy` (SOT) and
  restarts Docker once after a confirmation; without a terminal it leaves Docker
  unchanged.
- `reset-sign-in` asks first (`--yes` skips the question), empties
  `UI_AUTH_PASSWORD_HASH`, removes `UI_AUTH_PASSWORD`, sets
  `ALLOW_INSECURE_UI=true` in `.env` and restarts the `ui` container. When
  `.env.local` sets one of the three keys, it stops before the question and
  changes nothing, because that file wins.
- `backup` and `restore` cover the persistent state; `reset-to-last-known-good-config
  <service>` restores a stack state, a DNS zone snapshot (`ui zone-rollback`) or
  a Kea snapshot (`dhcp kea-rollback`).

## Validation

- `.github/scripts/ci.sh check all` runs the named checks (for example
  `line-endings`, `comments`, `governance-guards`, `cargo-audit`,
  `shellcheck`, `actionlint`).
- `ci.sh validate` validates the accepted stack candidate end to end.
- `.github/scripts/ci.bats` holds the tests; each starts with its
  `<name>_is_enabled` switch (`ci.sh check ci-bats enable-<name>`).
- The repository has no `tests/` directory and no Rust test function under
  `services/`.

## Howto audit this file

The audit procedure of this file is `docs/policy/howto-audit-documentation.md`.
