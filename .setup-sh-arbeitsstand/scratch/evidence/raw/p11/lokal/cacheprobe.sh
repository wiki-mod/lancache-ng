export PATH=$PATH:/usr/sbin; h() { for i in 1 2; do curl -s -o /dev/null -m 120 -D - --resolve $1:80:192.168.77.60 http://$1$2 | tr -d '\r' | grep -iE '^(HTTP|x-cache-status)' | tr '\n' ' '; echo; done; }
h ctldl.windowsupdate.com /msdownload/update/v3/static/trustedr/en/disallowedcertstl.cab
h ctldl.windowsupdate.com /msdownload/update/v3/static/trustedr/en/authrootstl.cab
cd /opt/lancache-ng/cache; find . -type f -printf '%p %s %u:%g %m\n'
