lade(){ awk '/^[a-z_0-9]+\(\) ?[{(]/{p=1} p{print} /^[})]/{p=0}' "$1"; grep -aE '^(readonly )?(APT_|DOCKER_|PACMAN_|APK_)[A-Z_]*=' "$1"; }
lauf(){ local v=$1 m p idx
for m in apt-get dnf yum pacman apk; do for p in all compose buildx; do for idx in voll legacy leer; do for os in ubuntu fedora rhel; do
 echo "=== $m $p $idx $os"
 ( source <(lade /r/$v.sh)
 die(){ echo "DIE $*"; exit 1; }; print_warn(){ echo "W $*"; }; print_ok(){ echo "O $*"; }; print_step(){ :; }; print_error(){ echo "E $*"; }
 host_package_manager(){ echo $m; }; confirm(){ echo "Q $1"; }; os_release_field(){ case $1 in ID) echo $os;; *) echo noble;; esac; }
 command_available(){ return 0; }; install_missing_tools(){ :; }; host_unit_action(){ echo "U $*"; }; wait_for_docker_daemon(){ :; }; verify_docker_installation(){ echo verify; }
 apt_package_candidate_version(){ case $idx:$1 in voll:*) echo 5:29.0;; legacy:docker-compose) echo 2.26-1;; legacy:docker.io|legacy:docker-cli) echo 26;; leer:docker-compose) echo 1.29-1;; leer:docker.io) echo 20;; esac; }
 apt-get(){ echo "RUN apt-get $*"; }; dnf(){ echo "RUN dnf $*"; }; yum(){ echo "RUN yum $*"; }; yum-config-manager(){ echo "RUN ycm $*"; }; pacman(){ echo "RUN pacman $*"; }; apk(){ echo "RUN apk $*"; }; rpm(){ return 1; }; dpkg(){ echo amd64; }; curl(){ echo key; }; gpg(){ cat >/dev/null; }; docker(){ echo v1; }; systemctl(){ :; }
 install_docker_apt_repo(){ echo REPO; idx=voll; }
 set -euo pipefail; install_docker_parts $p ) 2>&1; echo "rc $?"
done; done; done; done
for m in apt-get dnf yum pacman apk; do echo "=== tools $m"; ( source <(lade /r/$v.sh); die(){ echo "DIE $*"; exit 1; }; print_warn(){ :; }; print_step(){ :; }; print_error(){ echo "E $*"; }; print_ok(){ :; }; host_package_manager(){ echo $m; }; confirm(){ :; }
 apt-get(){ echo "RUN apt-get $*"; [ "$FAIL" != "$1" ]; }; dnf(){ echo "RUN dnf $*"; [ -z "$FAIL" ]; }; yum(){ dnf "$@"; }; pacman(){ echo "RUN pacman $*"; }; apk(){ echo "RUN apk $*"; }
 for FAIL in "" update install; do ( install_packages grund jq dig || die "nicht installiert" ); echo "rc $?"; done ) 2>&1; done; }
lauf alt >/tmp/a; lauf neu >/tmp/n; wc -l /tmp/a /tmp/n; diff /tmp/a /tmp/n | grep '^[-+<>]' | sort | uniq -c | cut -c1-230; echo; sed -n 1,14p /tmp/n
