. /p/lib.sh; net
for v in alt neu; do echo "######## $v"; lab_new $v; env_std > $D/.env
g() { echo "-- $1"; f "host_unit_exists(){ return 1; }; host_stack_dirs(){ :; }; stack_unit_install_dir(){ :; }; $2"; echo "rc=$?"; }
g "Docker antwortet nicht, Primary" 'docker(){ echo weg; return 1; }; assert_primary_host_free'
g "Docker antwortet nicht, Secondary" 'docker(){ echo weg; return 1; }; assert_secondary_host_free ""'
g "kein Container" 'docker(){ :; }; container_compose_dirs(){ :; }; assert_primary_host_free; assert_secondary_host_free ""'
g "fremder Container, Secondary" 'docker(){ :; }; container_compose_dirs(){ echo "c1|/srv/x"; }; assert_secondary_host_free ""'
g "eigener Container" 'docker(){ :; }; mkdir -p /srv/eigen; container_compose_dirs(){ echo "c1|/srv/eigen"; }; assert_secondary_host_free /srv/eigen'
g "Secondary-Container, Primary" 'docker(){ :; }; container_compose_dirs(){ echo "c1|/srv/x"; }; install_dir_is(){ [[ $1 = secondary && $2 = /srv/x ]]; }; assert_primary_host_free'
g "Abfrage scheitert" 'docker(){ :; }; container_compose_dirs(){ return 7; }; assert_primary_host_free'
echo "-- Kanalwechsel, Kopie"; echo A=1 > $D/.env.local; echo x > $D/docker-compose.override.yml
sed -n '/^    ensure_channel_checkout "${dir}" "${target}"$/,/^    # What: the copied .env names/p' setup.sh | sed '1d;$d' > /w/teil
for e in .env .env.local; do rm -rf /w/n; mkdir -p /w/n/deploy/prod; f 'k(){ local install_dir='$D' dir=/w/n f; local -a files=("${CHANNEL_STACK_FILES[@]}"); _UPDATE_ENV_FILE='$D/$e'; '"$(cat /w/teil)"'
}; k'; echo "rc=$? $e: $(ls -A /w/n/deploy/prod | tr '\n' ' ')"; done; rm $D/.env.local
done
