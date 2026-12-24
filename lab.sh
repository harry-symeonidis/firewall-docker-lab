#!/usr/bin/env bash
# firewall-docker-lab, for Linux and WSL.
#
#   ./lab.sh up        build and start the lab, and wait for the FortiGate
#   ./lab.sh down      stop and remove the containers; the FortiGate keeps its disk
#   ./lab.sh clean     remove everything the lab created, the FortiGate's disk included
#   ./lab.sh status    show the containers
#   ./lab.sh test      run the feature checks from the desktop
#   ./lab.sh logs      follow the FortiGate's console output
#   ./lab.sh console   attach to the FortiGate's serial console (Ctrl-] leaves)
set -euo pipefail
cd "$(dirname "$0")"

PROJECT=firewall-docker-lab

usage() {
    sed -n '4,10s/^# //p' "$0"
    exit "${1:-0}"
}

die() {
    echo "Error: $*" >&2
    exit 1
}

# A value from .env
setting() {
    sed -n "s/^$1=//p" .env 2>/dev/null | tail -n 1
}

random() {
    LC_ALL=C tr -dc 'A-HJ-NP-Za-km-z2-9' < /dev/urandom | head -c "$1" || true
}

check_docker() {
    command -v docker >/dev/null || die "Docker is not installed, or not on the PATH"
    docker info >/dev/null 2>&1 || die "Docker is not running, or this user may not use it"
    docker compose version >/dev/null 2>&1 || die "Docker Compose v2 ('docker compose') is missing"
}

# Creates .env from .env.example, and generates any empty password
ensure_env() {
    if [ ! -f .env ]; then
        cp .env.example .env
        echo "Created .env"
    fi
    local entry name value
    for entry in FGT_ADMIN_PASSWORD:16 DESKTOP_PASSWORD:8; do
        name=${entry%:*}
        if [ -z "$(setting "$name")" ]; then
            value=$(random "${entry#*:}")
            if grep -q "^$name=" .env; then
                sed -i "s/^$name=.*/$name=$value/" .env
            else
                echo "$name=$value" >> .env
            fi
            echo "Generated $name in .env"
        fi
    done
}

check_image() {
    local dir
    dir=$(setting FGT_IMAGE_DIR)
    dir=${dir:-./images}
    # Already extracted onto the FortiGate's disk
    if docker volume inspect "${PROJECT}_fortigate-disk" >/dev/null 2>&1; then
        return
    fi
    compgen -G "$dir/FGT_VM64_KVM*.zip" >/dev/null || compgen -G "$dir/*.qcow2" >/dev/null \
        || die "No FortiGate image in $dir: download FGT_VM64_KVM-v7.2.0.F-build1157-FORTINET.out.kvm.zip into it (see README.md)"
}

# Builds the images under the names Compose gives them. The builds use the host's network, so a VPN
# with a small MTU cannot stall the downloads; "docker compose build" has no way to allow that.
build_images() {
    local service
    for service in fortigate desktop testsite; do
        docker build --network host --tag "$PROJECT-$service" "./$service" || die "The build failed"
    done
}

check_kvm() {
    docker run --rm --device /dev/kvm --entrypoint test "$PROJECT-fortigate" -c /dev/kvm >/dev/null 2>&1 \
        || die "Docker cannot use KVM (/dev/kvm). See 'Requirements' in README.md."
}

summary() {
    cat <<EOF

FortiGate GUI   http://localhost:$(setting FGT_GUI_PORT)    admin / $(setting FGT_ADMIN_PASSWORD)
FortiGate SSH   ssh -p $(setting FGT_SSH_PORT) admin@localhost
Desktop         http://localhost:$(setting DESKTOP_PORT)    password $(setting DESKTOP_PASSWORD)
Checks          ./lab.sh test
EOF
}

case "${1:-}" in
    up)
        check_docker
        ensure_env
        check_image
        build_images
        check_kvm
        echo "Starting. The FortiGate's first start takes a few minutes: './lab.sh logs' shows it booting."
        docker compose up -d --wait --wait-timeout 900 \
            || die "The lab did not come up: './lab.sh logs' shows why"
        summary
        ;;
    down)
        check_docker
        docker compose down
        ;;
    clean)
        check_docker
        docker compose down --volumes --rmi all --remove-orphans
        echo "Removed the lab's containers, networks, images and the FortiGate's disk. .env is kept."
        ;;
    status)
        check_docker
        docker compose ps
        ;;
    test)
        check_docker
        docker compose exec -T desktop lab-check
        ;;
    logs)
        check_docker
        docker compose logs -f fortigate
        ;;
    console)
        check_docker
        docker compose exec fortigate console
        ;;
    -h|--help|help)
        usage 0
        ;;
    *)
        usage 1
        ;;
esac
