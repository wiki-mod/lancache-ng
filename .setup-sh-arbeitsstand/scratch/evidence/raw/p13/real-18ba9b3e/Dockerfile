FROM mirror.gcr.io/library/debian:13
RUN apt-get update && apt-get install -y --no-install-recommends systemd systemd-sysv dbus curl ca-certificates sudo iproute2 iputils-ping procps && rm -rf /var/lib/apt/lists/* \
 && systemctl mask systemd-udevd.service systemd-udev-trigger.service systemd-modules-load.service systemd-sysctl.service getty.target console-getty.service systemd-logind.service sys-kernel-debug.mount sys-kernel-tracing.mount sys-kernel-config.mount systemd-remount-fs.service
STOPSIGNAL SIGRTMIN+3
CMD ["/sbin/init"]
