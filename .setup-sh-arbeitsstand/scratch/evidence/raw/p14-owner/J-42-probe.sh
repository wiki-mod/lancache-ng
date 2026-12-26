# Probe J-42: Docker und Compose da, Buildx fehlt; je Paketmanager nachgestellt. $1 = alt|neu
. /funktionen.sh /w/setup.sh
install_missing_tools() { :; }; install_secret_generator_tools() { :; }; ensure_docker_userland_proxy() { :; }; dnf() { echo "dnf $*"; [[ $* != *docker-buildx* ]] || touch /da; }; apt_install() { echo "apt $*"; touch /da; }; apt-get() { :; }
pacman() { echo "pacman $*"; touch /da; }; apk() { echo "apk $*"; touch /da; }
os_release_field() { echo fedora; }; apt_package_available() { [[ $1 = "$HAT" ]]; }
docker() { case "$1 ${2:-}" in "buildx version") [[ -e /da ]] || { echo "docker: 'buildx' is not a docker command."; return 1; }; echo v0.20 ;; "compose version") echo v2 ;; esac; }
eval "$(grep -E '^(APT|APK|PACMAN|DOCKER)_[A-Z_]+=' /w/setup.sh)"
for m in "apt-get docker-buildx" "apt-get nichts" "dnf -" "pacman -" "apk -"; do rm -f /da; read -r M HAT <<< "$m"; host_package_manager() { echo "$M"; }
  echo "== $m"; ( ensure_stack_requirements_installed; require_docker_buildx "read images" ) 2>&1 | grep -vE 'announce|^$' ; echo "rc ${PIPESTATUS[0]}"; done
echo "== alles da"; touch /da; ( ensure_stack_requirements_installed ) 2>&1; echo "rc $?"
