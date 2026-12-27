rm -rf /srv/t; git clone -q /srv/lng.git /srv/t -b cld/1683-setup-sh-owners 2>/dev/null; cd /srv/t; cp /neu.sh setup.sh; git -c user.name=p -c user.email=p@localhost commit -qam p; git tag v0.9.9
cp /cov/env /tmp/e; for t in "" v0.9.9 v0.8.8; do echo "== LANCACHE_IMAGE_TAG='$t'"; LANCACHE_IMAGE_TAG="$t" BASH_ENV=/cov/env bash /srv/t/setup.sh install < /dev/null 2>&1 | tail -4 | cut -c1-260; done
git tag v0.9.8; echo "== zwei Tags"; BASH_ENV=/cov/env bash /srv/t/setup.sh install < /dev/null 2>&1 | tail -4 | cut -c1-260; rm -rf /srv/t
