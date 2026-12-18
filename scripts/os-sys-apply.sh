#!/usr/bin/env bash
# os-sys-apply: Install the minimal systems and distributed testing stack.
set -euo pipefail

SYS_PKGS=(
    kubectl
    k3d
    kubernetes-helm
    k9s
    stern
    kustomize
    vegeta
    hey
    hyperfine
    iperf3
    fio
    grpcurl
    protobuf
    buf
    websocat
    bpftrace
    bpftool
    perf
    valgrind
    wireshark
)

if [[ "${EUID}" -eq 0 ]]; then
    SUDO=()
else
    SUDO=(sudo)
fi

echo "==> Installing systems & distributed testing packages..."
"${SUDO[@]}" xbps-install -Sy "${SYS_PKGS[@]}"

echo ""
echo "==> Checking for Void iptables flush-loop conflict with Docker..."
IPTABLES_FIXED=false
if [[ ! -f /etc/iptables/iptables.rules ]] && [[ -e /var/service/iptables || -e /var/service/ip6tables ]]; then
    # Void's default iptables/finish flushes Docker's DOCKER-FORWARD chains every 1s
    # when /etc/iptables/iptables.rules does not exist.
    echo "  removing empty /var/service/iptables and /var/service/ip6tables..."
    "${SUDO[@]}" rm -f /var/service/iptables /var/service/ip6tables
    IPTABLES_FIXED=true
fi

echo ""
echo "==> Verifying docker runit service..."
DOCKER_NEWLY_ENABLED=false
if [[ -d /etc/sv/docker && ! -e /var/service/docker ]]; then
    "${SUDO[@]}" ln -s /etc/sv/docker /var/service/docker
    DOCKER_NEWLY_ENABLED=true
    echo "  enabled /var/service/docker"
    for _ in 1 2 3 4 5 6; do
        [[ -e /var/service/docker/supervise/ok ]] && break
        sleep 1
    done
elif [[ ! -e /var/service/docker ]]; then
    echo "  warning: /var/service/docker is not enabled and /etc/sv/docker was not found" >&2
fi

if [[ "$IPTABLES_FIXED" == true && "$DOCKER_NEWLY_ENABLED" == false && -e /var/service/docker ]]; then
    echo "  restarting docker to restore DOCKER-FORWARD chains..."
    "${SUDO[@]}" sv restart docker || true
fi

if [[ -e /var/service/docker ]]; then
    docker_status="$("${SUDO[@]}" sv status docker 2>&1 || true)"
    echo "  ${docker_status}"
    if [[ "$docker_status" != run:* ]]; then
        echo "  warning: docker service is not running (run: sudo sv up docker)" >&2
    fi
fi

print_version() {
    local name="$1"
    shift
    local out line
    if command -v "$name" >/dev/null 2>&1 && out="$("$@" 2>&1)"; then
        while IFS= read -r line; do
            if [[ -n "$line" ]]; then
                printf '  %-9s %s\n' "${name}:" "$line"
                return 0
            fi
        done <<< "$out"
    fi
    printf '  %-9s %s\n' "${name}:" "not installed"
}

echo ""
echo "==> Installed tool versions:"
print_version docker docker --version
print_version kubectl kubectl version --client
print_version k3d k3d version
print_version k9s k9s version --short
print_version bpftrace bpftrace --version
