# Nachsuche Block D: Begriffe aus E-0158 §2, nach Verhalten; Treffer je Funktion in setup.sh, andere Shell-/Rust-/YAML-Dateien gezählt
import re,subprocess
P=[('002',r'\[\$`|\$`"|metachar|unsafe|forbidden'),('004',r'-[fe] "?[^ ]*/\.env(\.local)?"? '),('007',r'DNS_UPSTREAM_(SERVERS|ZONES|UNSIGNED)[^ ]* DNS_UPSTREAM_'),
('008',r'\bawk\b.*(yaml|yml|SOT)|LANCACHE_SOT\}?"|\byq\b'),('010',r'dnsmasq-proxy.*(kea|relay)|kea.*dnsmasq-proxy'),('012',r'config --format json'),('014',r'override\.ya?ml'),
('018',r'\bsystemctl\b|\brc-service\b|\brc-update\b'),('019',r'apt-get|\b(dnf|yum) .*install|apk add|pacman -S'),('024',r'== \*\.|\*"\.\$|%\.|"\."'),('028',r'read -ra|IFS=,|tr , |//,/'),
('030',r'printf.*>&2|\$\{BOLD\}'),('034',r'^\s*(cat|tee)\b.*>\s*"|install -m|mv -f'),('039',r'/current\b|CHANNEL_LINK_NAME'),('049',r'stack_up|compose_stack_start|was_running'),
('058',r'\bcurl -|\bwget\b'),('059',r'http_post_json|http_code|http_status'),('062',r'buildx version|docker info'),('070',r'\bdaily\b|CALENDAR'),('071',r'github\.com'),('072',r'sha256:'),
('076',r'\[Yy\]|\byes\b\)|"y"|"yes"|--yes'),('081',r'OPENRC_INIT_DIR|_UNIT\}?" .*_UNIT'),('086',r'is_fixed_image_tag|sha-\*|v\[0-9\]|\^v'),('088',r'experimental|install_channel'),
('090',r'(registry|prefix)\}?/\$'),('093',r'LANCACHE_CHANNEL_PINS'),('122',r'refs/remotes/origin|origin/\$'),('124',r'PROD_COMPOSE%|PROD_STACK_DIR'),('136',r'ps (-a )?-q'),
('151',r'host_ipv4_addresses'),('166',r'─|rule_line'),('167',r'print_ip_block|print_upstream_block|Current configuration'),('171',r'die_convergence_kept_paused|finish_gated_change'),('172',r'archive_compressor|archive_path'),('180',r'exit %s|output_with_exit')]
S=open('setup.sh').read().split('\n'); m=[]; c='(Ablauf)'
for l in S:
    x=re.match(r'^(\w+)\(\) [\{\(]',l); c=x.group(1) if x else c; m.append(c)
    if re.match(r'^[\}\)]$',l): c='(Ablauf)'
for n,p in P:
    h={}
    for i,l in enumerate(S):
        if not l.lstrip().startswith('#') and re.search(p,l): h[m[i]]=h.get(m[i],0)+1
    o=subprocess.run(['git','grep','-cP',p,'--',':!setup.sh',':!.setup-sh-arbeitsstand',':!*.md',':!*.html',':!*.json',':!*.css',':!*.js'],capture_output=True,text=True).stdout.split()
    print(f'{n} `{p}`: '+', '.join(k+(f'×{v}' if v>1 else '') for k,v in h.items())+' || '+' '.join(o[:8]))
