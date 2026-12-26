# LanCache-NG Architecture

LanCache-NG runs as exactly five containers. Every value comes from the
single source of truth `.github/yaml/build-manifest.yml` (SOT). Code,
Dockerfiles and compose files name keys, never values.

## Containers

| Container | Programs | Started by |
| --- | --- | --- |
| `services` | lancache-watchdog (`lancache-ng watchdog daemon`), lancache-cachehamster (`lancache-ng cachehamster daemon`), syslog-ng, chronyd, snmpd | OpenRC |
| `proxy` | nginx, snmpd | OpenRC |
| `dns` | dnsdist, PowerDNS auth, recursor `dns-recursor`, lancache-dns (`lancache-ng dns daemon`), snmpd | OpenRC |
| `dhcp` | Kea (dhcp4 with HTTP control, ddns) or dnsmasq | OpenRC, runlevel = `DHCP_MODE` |
| `ui` | lancache-ui (`lancache-ng ui daemon`), snmpd | OpenRC |

A role starts its service only with the word `daemon`; the image rows in
`.github/yaml/build-manifest.yml` pass it. Without a word, `lancache-ng ui`,
`watchdog`, `dns` and `cachehamster` print their commands and exit 1, so a
look at the commands never starts a second service.

Which containers a host runs follows its role. In
`deploy/prod/docker-compose.yml`, `services`, `proxy`, `dhcp` and `ui` take
`x-primary-service` (profile `primary`); `dns` has no profile and runs in
every role. The role is one stored value, `DNS_REPLICATION_ROLE` in the
`.env` (written by `set_compose_profiles` in `setup.sh` with
`COMPOSE_PROFILES`; the ui refuses to change it), and `install_dir_is` reads
it before the old signs (path `deploy/prod`, `LISTEN_IP`). Every compose run of
`setup.sh` passes it again (`stack_compose` with `compose_profiles_for`),
so an `.env` from before the profiles still starts all five containers on a
primary.

The data of `dns` lives apart per role: the keys in the SOT value
`STATE_ROLE_KEYS` (`PDNS_DIR`, `PDNS_FILTER_STATE_DIR`) get their default
below `LANCACHE_STATE_DIR` as `<subdir>/primary` or
`<subdir>/secondary/<name>` (`prod_state_dir_for_key`, the one owner of
state defaults). The role comes from `install_dir_is`; the name from
`secondary_name_of`: `DNS_SECONDARY_NAME`, else the secondary's directory
name, as `--rotate` uses it. An install from before this rule keeps its data in
the flat `<subdir>` folder as long as that folder holds files and the role
folder does not exist; nothing is moved. A path set in the `.env` wins.
`setup.sh secondary` stores the name as `DNS_SECONDARY_NAME`.

The program list of each image is the SOT field `processes`. Each row is
`[runlevel:]name=command,arg,...`. The Dockerfile turns every row into an
OpenRC script with `supervise-daemon`, so a crashed program restarts by
itself. `@KEY@` in a row is replaced by the SOT value at build time.

The `dhcp` container starts `openrc-init` with the runlevel named in
`DHCP_MODE_FILE`, which the ui writes from
`DHCP_MODE` (`off`, `kea`, `dnsmasq-proxy`, `dnsmasq-relay`). Each mode
starts only its own programs; `off` starts none.

## Who decides what

One owner per decision. No component undoes the work of another.

| Who | Does | Does not |
| --- | --- | --- |
| `mod shared` (`services/lancache-ng/src/lancache-ng.rs`) | Building blocks: render configs, Docker calls, file tidy-up | Decide anything |
| ui | Saves settings, renders and writes every config, records user start/stop in `SERVICES_STOPPED`, tells the watchdog which owners need a restart or reload | Start, stop, restart or reload programs and containers; run check loops or cleanup |
| Watchdog | Carries out every start, stop, restart and reload of programs and containers (after a save, on demand and when healing); decides *when*: health checks, restarts sick containers, keeps containers to their wish, daily cleanup, writes the alarm file | Write configs |
| OpenRC (inside a container) | Keeps the programs of its container alive | Touch other containers |
| Docker healthcheck | Tells Docker whether the programs really answer | Restart anything |

A container the user stopped in the ui is listed in `SERVICES_STOPPED`.
The watchdog never restarts a container on that list and stops one that
runs against it. This prevents the loop "user stops, watchdog starts,
user stops again".

The ui and the CLI reach the watchdog and the cachehamster daemon only
through their REST routes on Unix sockets (`WATCHDOG_SOCKET`,
`CACHEHAMSTER_SOCKET`) in the volume `services-api`, which only the
`services` and `ui` containers mount. A command such as
`lancache-ng watchdog ...` sends its request there and runs nowhere
else; without the socket it fails with "is the watchdog running?". The
watchdog works without the ui.

The commands of the ui's groups (`config`, `secret`, `system`, `ntp`,
`logs`, `cdn`, `cache`, `stats`, `proxy`, `dhcp`, `dns`, `ui`) work the
same way: reads and writes alike send their request to `UI_CLI_SOCKET`,
the ui runs the owner function and the command prints the answer. A
command therefore gives the same answer in every container that mounts
`services-api`, and it fails with "is the ui running?" where the ui does
not run. Only these run where they are called: the daemons and
healthchecks; the `dns` commands on a secondary, which has no ui; `dns
soa-probe` and `dns query` with the target `auth`, which listens only
inside the `dns` container; and the repairs that must work while the ui
is down (`dhcp kea-rollback`, `dns flush`, `ui zone-snapshots`, `ui
zone-rollback`). `ui dhcp-probe` is the probe itself, which the watchdog
runs inside the `dhcp` container; `ui registration-token` prints a secret
of the ui container and has no route on purpose; `ui hash-password` and
`ui encode-password-hash` only compute from their input.

## Failure handling

| Failure | Noticed by | Action |
| --- | --- | --- |
| A program inside a running container crashes | OpenRC `supervise-daemon` | Restart of that program |
| A program hangs or stops answering | Docker healthcheck turns `unhealthy` | Watchdog restarts the container after `RESTART_AFTER` failed checks |
| A container exits | Docker (`restart` policy) and the watchdog | Docker or the watchdog starts it again |
| Restarts keep failing | Watchdog | After `WATCHDOG_RESTART_LIMIT` restarts in `WATCHDOG_RESTART_WINDOW` only a critical alarm; the host is never rebooted |
| Zombie processes | `openrc-init` as PID 1 | Reaped |
| A container is stopped | `openrc-init` as PID 1 gets SIGTERM | Stops its programs, then ends its own PID namespace (`SYS_BOOT` in compose); no wait for SIGKILL |

Healthchecks:

| Container | Check |
| --- | --- |
| `services` | `lancache-ng watchdog healthcheck`: the alarm file is newer than `CHECK_INTERVAL × RESTART_AFTER` |
| `proxy` | HTTP request to `PROXY_HEALTH_PATH` |
| `dns` | `lancache-ng dns healthcheck`: DNS query for `SETUP_DNS_PROBE_NAME`; any reply counts, so a dead upstream does not restart DNS |
| `dhcp` | No crashed OpenRC service |
| `ui` | `lancache-ng ui healthcheck` |

## Configuration flow

1. The user saves a setting in the ui. The ui writes the changed keys into
   the stack `.env` (`STACK_ENV_FILE`: the install's `deploy/prod/.env`,
   mounted at `STACK_ENV_DIR`). `setup.sh` writes the same file; both hold a
   flock of `<file>.lock` while they write. An optional `<file>.local`
   (`.env.local`) beside it overrides single keys; nothing writes it, and the
   ui refuses to save a key it sets (`config::read_file`, `config::save_edits`).
   Precedence per key: `.env.local`, then `.env` (an empty value means the SOT
   default), then the container env, then the SOT default in
   `build-manifest.yml`. A file value with `$` is a Compose expression; the
   container env holds its resolved value.
2. The ui renders every config from the SOT and the saved settings
   (`shared::render::all` in `services/lancache-ng/src/lancache-ng.rs`) and writes changed files into the
   `lancache-config` volume under `CONFIG_DIR`.
3. The ui plans only the owners with changes, with the strongest needed
   action (reload or restart, `apply::owner_effects`), and sends the plan
   to the watchdog (`UI_ROUTE_WATCHDOG_APPLY`); a new daemon file sends its
   SOT exec rows (`UI_ROUTE_WATCHDOG_EXEC`). The watchdog runs the reloads
   and restarts, retries a 409, waits for health and answers with the
   report.
4. The owner containers mount `lancache-config` read-only and start their
   programs with the SOT config paths.
5. After a successful change the ui keeps the new stack state: the storable
   settings, the Kea config and the own zones (`stack::state_after`).
   `lancache-ng system snapshot restore <id>` (REST
   `UI_ROUTE_STACK_SNAPSHOT_RESTORE`) and `setup.sh
   reset-to-last-known-good-config stack` give an earlier state back as a
   whole.

The ui also renders once at start, because the volume starts empty.
nginx templates come from `services/ui/nginx` in the checkout (mounted into
the ui at `NGINX_TEMPLATE_DIR`, and read only into services, whose watchdog
needs the Public Suffix List for the own endings in the secondaries' zone
list; without it `dns::own_tops` fails and no zone is changed or removed);
the rendered files go to `NGINX_CONF_DIR`.
Exception: `kea-dhcp4.conf` lives in `KEA_DATA_DIR`, which dhcp mounts
writable, because Kea `config-write` (ui edits, `setup.sh` rollback) saves it
in place.

## Watchdog duties

Each round (`CHECK_INTERVAL`) the watchdog:

- reads the health of every container and restarts sick ones (see above);
- checks free disk space of the cache (`DISK_WARN_PCT`, `DISK_ALARM_PCT`);
- checks certificate expiry;
- warns when host conntrack use reaches `WATCHDOG_CONNTRACK_WARN_PCT`;
- once a day gives the cache back to the nginx owner, prunes and packs logs (xz);
  old cache files are aged out by nginx alone (`inactive`, `max_size`, `min_free`
  in `proxy_cache_path`), the watchdog deletes cache files only on demand;
- checks that syslog-ng still writes;
- writes `WATCHDOG_ALARM_FILE` for the ui dashboard.

## syslog-ng

Every container logs through Docker's `syslog` driver to syslog-ng in
`services` (`LANCACHE_LOG_PORT` on the loopback address). Files land in
`SYSLOG_NG_LOG_DIR/<program>/`. The ui reads them read-only. Logging can
be switched per service in the ui; the ui re-renders the syslog-ng config.

**How a service is connected.** A service in `deploy/prod/docker-compose.yml`
takes `<<: *service`, which sets `logging: *logging` (`x-logging`): Docker's
`syslog` driver, `udp://SOT_LOOPBACK_BIND_IP:SOT_LANCACHE_LOG_PORT`,
`rfc5424`, tag `{{.Name}}${ROLE_LOG_SUFFIX:-}` (the container name; on a
secondary also its name). Why each part:
- UDP (`SYSLOG_IN_TRANSPORT`): a container start never waits for syslog-ng;
  a lost line is the price, a hung start would be worse.
- Loopback: the input `s_docker` (`shared::log`, `network()` on
  `LANCACHE_LOG_PORT`) is published only on `SOT_LOOPBACK_BIND_IP`, so no LAN
  host can write into the log store.
- The tag: syslog-ng files each line under `SYSLOG_NG_LOG_DIR/<program>/`; the
  programs the logs page lists are `SYSLOG_PROGRAMS` (the container names).
- One store for the whole stack: the ui reads it read-only (logs page,
  `GET /api/logs`, `lancache-ng logs`); the watchdog prunes and packs it
  (`SYSLOG_RETENTION_DAYS`, `SYSLOG_MAX_GB`) and checks that syslog-ng writes.
A new service gets the same `<<: *service` line and its container name in
`SYSLOG_PROGRAMS`; nothing else is needed.

**Forwarding.** syslog-ng forwards every line to each target in
`SYSLOG_FORWARD` (`shared::log::targets`) over `SYSLOG_FWD_TRANSPORT` (TCP), with a disk
buffer (`SYSLOG_BUFFER_DIR`, `SYSLOG_BUFFER_BYTES`) while a target is down;
the local store keeps every line, so logs stay readable offline.

**Size limits.** Every line exists twice, and both copies are bounded:
- Docker's own copy per container (`container-cached.log`, read by
  `docker logs`) rotates at Docker's defaults: 20 MB per file, up to 5
  files, older ones packed. Measured on Docker 29.10 (2026-11-28): after
  about 36 MB of output the copy held 18 MB. Smaller limits do not take
  effect there, neither per container (`cache-max-size`, `cache-max-file`)
  nor for the whole Docker service (`daemon.json` `log-opts`); turning the
  copy off (`cache-disabled`) also turns off `docker logs`.
- The syslog-ng store is pruned by the watchdog once a day
  (`watchdog::prune_logs`): files older than `SYSLOG_RETENTION_DAYS` first,
  then the oldest until the store fits `SYSLOG_MAX_GB`, measured as size on
  disk (packed files with their packed size), old to new and today's files
  included (`tidy::over_budget`). After a removal the watchdog sends
  `REOPEN` on the syslog-ng control socket (`watchdog::retention::syslog_reopen`): a file
  syslog-ng still writes frees no disk until it is reopened. While the store
  is over budget the step runs again after `SYSLOG_PRUNE_RETRY_COOLDOWN`.
nginx writes its access and error log to stdout/stderr (`nginx.conf`), so it
has no log file of its own inside the container.

**Secondary.** A secondary runs only `dns` and has no syslog-ng of its own.
Its `IP_HTTP` is the primary's `IP_HTTP`: the registration sends it
(`peer_kit` field `primary`) and `setup.sh secondary` writes it; zone
transfer, NOTIFY, the PowerDNS API and the log target all read this one value
(`dns::peer::primary_ip`). Its setup zone list is the primary's
`dns::hosted_now` (`peer_kit` field `zones`, own endings included), the same
list the primary enforces later. Its `IP_HTTPS` is likewise the primary's own
HTTPS IP (`peer_kit` field `primary_https`, from `dns::https_ip`);
`setup.sh secondary` reads the kit first with `preview: true` on the same
token-checked register route, which registers nothing, so it asks only for
its own second DNS IP before any change. Under `deploy/prod/docker-compose.yml` with the
`secondary` profile, `stack_compose` hands it to Compose (`ROLE_LOG_HOST`,
`role_env_into`), and the Docker `syslog` driver of `dns` sends every line over
UDP to `IP_HTTP:LANCACHE_LOG_PORT`, which the primary's `services` publishes
for this. The tag carries the secondary name (`ROLE_LOG_SUFFIX`), so each
secondary has its own log program and folder, for example
`LanCache-NG-dns-dns2`. `setup.sh secondary` writes the secondary's `.env` in
`<state root>/secondary` (`secondary_settings_dir`); `stack_settings_dir` maps
a stack dir to its settings and `stack_dir_of_settings` maps back, so code and
compose file stay in `deploy/prod` of the active channel checkout. A checkout
outside the state root keeps its settings in `deploy/prod`.
`own_secondary_dir` finds the secondary again by name. An older secondary in its own `./<name>` directory with its own
`docker-compose.yml` is moved by `setup.sh secondary --rotate`:
images are pulled, the old containers (found by their Compose working dir
label) stop and keep their dns container as `<name>-old`, the new one starts;
on success the old containers go, on failure the old one starts again
(`old_secondary_act`, `secondary_start_failed`). Old files and volumes stay.

The primary's watchdog is the one watcher of all secondaries
(`watchdog::secondaries`, `dns::watch_round`). A secondary's lancache-dns
serves a small REST on `DNS_REST_PORT` (published on its `LISTEN_IP`;
loopback on a primary, where nothing listens): `DNS_ROUTE_HEALTH` runs the dns
healthcheck, `UI_ROUTE_WATCHDOG_PROGRAMS` and `UI_ROUTE_SERVICE_ACTION` list
and restart its OpenRC programs with the same rules as the watchdog uses for
local containers. Access needs the peer key `PDNS_API_KEY` and a source in
`PDNS_API_ALLOW_FROM`, as the PowerDNS API; no TLS (maintainer decision
2026-11-28, TLS is on the roadmap). The watchdog asks for health every round
and, after `RESTART_AFTER` misses, restarts the programs; Docker's restart
policy still restarts a container that exits.

**Logging matrix** (one row per Compose service in `deploy/prod/docker-compose.yml`; the `ci.bats` test `logging_matrix` checks it, off by default):

| Service | Logging path | Store directory under `SYSLOG_NG_LOG_DIR` |
| --- | --- | --- |
| `services` | Docker `syslog` driver (`x-logging`) → syslog-ng in `services` | `LanCache-NG-services/` |
| `proxy` | Docker `syslog` driver (`x-logging`) → syslog-ng in `services` | `LanCache-NG-proxy/` |
| `dns` | Docker `syslog` driver (`x-logging`) → syslog-ng in `services` | `LanCache-NG-dns/` |
| `dhcp` | Docker `syslog` driver (`x-logging`) → syslog-ng in `services` | `LanCache-NG-dhcp/` |
| `ui` | Docker `syslog` driver (`x-logging`) → syslog-ng in `services` | `LanCache-NG-ui/` |

## Pre-caching

`lancache-cachehamster` (`lancache-ng cachehamster daemon`) runs in `services`. It logs in to Steam by QR
code, keeps a job queue (now, later, at a time) and downloads through the
proxy so the cache fills. The ui starts jobs through it.

## Capability matrix (REST and CLI)

Each capability has one canonical owner in `services/lancache-ng/src/lancache-ng.rs`.
The ui pages, the REST API and the CLI call that owner; none has a copy.
REST routes are the SOT keys `UI_ROUTE_*` and `UI_PAGE_*`; `lancache-ng ui routes`
lists them with method and access (`open`, `login`, `login or socket`).
The ui socket `UI_CLI_SOCKET` serves only the `login or socket` routes;
pages, static files and open routes are served on the TCP port.

The table was checked live on 2026-11-28 at commit 5e047719. Every route was
called once and every reading CLI command was run once. The test ran in one ui
container with the watchdog and the cachehamster daemon of the same binary.
Docker, PowerDNS, nginx, Kea, chrony, snmpd and syslog-ng did not run.
On 2026-12-03 at commit a345f51f the same setup, plus the dns daemon as a
secondary, checked the rows that were missing: the watchdog routes apply,
converge and exec, the dns REST health route, and the CLI commands that
`lancache-ng <group> help` lists but this table did not name.

The result words mean:
- *answers*: 2xx or 3xx, or exit code 0.
- *checks input*: 400 or 422 for the empty test input; the handler ran and refused it.
- *needs X*: the handler ran and reported that X is missing in the test setup.
- *in help, changes state, not called*: the command is listed by `lancache-ng <group> help`,
  but changes state, so it was not run.
- *runs*: the daemon started and served the routes of this table.

All 111 routes reached their handler. No route answered 405 or 415; the six
404 answers name an unknown secondary or container, not a missing route; on
2026-12-03 the exec route answered 404 for an unknown exec row. The live run found and fixed three faults: the dns healthcheck target
(9378dbda), the cachehamster answer for a missing field (c2065e09), and the
status of a wrong record type on the query route (5e047719).

| Capability | Canonical owner | REST route: HTTP status, result | CLI command: exit code, result |
| --- | --- | --- | --- |
| APPLY | `stack::render_plan`, `stack::apply_all`, `apply::owner_effects` | `POST /api/apply`: 200, answers<br>`GET /api/apply/plan`: 200, answers<br>`POST /api/watchdog/apply`: 400, checks input | `system plan`: 0, answers<br>`system apply`: in help, changes state, not called |
| CACHE | `shared::tidy::usage`, `watchdog::wipe_cache`, `ui::lower_cache_sum` | `GET /api/cache`: 200, answers | `cache usage`: 0, answers |
| CDN | `shared::cdn::listing`, `cdn::effective`, `cdn::parse_rows` | `GET /api/cdn`: 200, answers<br>`POST /domains/domain-add`: 400, checks input | `cdn list`: 0, answers<br>`cdn add\|remove\|on\|off <domain>`: in help, changes state, not called |
| CH-DOWNLOAD | `cachehamster::Dl` | - | `cachehamster status`: 0, answers<br>`cachehamster cached`: 0, answers<br>`cachehamster fetch-check http://deb.debian.org/`: 1, needs DNS<br>`cachehamster daemon`: runs |
| CH-JOBS | `cachehamster::act`, `ui::hamster` | `POST /api/cachehamster/{op}`: 200, answers<br>`POST /cachehamster/add`: 400, checks input<br>`POST /cachehamster/cancel`: 400, checks input<br>`POST /cachehamster/remove`: 400, checks input<br>`POST /cachehamster/start`: 400, checks input | `cachehamster add\|start\|cancel\|remove\|status`: in help, changes state, not called |
| CH-STEAM | `cachehamster::act`, `Cm::login` | `POST /cachehamster/logout`: 303, answers | `cachehamster login-begin\|login-poll\|login-cancel\|logout\|library\|lookup\|evict\|steam-check\|healthcheck`: in help, changes state, not called |
| CLI | - | - | `help`: 0, answers (4 roles, 10 groups)<br>`ui daemon`, `watchdog daemon`: runs |
| CLOCK | `shared::clock` | `GET /api/system/time`: 200, answers | `system time`: 0, answers |
| CONFIG-READ | `config::Settings::view`, `config::Settings::describe`, `config::effective` | `GET /api/settings`: 200, answers<br>`POST /api/settings`: 200, answers<br>`GET /api/settings/schema`: 200, answers | `config show HTTPS_ENABLED`: 0, answers<br>`config schema HTTPS_ENABLED`: 0, answers |
| CONFIG-WRITE | `ui::save_settings`, `ui::commit`, `ui::check_change` | `GET /api/settings`: 200, answers<br>`POST /api/settings`: 200, answers<br>`POST /setup/save`: 303, answers | `config validate HTTPS_ENABLED=true`: 0, answers |
| CONTAINERS | `shared::docker::members`, `Member::wanted`, `stack::set_wanted` | `POST /api/container/{service}`: 422, checks input<br>`POST /api/restart-ui`: 204, answers<br>`POST /api/service/{container}/{program}/{action}`: 404, needs Docker<br>`GET /api/status`: 200, answers<br>`GET /api/watchdog/programs`: 502, needs Docker | `system status`: 1, needs Docker<br>`system programs`: 1, needs Docker<br>`system container <service> start\|stop`: in help, changes state, not called<br>`system service <container> <program> restart\|reload`: in help, changes state, not called<br>`system ui restart`: in help, changes state, not called |
| DHCP-KEA | `dhcp::kea_state`, `ui::dhcp_action`, `dhcp::main_subnet_settings` | `GET /api/dhcp`: 503, needs Kea mode<br>`POST /dhcp/lease-release`: 400, checks input<br>`POST /dhcp/option-add`: 400, checks input<br>`POST /dhcp/option-remove`: 400, checks input<br>`POST /dhcp/static-add`: 400, checks input<br>`POST /dhcp/static-remove`: 400, checks input<br>`POST /dhcp/subnet-add`: 400, checks input<br>`POST /dhcp/subnet-remove`: 400, checks input<br>`POST /dhcp/subnet-update`: 400, checks input | `dhcp state`: 1, needs Kea mode<br>`dhcp do <subnet-add\|subnet-update\|subnet-remove\|subnet-option-add\|subnet-option-remove\|static-add\|static-remove\|lease-release> field=value`: in help, changes state, not called |
| DHCP-MODE | `ui::dhcp_action`, `ui::commit` | `GET /api/settings`: 200, answers<br>`POST /api/settings`: 200, answers<br>`POST /dhcp/ddns`: 303, answers<br>`POST /dhcp/mode`: 303, answers<br>`POST /dhcp/proxy`: 303, answers<br>`POST /dhcp/relay`: 303, answers | `dhcp do <dhcp-mode\|dhcp-ddns\|dhcp-proxy\|dhcp-relay> field=value`: in help, changes state, not called |
| DHCP-PROBE | `dhcp::dhcp_probe::run`, `ui::dhcp_check`, `watchdog::dhcp_probe` | `POST /dhcp/check`: 500, needs Docker<br>`POST /api/watchdog/dhcp-probe`: 502, needs Docker | `dhcp probe`: in help, changes state, not called<br>`ui dhcp-probe`: in help, changes state, not called |
| DHCP-RENDER | `ui::render_now`, `render::all`, `ui::render_preview` | `GET /api/apply/plan`: 200, answers<br>`GET /api/apply/preview`: 200, answers | `system plan`: 0, answers<br>`system render dns`: 0, answers |
| DHCP-SNAPSHOT | `dhcp::kea_snapshots`, `snapshot::Store::rows`, `dhcp::kea_rollback` | `GET /api/kea-snapshots`: 200, answers<br>`POST /dhcp/kea-rollback`: 400, needs Kea mode | `dhcp kea-snapshots`: 0, answers<br>`dhcp kea-rollback <snapshot-id>`: in help, changes state, not called |
| DHCP-STATS | `dhcp::kea_stats` | `GET /api/dhcp-stats`: 503, needs Kea mode | `dhcp stats`: 1, needs Kea mode |
| DNS-CACHEFLUSH | `dns::peer::flush_zone`, `pdns::Api::flush` | `POST /api/dns/flush`: 502, needs PowerDNS | `dns flush [zone]`: in help, changes state, not called |
| DNS-DNSSEC | `dns::fetch_chain`, `dns::wire::key_ds`, `recursor_conf::nta_zones`, `pdns::Api::secure` | `GET /api/dns/dnssec`: 200, answers | `dns dnssec`: 0, answers |
| DNS-LANDOMAINS | `ui::dns_action` | `POST /domains/lan-domain-add`: 400, checks input<br>`POST /domains/lan-domain-main`: 400, checks input<br>`POST /domains/lan-domain-remove`: 400, checks input | `dns do <lan-domain-add\|lan-domain-remove\|lan-domain-main> field=value`: in help, changes state, not called |
| DNS-OPTIONS | `ui::dns_action` | `POST /domains/aaaa-filter`: 303, answers<br>`POST /domains/ddns-unsigned`: 303, answers<br>`POST /domains/query-log`: 303, answers<br>`POST /domains/secondary-ns`: 303, answers<br>`POST /domains/secondary-ns-auto`: 303, answers | `dns do <aaaa-filter\|query-log\|ddns-unsigned\|secondary-ns-switch\|secondary-ns-auto> enabled`: in help, changes state, not called |
| DNS-PDNSAPI | `dns::peer::api_report`, `pdns::Api::statistics`, `pdns::Api::add_stats` | `GET /api/dns/api-check`: 200, answers<br>`GET /api/dns/stats`: 200, answers | `dns api-check`: 1, needs PowerDNS<br>`dns stats`: 1, needs PowerDNS |
| DNS-QUERY | `dns::wire::query`, `dns::query` | `GET /api/dns/query`: 400, checks input | `dns query steamcontent.com A`: 1, needs network |
| DNS-RECORDS | `dns::lan_view`, `dns::own_rrsets` | `GET /api/dns/api-check`: 200, answers<br>`POST /api/dns/flush`: 502, needs PowerDNS<br>`GET /api/dns/query`: 400, checks input<br>`GET /api/dns/records`: 200, answers<br>`GET /api/dns/soa-probe`: 400, checks input<br>`GET /api/dns/stats`: 200, answers<br>`GET /api/dns/tsig`: 200, answers<br>`POST /api/dns/zones/ensure`: 200, answers<br>`POST /domains/domain-add`: 400, checks input<br>`POST /domains/domain-remove`: 303, answers<br>`POST /domains/domain-toggle`: 303, answers<br>`POST /domains/ptr-add`: 400, checks input<br>`POST /domains/ptr-remove`: 400, checks input<br>`POST /domains/record-add`: 400, checks input<br>`POST /domains/record-remove`: 400, checks input | `dns do <lan-add\|lan-remove\|ptr-add\|ptr-remove> field=value`: in help, changes state, not called<br>`dns records`: 1, needs PowerDNS<br>`dns soa-probe lancache-ng.lan auth`: 1, needs PowerDNS |
| DNS-RENDER | `ui::render_now`, `render::all`, `ui::render_preview` | `GET /api/apply/plan`: 200, answers<br>`GET /api/apply/preview`: 200, answers | `system plan`: 0, answers<br>`system render dns`: 0, answers |
| DNS-SECONDARY | `ui::secondary_action` | `POST /api/secondary/register`: 422, checks input<br>`POST /api/secondary/{name}/address`: 404, needs a secondary<br>`POST /api/secondary/{name}/ns-add`: 404, needs a secondary<br>`POST /api/secondary/{name}/ns-remove`: 404, needs a secondary<br>`POST /api/secondary/{name}/remove`: 500, needs PowerDNS<br>`POST /api/secondary/{name}/rotate`: 404, needs a secondary<br>`GET /api/dns/health` (dns REST of a secondary): 503, needs the dns server | `dns sync-check`: 1, needs PowerDNS<br>`dns secondary <name> <remove\|rotate\|health\|address\|ns-add\|ns-remove\|register>`: in help, changes state, not called<br>`ui registration-token`: 0, answers |
| DNS-SNAPSHOT | `dns::zone_snapshots`, `snapshot::Store::rows`, `dns::rollback` | `GET /api/zone-snapshots`: 200, answers<br>`POST /domains/zone-rollback`: 400, checks input | `ui zone-snapshots`: 0, answers<br>`ui zone-rollback <zone> <snapshot-id>`: in help, changes state, not called |
| DNS-SYNC | `dns::zone_overview`, `dns::secondary_health`, `dns::check_peer` | `GET /api/dns/soa-probe`: 400, checks input<br>`POST /api/secondary/{name}/health`: 404, needs a secondary<br>`GET /api/zones/overview`: 500, needs PowerDNS | `dns sync-check`: 1, needs PowerDNS<br>`dns follow-once`: in help, changes state, not called<br>`dns daemon`: runs |
| DNS-TSIG | `ui::rotate_tsig`, `dns::tsig_state`, `secret::states` | `POST /domains/tsig-rotate`: 303, answers | `dns do tsig-rotate`: in help, changes state, not called<br>`dns tsig`: 1, needs PowerDNS |
| DNS-ZONES | `dns::zone_overview`, `dns::ensure_zones`, `ui::apply_all` | `POST /api/dns/zones/ensure`: 200, answers<br>`GET /api/zones/overview`: 500, needs PowerDNS | `dns zones`: 1, needs PowerDNS |
| DOCKER | `shared::docker::engine_check`, `Api::version`, `Api::stack` | `GET /api/system/docker`: 200, answers | `system docker`: 1, needs Docker |
| HEALTH | `dns::healthcheck`, `dns::query`, `cachehamster::daemon_alive` | `GET /api/status`: 200, answers<br>`GET /healthz`: 200, answers | `ui healthcheck`: 1, needs the ui health port<br>`watchdog healthcheck`: 0, answers<br>`dns healthcheck`: 1, needs the dns container<br>`cachehamster healthcheck`: 0, answers |
| LOGS | `shared::access::program_logs`, `access::tail_lines`, `ui::logs_save` | `GET /api/logs`: 200, answers<br>`POST /logs/save`: 303, answers | `system render dns`: 0, answers<br>`logs`: 0, answers |
| NTP | `shared::ntp::status`, `shared::ntp::tracking`, `ui::chrony_tracking` | `GET /api/ntp`: 200, answers<br>`GET /api/ntp/tracking`: 502, needs chrony | `ntp check`: 1, needs chrony<br>`ntp tracking`: 1, needs chrony |
| PROXY-CERTS | `render::issue_certs`, `render::wanted_leaves`, `shared::cert::state` | `GET /api/proxy/certs`: 200, answers<br>`POST /api/proxy/certs/renew`: 200, answers | `proxy certs`: 0, answers |
| PROXY-OFFLINE | `nginx_conf::origin_offline`, `nginx_conf::set_origin_down`, `watchdog::origin_round`, `watchdog::origin_probe` | `POST /api/proxy/offline`: 200, changes state<br>`GET /api/watchdog/origin-probe`: 200, answers | `config set CACHE_OFFLINE_MODE=auto\|online\|offline`: 0, changes state<br>`watchdog origin-probe`: 0, answers |
| PROXY-LOG | `shared::access::summary`, `access::stats`, `access::tail` | `GET /api/proxy-log`: 200, answers | `proxy log`: 0, answers |
| PROXY-RENDER | `ui::render_now`, `render::all`, `ui::render_preview` | `GET /api/apply/plan`: 200, answers<br>`GET /api/apply/preview`: 200, answers<br>`GET /api/proxy/psl`: 200, answers | `system plan`: 0, answers<br>`system render dns`: 0, answers<br>`proxy psl steamcontent.com`: 0, answers |
| PROXY-STATUS | `shared::nginx_conf::live` | `GET /api/proxy-status`: 500, needs nginx | `proxy status`: 1, needs nginx |
| SECRETS | `shared::secret`, `secret::states` | `GET /api/secrets`: 200, answers | `secret list`: 0, answers |
| STACK-STATE | `stack::state_capture` | `GET /api/stack/snapshots`: 200, answers<br>`POST /api/stack/snapshots/restore`: 400, checks input<br>`POST /api/stack/snapshots/save`: 500, needs PowerDNS | `system snapshot list`: 0, answers<br>`system snapshot save\|restore <id>`: in help, changes state, not called |
| STATS | `ui::rrd`, `ui::sample_round` | `GET /api/stats`: 200, answers<br>`POST /api/stats/sample`: 200, answers<br>`GET /api/stats/snmp`: 200, answers<br>`GET /stats/graph/{name}`: 400, checks input | `stats list`: 0, answers<br>`stats graph load 1h /tmp/g.png`: 1, needs a recorded sample<br>`stats snmp-check`: 1, needs snmpd<br>`stats sample`: in help, changes state, not called |
| UI-AUTH | `ui::auth`, `ui::password`, `ui::save_settings` | `GET /api/csrf`: 200, answers<br>`GET /api/settings`: 200, answers<br>`POST /api/settings`: 200, answers<br>`POST /setup/password`: 400, checks input | `ui password [user]`: in help, changes state, not called<br>`ui hash-password` (password on stdin): 0, answers<br>`ui encode-password-hash` (hash on stdin): 0, answers |
| UI-I18N | `ui::lang_files`, `ui::lang_report`, `ui::tr` | `GET /api/ui/lang`: 200, answers | `ui lang`: 0, answers |
| UI-SERVER | - | `GET /favicon.ico`: 200, answers<br>`GET /healthz`: 200, answers<br>`GET /static/admin.css`: 200, answers<br>`GET /static/logo-icon.png`: 200, answers | `ui healthcheck`: 1, needs the ui health port |
| UI-VIEW | `ui::table`, `ui::compile`, `ui::template_report` | `GET /`: 200, answers<br>`GET /api/ui/routes`: 200, answers<br>`GET /api/ui/templates`: 200, answers<br>`GET /cachehamster`: 200, answers<br>`GET /dhcp`: 200, answers<br>`GET /domains`: 200, answers<br>`GET /logs`: 200, answers<br>`GET /setup`: 200, answers<br>`GET /stats`: 200, answers | `ui routes`: 0, answers<br>`ui templates`: 0, answers |
| WD-CHECKS | `watchdog::checks`, `watchdog::api_check` | `GET /api/alarms`: 200, answers<br>`GET /api/watchdog/check`: 200, answers<br>`GET /api/watchdog/processed`: 502, needs syslog-ng | `watchdog alarms`: 0, answers<br>`watchdog check`: 1, needs syslog-ng<br>`watchdog processed`: 1, needs syslog-ng |
| WD-HEAL | `watchdog::containers`, `Memory::restart_allowed`, `watchdog::converge` | `GET /api/alarms`: 200, answers<br>`POST /api/watchdog/converge/{service}`: 502, needs Docker<br>`POST /api/watchdog/exec/{key}/{owner}`: 404, names an unknown exec row | `watchdog alarms`: 0, answers<br>`watchdog converge <service>`: in help, changes state, not called |
| WD-TIDY | `watchdog::retention::older`, `watchdog::purge_cache`, `watchdog::check_cache_header` | `POST /api/watchdog/{op}`: 200, answers | `watchdog purge-cache\|prune-logs\|pack-logs\|wipe-cache\|check-cache-header [--dry-run]`: in help, changes state, not called |

## Howto audit this file

The audit procedure of this file is `docs/policy/howto-audit-documentation.md`.
