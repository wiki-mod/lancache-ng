#!/bin/bash
# start.sh d|a <MB> : VM starten; LAN ist ein privates Segment zwischen beiden VMs
v=$1; m=$2; case $v in d) n=1 b=debian ;; a) n=2 b=alpine ;; u) n=3 b=ubuntu ;; b) n=4 b=alpine ;; e) n=5 b=debian ;; esac; cd /vm || exit
[ -f $v.qcow2 ] || qemu-img create -q -f qcow2 -F qcow2 -b $b.qcow2 $v.qcow2 30G
exec qemu-system-x86_64 -name vm-$v -machine q35 -accel tcg,thread=multi -cpu max -smp 6 -m $m -nographic -monitor unix:/vm/$v.mon,server,nowait -serial file:/vm/$v.console -display none \
 -drive file=$v.qcow2,if=virtio,cache=unsafe,discard=unmap -drive file=seed-$v.iso,media=cdrom,readonly=on \
 -netdev user,id=n0,hostfwd=tcp:127.0.0.1:220$n-:22 -device virtio-net-pci,netdev=n0,mac=52:54:00:00:0$n:01 \
 -netdev socket,id=n1,mcast=230.0.0.1:1234,localaddr=127.0.0.1 -device virtio-net-pci,netdev=n1,mac=52:54:00:00:0$n:02
