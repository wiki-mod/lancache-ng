#!/bin/bash
# U-04 Proben; $1 = setup.sh unter Test
set -uo pipefail
S="$1"; R=/w/src
mkdir -p "$R/.github/yaml" "$R/deploy/prod" /w/t /w/shim
cp /p/sot.yml "$R/.github/yaml/build-manifest.yml"
cp /p/prod-compose.yml "$R/deploy/prod/docker-compose.yml"
# A-5: ensure_default_install_dir steht jetzt nach dem Zweig ohne Befehl;
# lib = alles vor dem Alias-Mapping plus die beiden Ladeaufrufe
n=$(grep -n '^# What: maps old command spellings' "$S" | head -1 | cut -d: -f1)
{ head -n "$((n-1))" "$S"; printf 'load_script_dir_sot\nensure_default_install_dir\n'; } > "$R/lib.sh"; cp "$S" "$R/setup.sh"
cd "$R" || exit 1
LS() { bash -c "source /w/src/lib.sh; set +e; $1" 2>&1; }
snap() { find /etc /opt /usr /var /run /root -xdev -printf '%p %s %m %T@\n' 2>/dev/null | sort | sha256sum | cut -c1-16; }

echo "=== J-09 Plattform je uname -m (Funktion)"
for a in x86_64 aarch64 armv7l riscv64 mips; do
  r=$(LS "uname() { echo $a; }; assert_prebuilt_image_platform_supported; echo rc=\$?")
  printf '  %-8s %s\n' "$a" "$(tr '\n' ' ' <<<"$r")"
done

echo "=== J-09 install-requirements mit uname-Shim riscv64 (root, Dateibaum)"
printf '#!/bin/sh\necho riscv64\n' > /w/shim/uname; chmod +x /w/shim/uname
b=$(snap); out=$(PATH=/w/shim:$PATH bash setup.sh install-requirements </dev/null 2>&1); rc=$?; a=$(snap)
printf '  rc=%s baum_gleich=%s\n' "$rc" "$([[ "$a" = "$b" ]] && echo ja || echo NEIN)"
printf '%s\n' "$out" | tail -3 | sed 's/^/    /'

echo "=== J-42 os-release-Varianten"
cp -a /etc/os-release /w/t/os-release.orig 2>/dev/null
osr() { printf '%s' "$1" > /w/t/osr; }
mkdir -p /usr/lib
run_os() {
  r=$(LS 'printf "ID=%s ID_LIKE=%s VERSION_CODENAME=%s\n" "$(os_release_field ID)" "$(os_release_field ID_LIKE)" "$(os_release_field VERSION_CODENAME)"')
  printf '  %-34s %s\n' "$1" "$r"
}
rm -f /etc/os-release /usr/lib/os-release
printf 'ID=debian\nVERSION_CODENAME=trixie\n' > /etc/os-release; run_os "nur /etc, ohne Quotes"
printf 'ID="ubuntu"\nID_LIKE="debian"\nVERSION_CODENAME=noble\n' > /etc/os-release; run_os "nur /etc, doppelte Quotes, ID_LIKE"
printf "ID='linuxmint'\nID_LIKE='ubuntu debian'\n" > /etc/os-release; run_os "nur /etc, einfache Quotes"
rm -f /etc/os-release; printf 'ID=arch\n' > /usr/lib/os-release; run_os "nur /usr/lib"
printf 'ID=alpine\n' > /etc/os-release; run_os "beide (/etc gewinnt)"
rm -f /etc/os-release /usr/lib/os-release; run_os "keine Datei"
cp -a /w/t/os-release.orig /etc/os-release 2>/dev/null

echo "=== J-42 Hinweistext je Paketmanager (docker buildx fehlt)"
for m in apt-get dnf yum pacman apk none; do
  r=$(LS "docker() { echo 'unknown command: buildx'; return 125; }; host_package_manager() { echo $m; }; require_docker_buildx 'pull the images'; echo rc=\$?")
  printf '  %-7s %s\n' "$m" "$(tr '\n' ' ' <<<"$r" | cut -c1-230)"
done

echo "=== J-42 Docker da, Buildx fehlt -> Installation (Stubs)"
for m in apk pacman dnf apt-get apt-get-leer; do
  pm=${m%-leer}; leer=0; [[ "$m" = *-leer ]] && leer=1
  r=$(LS "BX=0; docker() { case \"\${1:-} \${2:-}\" in 'buildx version') [ -f /w/t/bx ] && { echo 'buildx v0.20'; return 0; }; echo 'unknown command: buildx'; return 125;; *) return 0;; esac; }
    rm -f /w/t/bx; host_package_manager() { echo $pm; }
    assert_prebuilt_image_platform_supported() { :; }; install_missing_tools() { :; }; install_health_gate_tools() { :; }; install_secret_generator_tools() { :; }
    command_available() { return 0; }; compose_v2_version() { echo 'v2.30'; }; ensure_docker_userland_proxy() { :; }; verify_docker_installation() { :; }
    install_packages() { echo \"INSTALL \$*\"; touch /w/t/bx; }; install_docker_rpm() { echo \"RPM \$*\"; touch /w/t/bx; }; announce_install() { echo \"ANNOUNCE \$*\"; }
    apt-get() { echo \"APT-GET \$*\"; }; apt_buildx_package() { [ $leer = 1 ] || echo docker-buildx-plugin; }; apt_install() { echo \"APT_INSTALL \$*\"; touch /w/t/bx; }
    ensure_stack_requirements_installed; echo rc=\$?")
  printf '  %-12s %s\n' "$m" "$(tr '\n' '|' <<<"$r" | cut -c1-330)"
done

echo "=== J-35 Befehle ohne root (uid 65534), Dateibaum"
mkdir -p /opt/lancache-ng/prod /w/pri /w/sec/secondary/s1
for c in "install" "install-requirements" "update /w/pri" "auto-update /w/pri" "backup /w/pri" "restore /w/x.tar.gz /w/pri" \
         "secondary --name s1" "update-ip /w/pri" "configure-upstream-dns /w/pri" "reset-to-last-known-good-config stack /w/pri" \
         "reset-sign-in /w/pri" "converge-reconcile /w/pri" "converge-tick /w/pri" "openrc-loop converge /w/pri" \
         "debug /w/pri" "compose /w/pri ps" "create-logs-for-issue /w/pri" "list-prompts" "--help" "update --help" "install --help" "update-ip help" "secondary --help" "secondary -h" "secondary --name s1 --help" "secondary --name s1 -h"; do
  b=$(snap); out=$(timeout 20 su -s /bin/bash nobody -c "cd /w/src && bash setup.sh $c </dev/null" 2>&1); rc=$?; a=$(snap)
  printf '  %-46s rc=%-3s baum=%s | %s\n' "$c" "$rc" "$([[ "$a" = "$b" ]] && echo gleich || echo ANDERS)" "$(grep -m1 -o 'must be run as root[^)]*)\|No LanCache-NG stack[^.]*\|Usage[^.]*\|Cannot[^.]*\|ERROR[^.]*' <<<"$out" | head -1 | cut -c1-90)"
done

echo "=== J-35 falsche Rolle: Secondary-Verzeichnis, als root"
D=/w/sec/s1; mkdir -p "$D"; cp /p/prod-compose.yml "$D/docker-compose.yml"
role=$(LS 'prod_env_default DNS_REPLICATION_ROLE_SECONDARY')
printf 'DNS_REPLICATION_ROLE=%s\nDNS_SECONDARY_NAME=s1\nLISTEN_IP=192.0.2.5\nIP_HTTP=192.0.2.1\nUI_AUTH_PASSWORD_HASH=abc\nALLOW_INSECURE_UI=false\nAUTO_UPDATE_ENABLED=1\n' "$role" > "$D/.env"
for c in "update $D" "auto-update $D" "reset-sign-in --yes $D" "update-ip $D" "configure-upstream-dns $D"; do
  b=$(snap); e1=$(sha256sum < "$D/.env" | cut -c1-12); out=$(timeout 30 bash setup.sh $c </dev/null 2>&1); rc=$?; a=$(snap); e2=$(sha256sum < "$D/.env" | cut -c1-12)
  printf '  %-34s rc=%-3s baum=%s env=%s\n    %s\n' "$c" "$rc" "$([[ "$a" = "$b" ]] && echo gleich || echo ANDERS)" "$([[ "$e1" = "$e2" ]] && echo gleich || echo ANDERS)" "$(grep -m1 'secondary DNS node\|✗' <<<"$out" | cut -c1-200)"
done
