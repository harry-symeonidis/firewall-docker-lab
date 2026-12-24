#!/bin/bash
# Runs the FortiGate-VM inside this container.
#
# port1 (WAN) and port2 (LAN) are bridged onto the container's two Docker networks and take over
# the addresses Docker gave the container there. Until the FortiGate has accepted its day-0
# configuration, it boots with a config drive, the way Fortinet documents cloud-init for KVM.
set -euo pipefail

DATA=/var/lib/fortigate
RUN=/run/fortigate
SECRET=/run/secrets/fgt_admin_password
# The licence allows one vCPU and 2 GB of memory
QEMU_MEMORY=2048

: "${FGT_WAN_IP:?}" "${FGT_LAN_IP:?}" "${LAN_PROBE_IP:?}" "${WAN_GATEWAY:?}"

log() { echo "[fortigate] $*"; }
die() { echo "[fortigate] ERROR: $*" >&2; exit 1; }

[ -c /dev/kvm ] || die "/dev/kvm is missing. The FortiGate needs KVM: see the README's requirements."
[ -s "$SECRET" ] || die "FGT_ADMIN_PASSWORD is empty: set it in .env"
mkdir -p "$DATA" "$RUN"
rm -f "${RUN:?}"/*

# The FortiGate image, extracted once from the zip Fortinet publishes (or a bare qcow2)
if [ ! -s "$DATA/fortios.qcow2" ]; then
    shopt -s nullglob
    zips=(/images/FGT_VM64_KVM*.zip)
    qcows=(/images/*.qcow2)
    if [ ${#zips[@]} -gt 0 ]; then
        zip=${zips[0]}
        case "$zip" in
            *-v7.2.0.*) ;;
            *) log "WARNING: $(basename "$zip") is not FortiOS 7.2.0, which this lab is built for" ;;
        esac
        disk=$(unzip -Z1 "$zip" | grep -i '\.qcow2$' | head -n 1) || die "No .qcow2 inside $(basename "$zip")"
        log "Extracting $disk from $(basename "$zip")"
        unzip -p "$zip" "$disk" > "$DATA/fortios.qcow2.tmp"
    elif [ ${#qcows[@]} -gt 0 ]; then
        log "Copying $(basename "${qcows[0]}")"
        cp "${qcows[0]}" "$DATA/fortios.qcow2.tmp"
    else
        die "No FortiGate image found. Put FGT_VM64_KVM-v7.2.0.F-build1157-FORTINET.out.kvm.zip in the images folder."
    fi
    mv "$DATA/fortios.qcow2.tmp" "$DATA/fortios.qcow2"
fi

# The FortiGate's disks: its system disk as an overlay, so the extracted image stays untouched, and
# an empty log disk
if [ ! -f "$DATA/boot.qcow2" ]; then
    qemu-img create -q -f qcow2 -F qcow2 -b fortios.qcow2 "$DATA/boot.qcow2"
    qemu-img create -q -f qcow2 "$DATA/log.qcow2" 8G
    rm -f "$DATA/day0-applied"
fi

# Finds the interface holding an address, and prints "<interface> <address>/<prefix>"
interface_of() {
    ip -o -4 addr show | awk -v ip="$1" '{ split($4, a, "/"); if (a[1] == ip) { print $2, $4; exit } }'
}
read -r wan_if wan_cidr < <(interface_of "$FGT_WAN_IP") || die "No interface holds $FGT_WAN_IP"
read -r lan_if lan_cidr < <(interface_of "$FGT_LAN_IP") || die "No interface holds $FGT_LAN_IP"

# Hands an interface's network to the FortiGate: a bridge joins it to a tap for QEMU, and the
# container gives up its address there
plumb() {
    local interface=$1 tap=$2 bridge=$3
    ip addr flush dev "$interface"
    ip tuntap add dev "$tap" mode tap
    ip link add "$bridge" type bridge
    ip link set "$interface" master "$bridge"
    ip link set "$tap" master "$bridge"
    ip link set "$tap" up
    ip link set "$bridge" up
}
plumb "$wan_if" tap-wan br-wan
plumb "$lan_if" tap-lan br-lan
# An address of the container's own on the LAN, from which it checks that the FortiGate is up
ip addr add "$LAN_PROBE_IP/${lan_cidr#*/}" dev br-lan

# QEMU's options are comma-separated. The CPU hides RDSEED: on some processors it can return zeros
# while reporting success, and FortiOS 7.2.0 then stalls at "Starting system maintenance..." for
# good.
# shellcheck disable=SC2054
qemu=(
    qemu-system-x86_64 -name fortigate
    -machine pc,accel=kvm -cpu host,-rdseed -smp 1 -m "$QEMU_MEMORY"
    -drive "file=$DATA/boot.qcow2,if=virtio,format=qcow2"
    -drive "file=$DATA/log.qcow2,if=virtio,format=qcow2"
    # port1 then port2: FortiOS numbers its ports in PCI order
    -netdev tap,id=wan,ifname=tap-wan,script=no,downscript=no
    -device virtio-net-pci,netdev=wan,mac=02:fd:00:00:00:01,romfile=
    -netdev tap,id=lan,ifname=tap-lan,script=no,downscript=no
    -device virtio-net-pci,netdev=lan,mac=02:fd:00:00:00:02,romfile=
    -display none
    -chardev "socket,id=console,path=$RUN/console.sock,server=on,wait=off,logfile=$RUN/console.log"
    -serial chardev:console
    -monitor "unix:$RUN/monitor.sock,server=on,wait=off"
)

if [ ! -f "$DATA/day0-applied" ]; then
    drive=$(mktemp -d)
    mkdir -p "$drive/openstack/latest"
    FGT_WAN_CIDR=$wan_cidr FGT_LAN_CIDR=$lan_cidr render-day0 > "$drive/openstack/latest/user_data"
    xorriso -as mkisofs -quiet -R -r -V config-2 -o "$RUN/day0.iso" "$drive"
    rm -rf "$drive"
    # shellcheck disable=SC2054
    qemu+=(-drive "file=$RUN/day0.iso,media=cdrom,if=ide,format=raw,readonly=on")
    log "First start: the day-0 configuration goes in on a config drive"
fi

# Marks the container healthy once the GUI answers. On the first start it also signs in, which
# proves the FortiGate took its day-0 configuration, and then drops the config drive.
watch_ready() {
    local url="http://$FGT_LAN_IP" jar="$RUN/cookies"
    # Quietly, so the boot on the console stays readable in the log
    until curl -fs -o /dev/null -m 5 "$url/login"; do sleep 5; done
    if [ ! -f "$DATA/day0-applied" ]; then
        curl -sS -o /dev/null -m 10 -c "$jar" --data-urlencode "username=admin" \
            --data-urlencode "secretkey@$SECRET" "$url/logincheck" || true
        if ! grep -q APSCOOKIE "$jar" 2>/dev/null; then
            log "ERROR: the FortiGate answers but refuses the admin password, so it did not take its day-0 configuration. See the README's troubleshooting."
            return
        fi
        curl -sS -o /dev/null -m 10 -b "$jar" "$url/logout" || true
        rm -f "$jar" "$RUN/day0.iso"
        touch "$DATA/day0-applied"
        log "Day-0 configuration applied"
    fi
    touch "$RUN/ready"
    log "FortiGate is ready"
}

# Called by the trap below, when Docker stops the container
# shellcheck disable=SC2329
shutdown() {
    log "Shutting the FortiGate down"
    echo system_powerdown | socat - "UNIX-CONNECT:$RUN/monitor.sock" >/dev/null 2>&1 || true
    for _ in $(seq 60); do
        kill -0 "$qemu_pid" 2>/dev/null || exit 0
        sleep 1
    done
    log "No clean shutdown after 60 seconds; stopping QEMU"
    kill "$qemu_pid" 2>/dev/null || true
    exit 0
}

log "Starting FortiGate: port1 $wan_cidr (WAN), port2 $lan_cidr (LAN)"
"${qemu[@]}" &
qemu_pid=$!
trap shutdown TERM INT

# The serial console in the container's log, so "docker compose logs" shows the boot
tail -n +1 -F "$RUN/console.log" 2>/dev/null &
watch_ready &

wait "$qemu_pid"
die "QEMU exited"
