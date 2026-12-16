# C008 Nachsuche 8 (Befehl): im Main-Checkout, nur lesend
git grep -n -E 'LISTEN_IP|ROLE_DNS_IP|ROLE_DNS_HTTPS_IP' origin/current_dev -- . ':!setup.sh'
