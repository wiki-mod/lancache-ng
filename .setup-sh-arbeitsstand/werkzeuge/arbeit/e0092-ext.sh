#!/bin/bash
# S4/S5 E-0092: lng.rs, SOT, Compose, CI, README zu DNS (nur lesend, Stand 37921576)
set -u
M=/opt/lancache_ng/maincheckout_current_dev_do_NOT_work_here
R=37921576e8fef2ac73365dc2116e254d421c20f8
O=/opt/lancache_ng/scratch/setup.sh/evidence/raw
L=/opt/lancache_ng/tmp/lng.rs
{
echo "## lng.rs (byte-gleich mit $R): LAN-Domain-, Zonen- und Upstream-Regeln, DNS-CLI"
grep -n -E '"localhost"|"invalid"|"arpa"|special name|reverse zone|fn lan_domain|fn upstream_zones|fn check_zone|is_valid_dns_name|fn dns_name|trim_end_matches\(.\.\.\)|to_ascii_lowercase\(\)|DNS_UPSTREAM_ZONES|DNS_UPSTREAM_UNSIGNED_ZONES|DNS_EXTRA_LAN_DOMAINS|not inside a forwarded|answered by LanCache' "$L" | cut -c1-200
} > "$O/e0092-ext-lng.txt"
{
echo "## Repo (Stand $R)"
echo "### build-manifest: DNS-Schlüssel (git grep)"
git -C "$M" grep -n -E -- '- (SETUP_DNS_PROBE_NAME|LOOPBACK_NETS|DHCP_DOMAIN|DNS_EXTRA_LAN_DOMAINS|DNS_UPSTREAM_[A-Z_]*|DNS_LOCAL_REVERSE_ZONES|RECURSOR_CONF_FILE)=' "$R" -- .github/yaml/build-manifest.yml | sed "s/^$R://"
echo "### docker-compose.yml: dns healthcheck (286-300)"
git -C "$M" show "$R:deploy/prod/docker-compose.yml" | awk 'NR>=286 && NR<=300 {print NR": "$0}'
echo "### CI: configure-upstream-dns, dns_upstream, dns_short_answer (git grep)"
git -C "$M" grep -n -E 'configure-upstream-dns|dns_upstream_|dns_short_answer|check_dns_upstream_or_restore' "$R" -- .github/scripts | sed "s/^$R://" | cut -c1-200 | head -40
echo "### README: Upstream, LAN-Domain, Reverse (grep)"
git -C "$M" show "$R:README.md" | grep -n -i -E 'configure-upstream-dns|external dns|upstream dns|lan domain|reverse zone|DNSSEC|unsigned' | cut -c1-200
} > "$O/e0092-ext-repo.txt"
